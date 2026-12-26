import SwiftUI

/// Generated from Screen JSON (ProductApproval). Do not hand-edit.
struct ProductApprovalView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_pending_record: [String: Any] = [:]
    @State private var ds_pending_rows: [GatewayRow] = []
    @State private var ds_pending_loading: Bool = false
    @State private var ds_pending_error: String? = nil
    @State private var ds_pending_token: UUID = UUID()
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "ProductApproval" }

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
                    if ds_pending_loading && ds_pending_rows.isEmpty {
                        QcSectionStateCard(title: "Pending approval", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_pending() } })
                    } else if let err = ds_pending_error, ds_pending_rows.isEmpty {
                        QcSectionStateCard(title: "Pending approval", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_pending() } })
                    } else if ds_pending_rows.isEmpty {
                        QcEmptyState(title: "No pending products", subtitle: "Nothing waiting for approval.", icon: "tray")
                    } else {
                        QcItemTemplateCardList(
                            title: "Pending approval",
                            rows: ds_pending_rows.map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "NAME"),
                                    subtitle: "Sku: \(QcRowProjector.string(row, key: "SKU"))",
                                    description: "",
                                    badge: "",
                                    trailing: "",
                                    image: QcRowProjector.string(row, key: "PHOTO"),
                                    accent: "warning"
                                )
                            },
                            accent: "warning",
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
                QcActionItem(id: "rejectProduct", title: "Reject", style: "secondary", disabled: false, busy: busyActionIds.contains("rejectProduct")) { triggerAction("rejectProduct") },
                QcActionItem(id: "approveProduct", title: "Approve", style: "primary", disabled: false, busy: busyActionIds.contains("approveProduct")) { triggerAction("approveProduct") }
            ])
        }
        .navigationTitle("Product approval")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "ProductApproval" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_pending()
    }

    @MainActor
    private func loadDataSource_pending() async {
        let token = UUID()
        ds_pending_token = token
        ds_pending_loading = true
        ds_pending_error = nil
        let path = "/api/product-catalog-module/products/get-pending-approval"
        do {
            let data = try await session.pathData(path)
            guard ds_pending_token == token else { return }
            ds_pending_record = QcRecordReader.decodeObject(data)
            ds_pending_rows = GatewayRows.decode(data).rows
            ds_pending_loading = false
        } catch {
            guard ds_pending_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_pending_record = [:]
                ds_pending_rows = []
                ds_pending_loading = false
                return
            }
            ds_pending_error = PortalErrors.record(error)
            ds_pending_loading = false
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
        case "approveProduct":
            guard await QcApprovalPrompt.confirm(title: "Approve", message: "Approve selected products?", accept: "Confirm", cancel: "Cancel") else { return }
            guard await QcDeviceGate.authenticate(reason: "Approve", allowDeviceCredential: false) else {
                toast.show("Authentication required.")
                return
            }
            var writeSucceeded = false
            let path = "/api/product-catalog-module/products/approve/\((QcRecordReader.stringValue(ds_pending_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            let body: [String: Any] = [:]
            do {
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "ProductApproval"])
                await loadDataSource_pending()
                toast.show("Approve completed.")
            }
        case "rejectProduct":
            guard await QcApprovalPrompt.confirm(title: "Reject", message: "Reject? This changes the record immediately.", accept: "Confirm", cancel: "Cancel") else { return }
            var writeSucceeded = false
            let path = "/api/product-catalog-module/products/reject/\((QcRecordReader.stringValue(ds_pending_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            let body: [String: Any] = [:]
            do {
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "ProductApproval"])
                await loadDataSource_pending()
                toast.show("Reject completed.")
            }
        default:
            break
        }
    }
}
