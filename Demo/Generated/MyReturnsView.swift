import SwiftUI

/// Generated from Screen JSON (MyReturns). Do not hand-edit.
struct MyReturnsView: View {
    let orderId: String

    init(orderId: String = "") {
        self.orderId = orderId
    }

    init(keys: [String]) {
        self.orderId = keys.indices.contains(0) ? keys[0] : ""
    }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_requests_record: [String: Any] = [:]
    @State private var ds_requests_rows: [GatewayRow] = []
    @State private var ds_requests_loading: Bool = false
    @State private var ds_requests_error: String? = nil
    @State private var ds_requests_token: UUID = UUID()
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { String(describing: orderId) }

    var body: some View {
        if session.canOpenScreen(roles: ["Buyer"]) {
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
                    if ds_requests_loading && ds_requests_rows.isEmpty {
                        QcSectionStateCard(title: "Return status", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_requests() } })
                    } else if let err = ds_requests_error, ds_requests_rows.isEmpty {
                        QcSectionStateCard(title: "Return status", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_requests() } })
                    } else if ds_requests_rows.isEmpty {
                        QcEmptyState(title: "No returns for this order", subtitle: "", icon: "tray")
                    } else {
                        QcItemTemplateCardList(
                            title: "Return status",
                            rows: ds_requests_rows.map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "REASON"),
                                    subtitle: "Requested date: \(QcRowProjector.string(row, key: "REQUESTED_DATE"))",
                                    description: "",
                                    badge: QcRowProjector.string(row, key: "STATUS"),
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
        .navigationTitle("My requests")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "MyReturns" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_requests()
    }

    @MainActor
    private func loadDataSource_requests() async {
        let token = UUID()
        ds_requests_token = token
        ds_requests_loading = true
        ds_requests_error = nil
        let path = "/api/order-management-module/return-requests/get-by-order-id/\((orderId).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_requests_token == token else { return }
            ds_requests_record = QcRecordReader.decodeObject(data)
            ds_requests_rows = GatewayRows.decode(data).rows
            ds_requests_loading = false
        } catch {
            guard ds_requests_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_requests_record = [:]
                ds_requests_rows = []
                ds_requests_loading = false
                return
            }
            ds_requests_error = PortalErrors.record(error)
            ds_requests_loading = false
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
        default:
            break
        }
    }
}
