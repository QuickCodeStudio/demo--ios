import SwiftUI

/// Generated from Screen JSON (AllOrders). Do not hand-edit.
struct AllOrdersView: View {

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
    @State private var state_customerId: String = ""
    @State private var state_query: String = ""
    @State private var state_status: String = "all"
    @State private var field_customerPick_label: String = ""
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "AllOrders" }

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
                    QcEntityPickerField(
                        title: "Customer",
                        endpointPath: "/api/order-management-module/orders",
                        displayField: "customerId",
                        valueField: "customerId",
                        minSearchLength: 1,
                        isRequired: false,
                        errorText: nil,
                        selectedValue: $state_customerId,
                        selectedLabel: $field_customerPick_label
                    )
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
                        QcSectionStateCard(title: "Orders", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_orders() } })
                    } else if let err = ds_orders_error, ds_orders_rows.isEmpty {
                        QcSectionStateCard(title: "Orders", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_orders() } })
                    } else if ds_orders_rows.isEmpty {
                        if QcRecordReader.equals(state_customerId, "") {
                            QcEmptyState(title: "Pick a customer", subtitle: "Choose a customer to load orders.", icon: "tray", actionTitle: "Clear customer", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else {
                        QcItemTemplateCardList(
                            title: "Orders",
                            rows: ds_orders_rows.map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "ORDER_NUMBER"),
                                    subtitle: "Order date: \(QcRowProjector.string(row, key: "ORDER_DATE"))",
                                    description: "",
                                    badge: QcRowProjector.string(row, key: "STATUS"),
                                    trailing: QcRowProjector.format(QcRowProjector.string(row, key: "TOTAL_AMOUNT"), format: "number", currency: ""),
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
        .navigationTitle("All orders")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onChange(of: [String(describing: state_customerId), String(describing: state_status)]) { _, _ in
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
            if (note.userInfo?["screenId"] as? String) != "AllOrders" {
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
        if state_customerId.isEmpty {
            ds_orders_record = [:]
            ds_orders_rows = []
            ds_orders_loading = false
            return
        }
        let path = state_status.isEmpty || state_status == "all"
            ? "/api/order-management-module/orders/get-by-customer-id/\((state_customerId).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            : "/api/order-management-module/orders/get-by-customer-and-status/\((state_customerId).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")/\((state_status).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_orders_token == token else { return }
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
            ds_orders_record = [:]
            ds_orders_rows = []
            ds_orders_error = PortalErrors.record(error)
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
            state_customerId = ""
        default:
            break
        }
    }
}
