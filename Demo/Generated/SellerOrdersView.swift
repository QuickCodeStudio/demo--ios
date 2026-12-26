import SwiftUI

/// Generated from Screen JSON (SellerOrders). Do not hand-edit.
struct SellerOrdersView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_orders_record: [String: Any] = [:]
    @State private var ds_orders_rows: [GatewayRow] = []
    @State private var ds_orders_loading: Bool = false
    @State private var ds_orders_error: String? = nil
    @State private var ds_orders_token: UUID = UUID()
    @State private var refresh_orders: Task<Void, Never>?
    @State private var state_query: String = ""
    @State private var state_status: String = "all"
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "SellerOrders" }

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
                    QcOfflineSyncBanner()
                    QcSearchBar(text: $state_query, placeholder: "Search seller orders")
                    QcFilterChips(selection: $state_status, multi: false, options: [
                        QcChipOption(id: "all", title: "All"),
                        QcChipOption(id: "PENDING_PAYMENT", title: "Awaiting payment"),
                        QcChipOption(id: "PROCESSING", title: "Processing"),
                        QcChipOption(id: "SHIPPED", title: "Shipped"),
                        QcChipOption(id: "DELIVERED", title: "Delivered"),
                        QcChipOption(id: "COMPLETED", title: "Completed"),
                        QcChipOption(id: "CANCELLED", title: "Cancelled"),
                        QcChipOption(id: "RETURN_REQUESTED", title: "Return requested")
                    ])
                    if ds_orders_loading && ds_orders_rows.isEmpty {
                        QcSectionStateCard(title: "Seller orders", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_orders() } })
                    } else if let err = ds_orders_error, ds_orders_rows.isEmpty {
                        QcSectionStateCard(title: "Seller orders", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_orders() } })
                    } else if ds_orders_rows.isEmpty {
                        if !QcRecordReader.equals(state_status, "all") {
                            QcEmptyState(title: "No orders match", subtitle: "Clear filters to see every order.", icon: "tray", actionTitle: "Clear filters", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else if QcRowProjector.matching(ds_orders_rows, query: state_query).isEmpty {
                        QcEmptyState(title: "No results", subtitle: "Try a different search.", icon: "magnifyingglass")
                    } else {
                        QcItemTemplateCardList(
                            title: "Seller orders",
                            rows: QcRowProjector.matching(ds_orders_rows, query: state_query).map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "ORDER_NUMBER"),
                                    subtitle: "Order date: \(QcRowProjector.string(row, key: "ORDER_DATE"))",
                                    description: "",
                                    badge: QcRowProjector.string(row, key: "STATUS"),
                                    trailing: QcRowProjector.format(QcRowProjector.string(row, key: "TOTAL_AMOUNT"), format: "number", currency: ""),
                                    image: "",
                                    accent: "info"
                                )
                            },
                            accent: "info",
                            onSelect: { selected in
                                let item = ds_orders_rows.first(where: { $0.id == selected.id })
                                Task { await executeActionById("openShipment", item: item) }
                            }
                        )
                    }
                    QcActionGroup(items: [
                        QcActionItem(id: "openShipment", title: "Shipment", style: "secondary", disabled: false, busy: busyActionIds.contains("openShipment")) { triggerAction("openShipment") }
                    ])
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Seller orders")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onChange(of: [String(describing: state_status)]) { _, _ in
            refresh_orders?.cancel()
            ds_orders_token = UUID()
            ds_orders_loading = true
            ds_orders_rows = []
            ds_orders_record = [:]
            refresh_orders = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_orders()
            }
        }
        .onDisappear { refresh_orders?.cancel() }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "SellerOrders" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_orders()
    }

    @MainActor
    private func loadDataSource_orders() async {
        let token = UUID()
        ds_orders_token = token
        ds_orders_loading = true
        ds_orders_error = nil
        let path = state_status.isEmpty || state_status == "all"
            ? "/api/order-management-module/orders/get-by-seller-id/\((session.screenClaim("SELLER_ID")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            : "/api/order-management-module/orders/get-by-seller-and-status/\((session.screenClaim("SELLER_ID")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")/\((state_status).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        let cacheKey = QcScreenDraft.storageKey([session.screenClaim("sub"), session.email, session.permissionGroup, "OrderManagementModule", "SellerOrders", "orders", routeSignature, path])
        if let cached = QcOfflineOutboxStore.shared.loadCachedData(key: cacheKey) {
            ds_orders_record = QcRecordReader.decodeObject(cached)
            ds_orders_rows = GatewayRows.decode(cached).rows
        } else {
            ds_orders_record = [:]
            ds_orders_rows = []
        }
        do {
            let data = try await session.pathData(path)
            guard ds_orders_token == token else { return }
            QcOfflineOutboxStore.shared.saveCachedData(data, key: cacheKey)
            ds_orders_record = QcRecordReader.decodeObject(data)
            ds_orders_rows = GatewayRows.decode(data).rows
            ds_orders_loading = false
        } catch {
            guard ds_orders_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_orders_record = [:]
                ds_orders_rows = []
                ds_orders_loading = false
                return
            }
            if ds_orders_record.isEmpty && ds_orders_rows.isEmpty {
                ds_orders_error = PortalErrors.record(error)
            }
            ds_orders_loading = false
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
        case "openShipment":
            navDestination = QcScreenRoute(name: "ShipmentDetail", keys: [(item.map { QcRowProjector.string($0, key: "id") } ?? QcRecordReader.stringValue(ds_orders_record, key: "id"))])
        default:
            break
        }
    }
}
