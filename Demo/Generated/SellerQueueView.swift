import SwiftUI

/// Generated from Screen JSON (SellerQueue). Do not hand-edit.
struct SellerQueueView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_sellers_record: [String: Any] = [:]
    @State private var ds_sellers_rows: [GatewayRow] = []
    @State private var ds_sellers_loading: Bool = false
    @State private var ds_sellers_error: String? = nil
    @State private var ds_sellers_token: UUID = UUID()
    @State private var refresh_sellers: Task<Void, Never>?
    @State private var state_query: String = ""
    @State private var state_status: String = "PENDING_VERIFICATION"
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "SellerQueue" }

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
                    QcSearchBar(text: $state_query, placeholder: "Search sellers")
                    QcFilterChips(selection: $state_status, multi: false, options: [
                        QcChipOption(id: "PENDING_VERIFICATION", title: "Pending"),
                        QcChipOption(id: "ACTIVE", title: "Active"),
                        QcChipOption(id: "SUSPENDED", title: "Suspended"),
                        QcChipOption(id: "REJECTED", title: "Rejected"),
                        QcChipOption(id: "CLOSED", title: "Closed"),
                        QcChipOption(id: "all", title: "All")
                    ])
                    if ds_sellers_loading && ds_sellers_rows.isEmpty {
                        QcSectionStateCard(title: "Sellers", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_sellers() } })
                    } else if let err = ds_sellers_error, ds_sellers_rows.isEmpty {
                        QcSectionStateCard(title: "Sellers", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_sellers() } })
                    } else if ds_sellers_rows.isEmpty {
                        if !QcRecordReader.equals(state_status, "all") {
                            QcEmptyState(title: "No sellers in this status", subtitle: "Try another status chip.", icon: "tray", actionTitle: "Show all", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else if QcRowProjector.matching(ds_sellers_rows, query: state_query).isEmpty {
                        QcEmptyState(title: "No results", subtitle: "Try a different search.", icon: "magnifyingglass")
                    } else {
                        QcItemTemplateCardList(
                            title: "Sellers",
                            rows: QcRowProjector.matching(ds_sellers_rows, query: state_query).map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "COMPANY_NAME"),
                                    subtitle: "Contact email: \(QcRowProjector.string(row, key: "CONTACT_EMAIL")) · Joined date: \(QcRowProjector.string(row, key: "JOINED_DATE"))",
                                    description: "",
                                    badge: QcRowProjector.string(row, key: "STATUS"),
                                    trailing: "",
                                    image: "",
                                    accent: "info"
                                )
                            },
                            accent: "info",
                            onSelect: { selected in
                                let item = ds_sellers_rows.first(where: { $0.id == selected.id })
                                Task { await executeActionById("documents", item: item) }
                            }
                        )
                    }
                    QcActionGroup(items: [
                        QcActionItem(id: "suspendSeller", title: "Suspend", style: "secondary", disabled: false, busy: busyActionIds.contains("suspendSeller")) { triggerAction("suspendSeller") },
                        QcActionItem(id: "terms", title: "Commission terms", style: "secondary", disabled: false, busy: busyActionIds.contains("terms")) { triggerAction("terms") }
                    ])
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .safeAreaInset(edge: .bottom) {
            QcStickyActionBar(items: [
                QcActionItem(id: "rejectSeller", title: "Reject", style: "secondary", disabled: false, busy: busyActionIds.contains("rejectSeller")) { triggerAction("rejectSeller") },
                QcActionItem(id: "approveSeller", title: "Approve", style: "primary", disabled: false, busy: busyActionIds.contains("approveSeller")) { triggerAction("approveSeller") }
            ])
        }
        .navigationTitle("Sellers")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onChange(of: [String(describing: state_status)]) { _, _ in
            refresh_sellers?.cancel()
            ds_sellers_token = UUID()
            ds_sellers_loading = true
            ds_sellers_rows = []
            ds_sellers_record = [:]
            refresh_sellers = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_sellers()
            }
        }
        .onDisappear { refresh_sellers?.cancel() }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "SellerQueue" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_sellers()
    }

    @MainActor
    private func loadDataSource_sellers() async {
        let token = UUID()
        ds_sellers_token = token
        ds_sellers_loading = true
        ds_sellers_error = nil
        let path = state_status.isEmpty || state_status == "all"
            ? "/api/seller-management-module/sellers"
            : "/api/seller-management-module/sellers/get-by-status/\((state_status).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_sellers_token == token else { return }
            ds_sellers_record = QcRecordReader.decodeObject(data)
            ds_sellers_rows = GatewayRows.decode(data).rows
            ds_sellers_loading = false
        } catch {
            guard ds_sellers_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_sellers_record = [:]
                ds_sellers_rows = []
                ds_sellers_loading = false
                return
            }
            ds_sellers_record = [:]
            ds_sellers_rows = []
            ds_sellers_error = PortalErrors.record(error)
            ds_sellers_loading = false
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
            state_status = "all"
        case "approveSeller":
            guard await QcApprovalPrompt.confirm(title: "Approve", message: "Approve selected sellers?", accept: "Confirm", cancel: "Cancel") else { return }
            guard await QcDeviceGate.authenticate(reason: "Approve", allowDeviceCredential: true) else {
                toast.show("Authentication required.")
                return
            }
            var writeSucceeded = false
            let path = "/api/seller-management-module/sellers/approve/\((QcRecordReader.stringValue(ds_sellers_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            let body: [String: Any] = [:]
            do {
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "SellerQueue"])
                await loadDataSource_sellers()
                toast.show("Approve completed.")
            }
        case "suspendSeller":
            guard await QcApprovalPrompt.confirm(title: "Suspend", message: "Suspend? This changes the record immediately.", accept: "Confirm", cancel: "Cancel") else { return }
            guard await QcDeviceGate.authenticate(reason: "Suspend", allowDeviceCredential: true) else {
                toast.show("Authentication required.")
                return
            }
            var writeSucceeded = false
            let path = "/api/seller-management-module/sellers/suspend/\((QcRecordReader.stringValue(ds_sellers_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            let body: [String: Any] = [:]
            do {
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "SellerQueue"])
                await loadDataSource_sellers()
                toast.show("Suspend completed.")
            }
        case "rejectSeller":
            guard await QcApprovalPrompt.confirm(title: "Reject", message: "Reject? This changes the record immediately.", accept: "Confirm", cancel: "Cancel") else { return }
            guard await QcDeviceGate.authenticate(reason: "Reject", allowDeviceCredential: true) else {
                toast.show("Authentication required.")
                return
            }
            var writeSucceeded = false
            let path = "/api/seller-management-module/sellers/reject/\((QcRecordReader.stringValue(ds_sellers_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            let body: [String: Any] = [:]
            do {
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "SellerQueue"])
                await loadDataSource_sellers()
                toast.show("Reject completed.")
            }
        case "documents":
            navDestination = QcScreenRoute(name: "SellerDocumentReview", keys: [(item.map { QcRowProjector.string($0, key: "id") } ?? QcRecordReader.stringValue(ds_sellers_record, key: "id"))])
        case "terms":
            navDestination = QcScreenRoute(name: "SellerCommissionDetail", keys: [(item.map { QcRowProjector.string($0, key: "id") } ?? QcRecordReader.stringValue(ds_sellers_record, key: "id"))])
        default:
            break
        }
    }
}
