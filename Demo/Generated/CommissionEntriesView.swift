import SwiftUI

/// Generated from Screen JSON (CommissionEntries). Do not hand-edit.
struct CommissionEntriesView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_entries_record: [String: Any] = [:]
    @State private var ds_entries_rows: [GatewayRow] = []
    @State private var ds_entries_loading: Bool = false
    @State private var ds_entries_error: String? = nil
    @State private var ds_entries_token: UUID = UUID()
    @State private var refresh_entries: Task<Void, Never>?
    @State private var state_query: String = ""
    @State private var state_sellerId: String = ""
    @State private var state_status: String = "PENDING"
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "CommissionEntries" }

    var body: some View {
        if session.canOpenScreen(roles: ["Platform Admin"]) {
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
                    QcSearchBar(text: $state_query, placeholder: "Search entries")
                    QcFilterChips(selection: $state_status, multi: false, options: [
                        QcChipOption(id: "PENDING", title: "Pending"),
                        QcChipOption(id: "APPLIED", title: "Applied"),
                        QcChipOption(id: "PAID", title: "Paid"),
                        QcChipOption(id: "all", title: "All")
                    ])
                    if ds_entries_loading && ds_entries_rows.isEmpty {
                        QcSectionStateCard(title: "Commission entries", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_entries() } })
                    } else if let err = ds_entries_error, ds_entries_rows.isEmpty {
                        QcSectionStateCard(title: "Commission entries", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_entries() } })
                    } else if ds_entries_rows.isEmpty {
                        if !QcRecordReader.equals(state_status, "all") {
                            QcEmptyState(title: "No entries in this status", subtitle: "Try another status.", icon: "tray", actionTitle: "Show pending", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else if QcRowProjector.matching(ds_entries_rows, query: state_query).isEmpty {
                        QcEmptyState(title: "No results", subtitle: "Try a different search.", icon: "magnifyingglass")
                    } else {
                        QcItemTemplateCardList(
                            title: "Commission entries",
                            rows: QcRowProjector.matching(ds_entries_rows, query: state_query).map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: "#\(QcRowProjector.string(row, key: "ID"))",
                                    subtitle: "",
                                    description: "",
                                    badge: QcRowProjector.string(row, key: "STATUS"),
                                    trailing: QcRowProjector.format(QcRowProjector.string(row, key: "COMMISSION_AMOUNT"), format: "number", currency: ""),
                                    image: "",
                                    accent: "info"
                                )
                            },
                            accent: "info",
                            onSelect: nil
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Commission entries")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onChange(of: [String(describing: state_status)]) { _, _ in
            refresh_entries?.cancel()
            ds_entries_token = UUID()
            ds_entries_loading = true
            ds_entries_rows = []
            ds_entries_record = [:]
            refresh_entries = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_entries()
            }
        }
        .onDisappear { refresh_entries?.cancel() }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "CommissionEntries" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_entries()
    }

    @MainActor
    private func loadDataSource_entries() async {
        let token = UUID()
        ds_entries_token = token
        ds_entries_loading = true
        ds_entries_error = nil
        let path = state_status.isEmpty || state_status == "all"
            ? "/api/finance-settlement-module/commission-entries"
            : "/api/finance-settlement-module/commission-entries/get-by-status?commissionEntryStatus=\((state_status).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_entries_token == token else { return }
            ds_entries_record = QcRecordReader.decodeObject(data)
            ds_entries_rows = GatewayRows.decode(data).rows
            ds_entries_loading = false
        } catch {
            guard ds_entries_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_entries_record = [:]
                ds_entries_rows = []
                ds_entries_loading = false
                return
            }
            ds_entries_record = [:]
            ds_entries_rows = []
            ds_entries_error = PortalErrors.record(error)
            ds_entries_loading = false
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
            state_status = "PENDING"
        default:
            break
        }
    }
}
