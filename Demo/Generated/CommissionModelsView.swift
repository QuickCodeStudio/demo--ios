import SwiftUI

/// Generated from Screen JSON (CommissionModels). Do not hand-edit.
struct CommissionModelsView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_models_record: [String: Any] = [:]
    @State private var ds_models_rows: [GatewayRow] = []
    @State private var ds_models_loading: Bool = false
    @State private var ds_models_error: String? = nil
    @State private var ds_models_token: UUID = UUID()
    @State private var refresh_models: Task<Void, Never>?
    @State private var state_query: String = ""
    @State private var state_status: String = "true"
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "CommissionModels" }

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
                    QcSearchBar(text: $state_query, placeholder: "Search models")
                    QcFilterChips(selection: $state_status, multi: false, options: [
                        QcChipOption(id: "true", title: "Active"),
                        QcChipOption(id: "false", title: "Inactive"),
                        QcChipOption(id: "all", title: "All")
                    ])
                    if ds_models_loading && ds_models_rows.isEmpty {
                        QcSectionStateCard(title: "Commission models", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_models() } })
                    } else if let err = ds_models_error, ds_models_rows.isEmpty {
                        QcSectionStateCard(title: "Commission models", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_models() } })
                    } else if ds_models_rows.isEmpty {
                        if !QcRecordReader.equals(state_query, "") {
                            QcEmptyState(title: "No models match", subtitle: "Clear search to see active models.", icon: "tray", actionTitle: "Clear search", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else if QcRowProjector.matching(ds_models_rows, query: state_query).isEmpty {
                        QcEmptyState(title: "No results", subtitle: "Try a different search.", icon: "magnifyingglass")
                    } else {
                        QcItemTemplateCardList(
                            title: "Commission models",
                            rows: QcRowProjector.matching(ds_models_rows, query: state_query).map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "NAME"),
                                    subtitle: QcRowProjector.string(row, key: "DESCRIPTION"),
                                    description: "",
                                    badge: "",
                                    trailing: "",
                                    image: "",
                                    accent: "neutral"
                                )
                            },
                            accent: "neutral",
                            onSelect: { selected in
                                let item = ds_models_rows.first(where: { $0.id == selected.id })
                                Task { await executeActionById("openRules", item: item) }
                            }
                        )
                    }
                    QcActionGroup(items: [
                        QcActionItem(id: "openRules", title: "Open rules", style: "secondary", disabled: false, busy: busyActionIds.contains("openRules")) { triggerAction("openRules") }
                    ])
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if ((QcRecordReader.equals(state_status, "true"))) {
            QcStickyActionBar(items: [
                (QcRecordReader.equals(state_status, "true")) ? QcActionItem(id: "deactivateModel", title: "Deactivate", style: "secondary", disabled: false, busy: busyActionIds.contains("deactivateModel")) { triggerAction("deactivateModel") } : nil
            ].compactMap { $0 })
            }
        }
        .navigationTitle("Commission models")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onChange(of: [String(describing: state_status)]) { _, _ in
            refresh_models?.cancel()
            ds_models_token = UUID()
            ds_models_loading = true
            ds_models_rows = []
            ds_models_record = [:]
            refresh_models = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_models()
            }
        }
        .onDisappear { refresh_models?.cancel() }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "CommissionModels" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_models()
    }

    @MainActor
    private func loadDataSource_models() async {
        let token = UUID()
        ds_models_token = token
        ds_models_loading = true
        ds_models_error = nil
        let path = state_status.isEmpty || state_status == "all"
            ? "/api/pricing-engine-module/commission-models"
            : "/api/pricing-engine-module/commission-models/get-by-active?isActive=\((state_status).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_models_token == token else { return }
            ds_models_record = QcRecordReader.decodeObject(data)
            ds_models_rows = GatewayRows.decode(data).rows
            ds_models_loading = false
        } catch {
            guard ds_models_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_models_record = [:]
                ds_models_rows = []
                ds_models_loading = false
                return
            }
            ds_models_record = [:]
            ds_models_rows = []
            ds_models_error = PortalErrors.record(error)
            ds_models_loading = false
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
        case "openRules":
            navDestination = QcScreenRoute(name: "CommissionRulesDetail", keys: [(item.map { QcRowProjector.string($0, key: "id") } ?? QcRecordReader.stringValue(ds_models_record, key: "id"))])
        case "deactivateModel":
            guard QcRecordReader.equals(state_status, "true") else { return }
            guard await QcApprovalPrompt.confirm(title: "Deactivate", message: "Deactivate? This changes the record immediately.", accept: "Confirm", cancel: "Cancel") else { return }
            guard QcRecordReader.equals(state_status, "true") else { return }
            var writeSucceeded = false
            let path = "/api/pricing-engine-module/commission-models/deactivate/\((QcRecordReader.stringValue(ds_models_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            let body: [String: Any] = [:]
            do {
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "CommissionModels"])
                await loadDataSource_models()
                toast.show("Deactivate completed.")
            }
        default:
            break
        }
    }
}
