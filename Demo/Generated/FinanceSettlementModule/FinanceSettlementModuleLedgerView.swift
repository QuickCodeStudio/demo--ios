import SwiftUI
import QuickCodeHTTP
import FinanceSettlementModuleClient

/// Analysis filterBinding: SELLER_ID ← session.
struct FinanceSettlementModuleLedgerView: View {
    @Environment(SessionStore.self) private var session
    @State private var rows: [GatewayRow] = []
    @State private var pageNumber = 1
    @State private var search = ""
    @State private var loading = true
    @State private var failure: String?
    @State private var openGroups: Set<String> = []

    private var visible: [GatewayRow] {
        let needle = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return rows }
        return rows.filter {
            $0.title.localizedStandardContains(needle)
                || $0.subtitle.localizedStandardContains(needle)
                || $0.fields.contains { $0.text.localizedStandardContains(needle) }
        }
    }

    private func columnText(_ row: GatewayRow, _ id: String) -> String {
        row.fields.first { $0.id.compare(id, options: [.caseInsensitive]) == .orderedSame }?.text ?? ""
    }

    private var shown: [GatewayRow] {        visible.sorted { columnText($0, "transactionDate").localizedStandardCompare(columnText($1, "transactionDate")) == .orderedAscending }
    }
    private var sections: [(name: String, rows: [GatewayRow])] {
        let groups = Dictionary(grouping: shown) { columnText($0, "transactionType") }
        return groups.keys.sorted().map { (name: $0, rows: groups[$0] ?? []) }
    }

    private var listScroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {

                PortalSearchField(text: $search)
                Text(rows.isEmpty ? "No records" : "\(shown.count) records")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if shown.isEmpty {
                    EmptyState(title: "No records", actionTitle: "Try again") {
                        Task { await load() }
                    }
                } else {
                    ForEach(sections, id: \.name) { section in
                                    PortalFold(groupKey: section.name, catalog: rows, count: section.rows.count, isExpanded: openGroups.contains(section.name), toggle: { if openGroups.contains(section.name) { openGroups.remove(section.name) } else { openGroups.insert(section.name) } }) {
                                        VStack(alignment: .leading, spacing: 12) {
                                            ForEach(section.rows) { row in
                                                    NavigationLink(value: row) {
                                        RecordListRow(row: row)
                                    }
                                    .buttonStyle(.plain)
                                                }
                                        }
                                    }
                                }
                }
            }
            .padding(.vertical, ShellMetrics.screenPadding)
            .padding(.horizontal, ShellMetrics.screenPadding)
        }
        .portalStretchRefresh { await load(reset: true) }
    }

    var body: some View {
        Group {
            if loading, rows.isEmpty, failure == nil {
                LoadingState()
            } else if let failure, rows.isEmpty {
                ErrorState(message: failure, retry: { Task { await load() } })
            } else {
                ScreenCanvas {
                    listScroll
                }
            }
        }
        .navigationTitle("Ledger")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(for: GatewayRow.self) { row in
            PortalRecordPage(row: row).environment(\.shellIsNavigationRoot, false)
        }
        .portalShellChrome()
        .task { await load() }
    }

    private func load(reset: Bool = false) async {
        if reset { pageNumber = 1 }
        loading = true
        failure = nil
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.TransactionLedgersGetBySellerId(query: .init(transactionLedgerSellerId: nil, pageNumber: pageNumber, pageSize: ShellMetrics.listPageSize))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
                        let items = try ok.body.json
            rows = items.map { item in
                GatewayRow(
                    id: String(item.id),
                    recordId: Int(item.id),
                    keys: [],
                    title: item.transactionType,
                    subtitle: PortalNumber.decimal(item.amount),
                    image: nil,
                    fields: [
                    PortalValue(id: "id", label: "Id", text: PortalNumber.integer(item.id), kind: .integer, quiet: true),
                    PortalValue(id: "transactionType", label: "Transaction Type", text: item.transactionType, kind: .text),
                    PortalValue(id: "amount", label: "Amount", text: PortalNumber.decimal(item.amount), kind: .decimal),
                    PortalValue(id: "description", label: "Description", text: item.description, kind: .long),
                    PortalValue(id: "transactionDate", label: "Transaction Date", text: item.transactionDate.formatted(date: .abbreviated, time: .shortened), kind: .date)
                    ]
                )
            }
            rows = await PortalRefEnricher.enrich(rows, module: "finance-settlement-module", session: session)
            loading = false
        } catch {
            failure = PortalErrors.record(error)
            loading = false
        }
    }
}