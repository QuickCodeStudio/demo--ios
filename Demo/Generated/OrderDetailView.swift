import SwiftUI
import UIKit

/// Generated from Screen JSON (OrderDetail). Do not hand-edit.
struct OrderDetailView: View {
    let orderNumber: String

    init(orderNumber: String = "") {
        self.orderNumber = orderNumber
    }

    init(keys: [String]) {
        self.orderNumber = keys.indices.contains(0) ? keys[0] : ""
    }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_order_record: [String: Any] = [:]
    @State private var ds_order_rows: [GatewayRow] = []
    @State private var ds_order_loading: Bool = false
    @State private var ds_order_error: String? = nil
    @State private var ds_order_token: UUID = UUID()
    @State private var ds_items_record: [String: Any] = [:]
    @State private var ds_items_rows: [GatewayRow] = []
    @State private var ds_items_loading: Bool = false
    @State private var ds_items_error: String? = nil
    @State private var ds_items_token: UUID = UUID()
    @State private var state_view: String = "items"
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { String(describing: orderNumber) }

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
                    if ds_order_loading && ds_order_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: true, errorMessage: nil, emptyMessage: "", onRetry: { Task { await loadDataSource_order() } })
                    } else if let err = ds_order_error, ds_order_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: false, errorMessage: err, emptyMessage: "", onRetry: { Task { await loadDataSource_order() } })
                    } else {
                        QcSummaryCard(title: QcRecordReader.stringValue(ds_order_record, key: "orderNumber"), subtitle: QcRecordReader.stringValue(ds_order_record, key: "orderDate"), badge: QcRecordReader.stringValue(ds_order_record, key: "status"), accent: "info")
                    }
                    QcSectionGrid(columns: 2) {
                        QcMetricCard(title: "Total", value: QcRecordReader.stringValue(ds_order_record, key: "totalAmount"), format: "currency", currency: "", accent: "neutral")
                        QcMetricCard(title: "Status", value: QcRecordReader.stringValue(ds_order_record, key: "status"), format: "", currency: "", accent: "neutral")
                    }
                    QcActionGroup(items: [
                        QcActionItem(id: "openMap", title: "Map", style: "secondary", disabled: false, busy: busyActionIds.contains("openMap")) { triggerAction("openMap") },
                        QcActionItem(id: "callSupport", title: "Call", style: "secondary", disabled: false, busy: busyActionIds.contains("callSupport")) { triggerAction("callSupport") },
                        QcActionItem(id: "copyOrderNumber", title: "Copy order #", style: "secondary", disabled: false, busy: busyActionIds.contains("copyOrderNumber")) { triggerAction("copyOrderNumber") }
                    ])
                    Picker("", selection: $state_view) {
                        Text("Items").tag("items")
                        Text("Overview").tag("overview")
                    }
                    .pickerStyle(.segmented)
                    if QcRecordReader.equals(state_view, "items") {
                        if ds_items_loading && ds_items_rows.isEmpty {
                            QcSectionStateCard(title: "Order items", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_items() } })
                        } else if let err = ds_items_error, ds_items_rows.isEmpty {
                            QcSectionStateCard(title: "Order items", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_items() } })
                        } else if ds_items_rows.isEmpty {
                            QcSectionStateCard(title: "Order items", isLoading: false, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_items() } })
                        } else {
                            QcItemTemplateCardList(
                                title: "Order items",
                                rows: ds_items_rows.map { row in
                                    QcTemplatedRow(
                                        id: row.id,
                                        title: QcRowProjector.string(row, key: "PRODUCT_NAME"),
                                        subtitle: "Sku: \(QcRowProjector.string(row, key: "SKU")) · Quantity: \(QcRowProjector.string(row, key: "QUANTITY"))",
                                        description: "",
                                        badge: "",
                                        trailing: QcRowProjector.format(QcRowProjector.string(row, key: "TOTAL_PRICE"), format: "number", currency: ""),
                                        image: "",
                                        accent: "neutral"
                                    )
                                },
                                accent: "neutral",
                                onSelect: nil
                            )
                        }
                    }
                    QcActionGroup(items: [
                        QcActionItem(id: "newReturn", title: "Request return", style: "secondary", disabled: false, busy: busyActionIds.contains("newReturn")) { triggerAction("newReturn") },
                        QcActionItem(id: "myReturns", title: "Track returns", style: "secondary", disabled: false, busy: busyActionIds.contains("myReturns")) { triggerAction("myReturns") }
                    ])
                    if QcRecordReader.equals(state_view, "overview") {
                        if ds_order_loading && ds_order_record.isEmpty {
                            QcSectionStateCard(title: "", isLoading: true, errorMessage: nil, emptyMessage: "", onRetry: { Task { await loadDataSource_order() } })
                        } else if let err = ds_order_error, ds_order_record.isEmpty {
                            QcSectionStateCard(title: "", isLoading: false, errorMessage: err, emptyMessage: "", onRetry: { Task { await loadDataSource_order() } })
                        } else {
                            PortalValueList(values: [
                                PortalValue(id: "orderNumber", label: "Order Number", text: QcRecordReader.stringValue(ds_order_record, key: "orderNumber"), kind: .text),
                                PortalValue(id: "status", label: "Status", text: QcRecordReader.stringValue(ds_order_record, key: "status"), kind: .text),
                                PortalValue(id: "totalAmount", label: "Total Amount", text: QcRecordReader.stringValue(ds_order_record, key: "totalAmount"), kind: .text),
                                PortalValue(id: "orderDate", label: "Order Date", text: QcRecordReader.stringValue(ds_order_record, key: "orderDate"), kind: .text)
                            ])
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .safeAreaInset(edge: .bottom) {
            QcStickyActionBar(items: [
                QcActionItem(id: "cancelOrder", title: "Cancel order", style: "secondary", disabled: false, busy: busyActionIds.contains("cancelOrder")) { triggerAction("cancelOrder") }
            ])
        }
        .navigationTitle("Order")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "OrderDetail" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        // Dependent sources bind to a parent record; load in dependency order.
        await loadDataSource_order()
        await loadDataSource_items()
    }

    @MainActor
    private func loadDataSource_order() async {
        let token = UUID()
        ds_order_token = token
        ds_order_loading = true
        ds_order_error = nil
        let path = "/api/order-management-module/orders/get-by-order-number/\((orderNumber).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_order_token == token else { return }
            ds_order_record = QcRecordReader.decodeObject(data)
            ds_order_rows = GatewayRows.decode(data).rows
            ds_order_loading = false
        } catch {
            guard ds_order_token == token else { return }
            ds_order_error = PortalErrors.record(error)
            ds_order_loading = false
        }
    }

    @MainActor
    private func loadDataSource_items() async {
        let token = UUID()
        ds_items_token = token
        ds_items_loading = true
        ds_items_error = nil
        let path = "/api/order-management-module/order-items/get-by-order-id/\((QcRecordReader.stringValue(ds_order_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        let cacheKey = QcScreenDraft.storageKey([session.screenClaim("sub"), session.email, session.permissionGroup, "OrderManagementModule", "OrderDetail", "items", routeSignature, path])
        if let cached = QcOfflineOutboxStore.shared.loadCachedData(key: cacheKey) {
            ds_items_record = QcRecordReader.decodeObject(cached)
            ds_items_rows = GatewayRows.decode(cached).rows
        }
        do {
            let data = try await session.pathData(path)
            guard ds_items_token == token else { return }
            QcOfflineOutboxStore.shared.saveCachedData(data, key: cacheKey)
            ds_items_record = QcRecordReader.decodeObject(data)
            ds_items_rows = GatewayRows.decode(data).rows
            ds_items_loading = false
        } catch {
            guard ds_items_token == token else { return }
            if ds_items_record.isEmpty && ds_items_rows.isEmpty {
                ds_items_error = PortalErrors.record(error)
            }
            ds_items_loading = false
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
        case "cancelOrder":
            guard await QcApprovalPrompt.confirm(title: "Cancel order", message: "Cancel order? This changes the record immediately.", accept: "Confirm", cancel: "Cancel") else { return }
            guard await QcDeviceGate.authenticate(reason: "Cancel order", allowDeviceCredential: true) else {
                toast.show("Authentication required.")
                return
            }
            var writeSucceeded = false
            let path = "/api/order-management-module/orders/cancel-order/\((QcRecordReader.stringValue(ds_order_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            let body: [String: Any] = [:]
            do {
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "OrderDetail"])
                await loadDataSource_order()
                toast.show("Cancel order completed.")
            }
        case "openMap":
            let query = (QcRecordReader.stringValue(ds_order_record, key: "shippingAddress")).addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            if let url = URL(string: "http://maps.apple.com/?q=\(query)"), !query.isEmpty { openURL(url) }
            else { toast.show("Address not found.") }
        case "callSupport":
            let phone = (QcRecordReader.stringValue(ds_order_record, key: "customerPhone")).filter { $0.isNumber || $0 == "+" }
            if let url = URL(string: "tel://\(phone)"), !phone.isEmpty { openURL(url) }
            else { toast.show("Phone number not found.") }
        case "copyOrderNumber":
            UIPasteboard.general.string = QcRecordReader.stringValue(ds_order_record, key: "orderNumber")
            toast.show("Copied to clipboard.")
        case "newReturn":
            navDestination = QcScreenRoute(name: "ReturnForm", keys: [(item.map { QcRowProjector.string($0, key: "id") } ?? QcRecordReader.stringValue(ds_items_record, key: "id")), (item.map { QcRowProjector.string($0, key: "id") } ?? QcRecordReader.stringValue(ds_order_record, key: "id")), (item.map { QcRowProjector.string($0, key: "productName") } ?? QcRecordReader.stringValue(ds_items_record, key: "productName"))])
        case "myReturns":
            navDestination = QcScreenRoute(name: "MyReturns", keys: [(item.map { QcRowProjector.string($0, key: "id") } ?? QcRecordReader.stringValue(ds_order_record, key: "id"))])
        default:
            break
        }
    }
}
