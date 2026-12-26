import SwiftUI

/// Generated from Screen JSON (BankAccounts). Do not hand-edit.
struct BankAccountsView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_accounts_record: [String: Any] = [:]
    @State private var ds_accounts_rows: [GatewayRow] = []
    @State private var ds_accounts_loading: Bool = false
    @State private var ds_accounts_error: String? = nil
    @State private var ds_accounts_token: UUID = UUID()
    @State private var state_query: String = ""
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "BankAccounts" }

    var body: some View {
        if session.canOpenScreen(roles: ["Seller"]) {
            screenContent
        } else if session.isGuest {
            Button("Sign in") { session.promptSignIn() }.buttonStyle(.borderedProminent)
        } else {
            ContentUnavailableView("Access unavailable", systemImage: "lock")
        }
    }
    private var screenContent: some View {
        ScreenCanvas {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if ds_accounts_loading && ds_accounts_rows.isEmpty {
                        QcSectionStateCard(title: "Bank accounts", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_accounts() } })
                    } else if let err = ds_accounts_error, ds_accounts_rows.isEmpty {
                        QcSectionStateCard(title: "Bank accounts", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_accounts() } })
                    } else if ds_accounts_rows.isEmpty {
                        if QcRecordReader.equals(state_query, "__never__") {
                            QcEmptyState(title: "No bank accounts", subtitle: "Add an account before requesting payouts.", icon: "tray", actionTitle: "Clear filters", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else {
                        QcItemTemplateCardList(
                            title: "Bank accounts",
                            rows: ds_accounts_rows.map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "BANK_NAME"),
                                    subtitle: "Account holder name: \(QcRowProjector.string(row, key: "ACCOUNT_HOLDER_NAME"))",
                                    description: "",
                                    badge: "",
                                    trailing: "",
                                    image: "",
                                    accent: "neutral"
                                )
                            },
                            accent: "neutral",
                            onSelect: nil
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .safeAreaInset(edge: .bottom) {
            QcStickyActionBar(items: [
                QcActionItem(id: "unlockAccounts", title: "Unlock accounts", style: "secondary", disabled: false, busy: busyActionIds.contains("unlockAccounts")) { triggerAction("unlockAccounts") }
            ])
        }
        .navigationTitle("Bank accounts")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "BankAccounts" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_accounts()
    }

    @MainActor
    private func loadDataSource_accounts() async {
        let token = UUID()
        ds_accounts_token = token
        ds_accounts_loading = true
        ds_accounts_error = nil
        let path = "/api/seller-management-module/seller-bank-accounts/get-by-seller-id/\((session.screenClaim("SELLER_ID")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_accounts_token == token else { return }
            ds_accounts_record = QcRecordReader.decodeObject(data)
            ds_accounts_rows = GatewayRows.decode(data).rows
            ds_accounts_loading = false
        } catch {
            guard ds_accounts_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_accounts_record = [:]
                ds_accounts_rows = []
                ds_accounts_loading = false
                return
            }
            ds_accounts_error = PortalErrors.record(error)
            ds_accounts_loading = false
        }
    }

    private func triggerAction(_ actionId: String) {
        guard !busyActionIds.contains(actionId) else { return }
        Task { await executeActionById(actionId) }
    }

    @MainActor
    private func executeActionById(_ actionId: String, item: GatewayRow? = nil) async {
        guard !busyActionIds.contains(actionId) else { return }
        busyActionIds.insert(actionId)
        defer { busyActionIds.remove(actionId) }
        switch actionId {
        case "clearFilters":
            state_query = ""
        case "unlockAccounts":
            let ok = await QcDeviceGate.authenticate(reason: "Confirm identity to view bank account numbers", allowDeviceCredential: true)
            if ok {
                toast.show("Bank accounts unlocked.")
            } else {
                toast.show("Authentication failed.")
            }
        default:
            break
        }
    }
}
