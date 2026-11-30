import SwiftUI
import QuickCodeHTTP
import SellerManagementModuleClient

/// Analysis filterBinding: SELLER_ID ← session.
struct SellerManagementModuleBankAccountsView: View {
    @Environment(SessionStore.self) private var session
    @State private var rows: [GatewayRow] = []
    @State private var pageNumber = 1
    @State private var search = ""
    @State private var loading = true
    @State private var failure: String?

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

    private var shown: [GatewayRow] {        visible.sorted { columnText($0, "bankName").localizedStandardCompare(columnText($1, "bankName")) == .orderedAscending }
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
                    ForEach(shown) { row in
                                    NavigationLink(value: row) {
                                        RecordListRow(row: row)
                                    }
                                    .buttonStyle(.plain)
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
        .navigationTitle("Bank accounts")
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
            let output = try await client.SellerBankAccountsGetBySellerId(path: .init(sellerBankAccountSellerId: Int32(session.sellerId)), query: .init(pageNumber: Int32(pageNumber), pageSize: Int32(ShellMetrics.listPageSize)))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
                        let items = try ok.body.json
            rows = items.map { item in
                GatewayRow(
                    id: String(describing: item.id),
                    recordId: item.id.map { Int($0) },
                    keys: [],
                    title: item.bankName ?? "",
                    subtitle: item.isDefault.map { $0 ? "Yes" : "No" } ?? "",
                    image: nil,
                    fields: [
                    PortalValue(id: "id", label: "Id", text: item.id.map { PortalNumber.integer($0) } ?? "", kind: .integer, quiet: true),
                    PortalValue(id: "bankName", label: "Bank Name", text: item.bankName ?? "", kind: .text),
                    PortalValue(id: "accountHolderName", label: "Account Holder Name", text: item.accountHolderName ?? "", kind: .text),
                    PortalValue(id: "iban", label: "Iban", text: item.iban ?? "", kind: .text),
                    PortalValue(id: "isDefault", label: "Is Default", text: item.isDefault.map { $0 ? "Yes" : "No" } ?? "", kind: .bool),
                    PortalValue(id: "isVerified", label: "Is Verified", text: item.isVerified.map { $0 ? "Yes" : "No" } ?? "", kind: .bool)
                    ]
                )
            }
            rows = await PortalRefEnricher.enrich(rows, module: "seller-management-module", session: session)
            loading = false
        } catch {
            failure = PortalErrors.record(error)
            loading = false
        }
    }
}