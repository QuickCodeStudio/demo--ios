import SwiftUI

/// Generated from Screen JSON (LedgerList). Do not hand-edit.
struct LedgerListView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_ledger_record: [String: Any] = [:]
    @State private var ds_ledger_rows: [GatewayRow] = []
    @State private var ds_ledger_loading: Bool = false
    @State private var ds_ledger_error: String? = nil
    @State private var ds_ledger_token: UUID = UUID()
    @State private var ds_ranged_record: [String: Any] = [:]
    @State private var ds_ranged_rows: [GatewayRow] = []
    @State private var ds_ranged_loading: Bool = false
    @State private var ds_ranged_error: String? = nil
    @State private var ds_ranged_token: UUID = UUID()
    @State private var refresh_ledger: Task<Void, Never>?
    @State private var refresh_ranged: Task<Void, Never>?
    @State private var state_query: String = ""
    @State private var state_transactionDateFrom: String = ""
    @State private var state_transactionDateTo: String = ""
    @State private var state_type: String = "all"
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "LedgerList" }

    var body: some View {
        if session.canOpenScreen(roles: ["Seller", "Platform Admin"]) {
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
                    QcSearchBar(text: $state_query, placeholder: "Search ledger")
                    QcFilterChips(selection: $state_type, multi: false, options: [
                        QcChipOption(id: "all", title: "All"),
                        QcChipOption(id: "SALE", title: "Sale"),
                        QcChipOption(id: "REFUND", title: "Refund"),
                        QcChipOption(id: "COMMISSION", title: "Commission"),
                        QcChipOption(id: "PAYOUT", title: "Payout"),
                        QcChipOption(id: "ADJUSTMENT_CREDIT", title: "Credit"),
                        QcChipOption(id: "ADJUSTMENT_DEBIT", title: "Debit"),
                        QcChipOption(id: "CHARGEBACK", title: "Chargeback")
                    ])
                    if ds_ledger_loading && ds_ledger_rows.isEmpty {
                        QcSectionStateCard(title: "Ledger entries", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_ledger() } })
                    } else if let err = ds_ledger_error, ds_ledger_rows.isEmpty {
                        QcSectionStateCard(title: "Ledger entries", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_ledger() } })
                    } else if ds_ledger_rows.isEmpty {
                        QcSectionStateCard(title: "Ledger entries", isLoading: false, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_ledger() } })
                    } else if QcRowProjector.matching(ds_ledger_rows, query: state_query).isEmpty {
                        QcEmptyState(title: "No results", subtitle: "Try a different search.", icon: "magnifyingglass")
                    } else {
                        QcItemTemplateCardList(
                            title: "Ledger entries",
                            rows: QcRowProjector.matching(ds_ledger_rows, query: state_query).map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "TRANSACTION_TYPE"),
                                    subtitle: QcRowProjector.string(row, key: "DESCRIPTION"),
                                    description: "Transaction date: \(QcRowProjector.string(row, key: "TRANSACTION_DATE"))",
                                    badge: "",
                                    trailing: QcRowProjector.format(QcRowProjector.string(row, key: "AMOUNT"), format: "number", currency: ""),
                                    image: "",
                                    accent: "neutral"
                                )
                            },
                            accent: "neutral",
                            onSelect: nil
                        )
                    }
                    DatePicker("From", selection: Binding(get: { QcFieldBinding.date(from: state_transactionDateFrom) }, set: { state_transactionDateFrom = QcFieldBinding.isoDate($0) }), displayedComponents: .date)
                    DatePicker("Through", selection: Binding(get: { QcFieldBinding.date(from: state_transactionDateTo) }, set: { state_transactionDateTo = QcFieldBinding.isoDate($0) }), displayedComponents: .date)
                    QcActionGroup(items: [
                        QcActionItem(id: "filterDates", title: "Apply dates", style: "secondary", disabled: false, busy: busyActionIds.contains("filterDates")) { triggerAction("filterDates") }
                    ])
                    if ds_ranged_loading && ds_ranged_rows.isEmpty {
                        QcSectionStateCard(title: "Matching dates", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_ranged() } })
                    } else if let err = ds_ranged_error, ds_ranged_rows.isEmpty {
                        QcSectionStateCard(title: "Matching dates", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_ranged() } })
                    } else if ds_ranged_rows.isEmpty {
                        if !QcRecordReader.equals(state_type, "all") {
                            QcEmptyState(title: "No ledger rows", subtitle: "Clear the type filter to see everything.", icon: "tray", actionTitle: "Show all", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else if QcRowProjector.matching(ds_ranged_rows, query: state_query).isEmpty {
                        QcEmptyState(title: "No results", subtitle: "Try a different search.", icon: "magnifyingglass")
                    } else {
                        QcItemTemplateCardList(
                            title: "Matching dates",
                            rows: QcRowProjector.matching(ds_ranged_rows, query: state_query).map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "TRANSACTION_TYPE"),
                                    subtitle: QcRowProjector.string(row, key: "DESCRIPTION"),
                                    description: "Transaction date: \(QcRowProjector.string(row, key: "TRANSACTION_DATE"))",
                                    badge: "",
                                    trailing: QcRowProjector.format(QcRowProjector.string(row, key: "AMOUNT"), format: "number", currency: ""),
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
        .navigationTitle("Ledger")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onChange(of: [String(describing: state_type)]) { _, _ in
            refresh_ledger?.cancel()
            ds_ledger_token = UUID()
            ds_ledger_loading = true
            ds_ledger_rows = []
            ds_ledger_record = [:]
            refresh_ledger = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_ledger()
            }
        }
        .onDisappear { refresh_ledger?.cancel() }
        .onChange(of: [String(describing: state_transactionDateFrom), String(describing: state_transactionDateTo)]) { _, _ in
            refresh_ranged?.cancel()
            ds_ranged_token = UUID()
            ds_ranged_loading = true
            ds_ranged_rows = []
            ds_ranged_record = [:]
            refresh_ranged = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_ranged()
            }
        }
        .onDisappear { refresh_ranged?.cancel() }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "LedgerList" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await loadDataSource_ledger() }
            group.addTask { await loadDataSource_ranged() }
        }
    }

    @MainActor
    private func loadDataSource_ledger() async {
        let token = UUID()
        ds_ledger_token = token
        ds_ledger_loading = true
        ds_ledger_error = nil
        let path = state_type.isEmpty || state_type == "all"
            ? "/api/finance-settlement-module/transaction-ledgers/get-by-seller-id?transactionLedgerSellerId=\((session.screenClaim("SELLER_ID")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            : "/api/finance-settlement-module/transaction-ledgers/get-by-seller-and-type?transactionLedgerSellerId=\((session.screenClaim("SELLER_ID")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")&transactionLedgerTransactionType=\((state_type).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_ledger_token == token else { return }
            ds_ledger_record = QcRecordReader.decodeObject(data)
            ds_ledger_rows = GatewayRows.decode(data).rows
            ds_ledger_loading = false
        } catch {
            guard ds_ledger_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_ledger_record = [:]
                ds_ledger_rows = []
                ds_ledger_loading = false
                return
            }
            ds_ledger_record = [:]
            ds_ledger_rows = []
            ds_ledger_error = PortalErrors.record(error)
            ds_ledger_loading = false
        }
    }

    @MainActor
    private func loadDataSource_ranged() async {
        let token = UUID()
        ds_ranged_token = token
        ds_ranged_loading = true
        ds_ranged_error = nil
        if state_transactionDateFrom.isEmpty || state_transactionDateTo.isEmpty {
            ds_ranged_record = [:]
            ds_ranged_rows = []
            ds_ranged_loading = false
            return
        }
        let path = "/api/finance-settlement-module/transaction-ledgers/get-transactions-by-date-range?transactionLedgerSellerId=\((session.screenClaim("SELLER_ID")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")&transactionLedgerTransactionDateFrom=\((state_transactionDateFrom).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")&transactionLedgerTransactionDateTo=\((state_transactionDateTo).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_ranged_token == token else { return }
            ds_ranged_record = QcRecordReader.decodeObject(data)
            ds_ranged_rows = GatewayRows.decode(data).rows
            ds_ranged_loading = false
        } catch {
            guard ds_ranged_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_ranged_record = [:]
                ds_ranged_rows = []
                ds_ranged_loading = false
                return
            }
            ds_ranged_error = PortalErrors.record(error)
            ds_ranged_loading = false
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
            state_type = "all"
        case "filterDates":
            await loadDataSource_ranged()
        default:
            break
        }
    }
}
