import SwiftUI

/// Generated from Screen JSON (PayoutPeriods). Do not hand-edit.
struct PayoutPeriodsView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_periods_record: [String: Any] = [:]
    @State private var ds_periods_rows: [GatewayRow] = []
    @State private var ds_periods_loading: Bool = false
    @State private var ds_periods_error: String? = nil
    @State private var ds_periods_token: UUID = UUID()
    @State private var refresh_periods: Task<Void, Never>?
    @State private var state_status: String = "false"
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "PayoutPeriods" }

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
                    QcFilterChips(selection: $state_status, multi: false, options: [
                        QcChipOption(id: "false", title: "Open"),
                        QcChipOption(id: "true", title: "Closed"),
                        QcChipOption(id: "all", title: "All")
                    ])
                    if ds_periods_loading && ds_periods_rows.isEmpty {
                        QcSectionStateCard(title: "Payout periods", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_periods() } })
                    } else if let err = ds_periods_error, ds_periods_rows.isEmpty {
                        QcSectionStateCard(title: "Payout periods", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_periods() } })
                    } else if ds_periods_rows.isEmpty {
                        if !QcRecordReader.equals(state_status, "all") {
                            QcEmptyState(title: "No periods in this view", subtitle: "Try another filter.", icon: "tray", actionTitle: "Show open", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else {
                        QcItemTemplateCardList(
                            title: "Payout periods",
                            rows: ds_periods_rows.map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "PERIOD_NAME"),
                                    subtitle: "Start date: \(QcRowProjector.string(row, key: "START_DATE")) · End date: \(QcRowProjector.string(row, key: "END_DATE"))",
                                    description: "",
                                    badge: "",
                                    trailing: "",
                                    image: "",
                                    accent: "primary"
                                )
                            },
                            accent: "primary",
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
            if ((QcRecordReader.equals(state_status, "false"))) {
            QcStickyActionBar(items: [
                (QcRecordReader.equals(state_status, "false")) ? QcActionItem(id: "closePeriod", title: "Close period", style: "primary", disabled: false, busy: busyActionIds.contains("closePeriod")) { triggerAction("closePeriod") } : nil
            ].compactMap { $0 })
            }
        }
        .navigationTitle("Payout periods")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onChange(of: [String(describing: state_status)]) { _, _ in
            refresh_periods?.cancel()
            ds_periods_token = UUID()
            ds_periods_loading = true
            ds_periods_rows = []
            ds_periods_record = [:]
            refresh_periods = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_periods()
            }
        }
        .onDisappear { refresh_periods?.cancel() }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "PayoutPeriods" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_periods()
    }

    @MainActor
    private func loadDataSource_periods() async {
        let token = UUID()
        ds_periods_token = token
        ds_periods_loading = true
        ds_periods_error = nil
        let path = state_status.isEmpty || state_status == "all"
            ? "/api/finance-settlement-module/payout-periods"
            : "/api/finance-settlement-module/payout-periods/get-by-closed?payoutPeriodIsClosed=\((state_status).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_periods_token == token else { return }
            ds_periods_record = QcRecordReader.decodeObject(data)
            ds_periods_rows = GatewayRows.decode(data).rows
            ds_periods_loading = false
        } catch {
            guard ds_periods_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_periods_record = [:]
                ds_periods_rows = []
                ds_periods_loading = false
                return
            }
            ds_periods_record = [:]
            ds_periods_rows = []
            ds_periods_error = PortalErrors.record(error)
            ds_periods_loading = false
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
            state_status = "false"
        case "closePeriod":
            guard QcRecordReader.equals(state_status, "false") else { return }
            guard await QcApprovalPrompt.confirm(title: "Close period", message: "Close period? This changes the record immediately.", accept: "Confirm", cancel: "Cancel") else { return }
            guard QcRecordReader.equals(state_status, "false") else { return }
            guard await QcDeviceGate.authenticate(reason: "Close period", allowDeviceCredential: false) else {
                toast.show("Authentication required.")
                return
            }
            guard QcRecordReader.equals(state_status, "false") else { return }
            var writeSucceeded = false
            let path = "/api/finance-settlement-module/payout-periods/close-period/\((QcRecordReader.stringValue(ds_periods_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            let body: [String: Any] = [:]
            do {
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "PayoutPeriods"])
                await loadDataSource_periods()
                toast.show("Close period completed.")
            }
        default:
            break
        }
    }
}
