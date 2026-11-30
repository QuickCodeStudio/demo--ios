import SwiftUI
import QuickCodeHTTP
import FinanceSettlementModuleClient

struct FinanceSettlementModulePayoutPeriodsView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @State private var rows: [GatewayRow] = []
    @State private var pageNumber = 1
    @State private var totalCount: Int?
    @State private var search = ""
    @State private var loading = true
    @State private var failure: String?
    @State private var ctaKeys0: [String] = []
    @State private var confirmCta0 = false

    private var visible: [GatewayRow] {
        let needle = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return rows }
        return rows.filter { row in
            if row.title.localizedStandardContains(needle) || row.subtitle.localizedStandardContains(needle) {
                return true
            }
            return row.fields.contains { $0.text.localizedStandardContains(needle) || $0.label.localizedStandardContains(needle) }
        }
    }

    private func columnText(_ row: GatewayRow, _ id: String) -> String {
        row.fields.first { $0.id.compare(id, options: [.caseInsensitive]) == .orderedSame }?.text ?? ""
    }

    private var shown: [GatewayRow] {        visible.sorted { columnText($0, "startDate").localizedStandardCompare(columnText($1, "startDate")) == .orderedAscending }
    }

    private var listScroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                PortalSearchField(text: $search)
                PortalListSummary(page: pageNumber, rowCount: rows.count, totalCount: totalCount)

                if shown.isEmpty {
                    EmptyState(title: "No records", actionTitle: "Try again") { Task { await load() } }
                } else {
                    ForEach(shown) { row in
                                    VStack(alignment: .leading, spacing: 6) {
NavigationLink(value: row) { rowCard(row) }.buttonStyle(.plain)
HStack(spacing: 8) {
 Button("Close period") { ctaKeys0 = row.keys; confirmCta0 = true }.font(.caption.weight(.semibold)).buttonStyle(.bordered) }
}
                                }
                }
                PortalListPager(
                    page: pageNumber,
                    rowCount: rows.count,
                    totalCount: totalCount,
                    loading: loading,
                    onSelect: { next in
                        guard next != pageNumber else { return }
                        pageNumber = next
                        Task { await load() }
                    }
                )
            }
            .padding(.vertical, ShellMetrics.screenPadding)
            .padding(.horizontal, ShellMetrics.screenPadding)
        }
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
        .navigationTitle("Payout periods")
        .navigationBarTitleDisplayMode(.large)
                .navigationDestination(for: GatewayRow.self) { row in
                    PortalRecordPage(row: row).environment(\.shellIsNavigationRoot, false)
                }
        .alert("Close period?", isPresented: $confirmCta0) {
            Button("Close period") { Task { await runCta0(ctaKeys0) } }
            Button("Keep", role: .cancel) {}
        } message: {
            Text("Please confirm before continuing.")
        }
        .portalShellChrome()
        .task { await load() }
    }

    private func rowCard(_ row: GatewayRow) -> some View {
        RecordListRow(row: row)
    }

    private func load() async {
        loading = true
        failure = nil
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.PayoutPeriodsGetOpenPeriod()
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            rows = [GatewayRow(
                    id: String(item.id),
                    recordId: Int(item.id),
                    keys: [],
                    title: item.periodName,
                    subtitle: item.startDate.formatted(date: .abbreviated, time: .shortened),
                    image: nil,
                    fields: [
                    PortalValue(id: "id", label: "Id", text: PortalNumber.integer(item.id), kind: .integer, quiet: true),
                    PortalValue(id: "periodName", label: "Period Name", text: item.periodName, kind: .text),
                    PortalValue(id: "startDate", label: "Start Date", text: item.startDate.formatted(date: .abbreviated, time: .shortened), kind: .date),
                    PortalValue(id: "endDate", label: "End Date", text: item.endDate.formatted(date: .abbreviated, time: .shortened), kind: .date)
                    ]
                )]
            rows = await PortalRefEnricher.enrich(rows, module: "finance-settlement-module", session: session)
            loading = false
        } catch {
            failure = PortalErrors.record(error)
            loading = false
        }
    }

    private func runCta0(_ keys: [String]) async {
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.PayoutPeriodsClosePeriod(path: .init(payoutPeriodId: keys[0]), body: .json(.init()))
            guard case .ok = output else { throw APIFailure.from(status: 0) }
            toast.show("Close period done")
            await load()
        } catch {
            failure = PortalErrors.record(error)
        }
    }
}