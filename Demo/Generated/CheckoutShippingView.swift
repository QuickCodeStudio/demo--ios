import SwiftUI

/// Generated from Screen JSON (CheckoutShipping). Do not hand-edit.
struct CheckoutShippingView: View {
    let amount: String
    let sellerId: String
    let sku: String

    init(amount: String = "", sellerId: String = "", sku: String = "") {
        self.amount = amount
        self.sellerId = sellerId
        self.sku = sku
    }

    init(keys: [String]) {
        self.amount = keys.indices.contains(0) ? keys[0] : ""
        self.sellerId = keys.indices.contains(1) ? keys[1] : ""
        self.sku = keys.indices.contains(2) ? keys[2] : ""
    }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_methods_record: [String: Any] = [:]
    @State private var ds_methods_rows: [GatewayRow] = []
    @State private var ds_methods_loading: Bool = false
    @State private var ds_methods_error: String? = nil
    @State private var ds_methods_token: UUID = UUID()
    private var screenDraft: QcScreenDraft {
        QcScreenDraft(scope: [session.screenClaim("sub"), session.email, session.permissionGroup, "OrderManagementModule", "CheckoutShipping", routeSignature])
    }
    private func restoreDraft() {
        do {
            let fields = try screenDraft.load()
            state_dropoffCoord = fields["dropoffCoord"] as? String ?? ""
            state_shippingAddress = fields["shippingAddress"] as? String ?? ""
            state_shippingMethodId = fields["shippingMethodId"] as? String ?? ""
        } catch { toast.show("Could not restore draft.") }
    }
    @State private var state_dropoffCoord: String = ""
    @State private var state_shippingAddress: String = ""
    @State private var state_shippingMethodId: String = ""
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { String(describing: amount) + "|" + String(describing: sellerId) + "|" + String(describing: sku) }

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
                    QcSummaryCard(title: "Checkout", subtitle: "\(sku) · \(amount)", badge: "", accent: "primary")
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Delivery address").font(.subheadline.weight(.semibold))
                        TextField("Delivery address", text: $state_shippingAddress)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    if ds_methods_loading && ds_methods_rows.isEmpty {
                        QcSectionStateCard(title: "Shipping methods", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_methods() } })
                    } else if let err = ds_methods_error, ds_methods_rows.isEmpty {
                        QcSectionStateCard(title: "Shipping methods", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_methods() } })
                    } else if ds_methods_rows.isEmpty {
                        if QcRecordReader.equals(state_shippingMethodId, "__never__") {
                            QcEmptyState(title: "No shipping methods", subtitle: "Active methods appear when available.", icon: "tray", actionTitle: "Reset", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else {
                        QcItemTemplateCardList(
                            title: "Shipping methods",
                            rows: ds_methods_rows.map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "NAME"),
                                    subtitle: row.subtitle,
                                    description: "",
                                    badge: "",
                                    trailing: QcRowProjector.format(QcRowProjector.string(row, key: "COST"), format: "number", currency: ""),
                                    image: "",
                                    accent: "neutral"
                                )
                            },
                            accent: "neutral",
                            onSelect: nil
                        )
                    }
                    QcMapViewPanel(title: "Drop-off map", selectedCoordinate: $state_dropoffCoord, pins: [])
                    QcLocationPicker(value: $state_dropoffCoord, title: "Use my location")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .safeAreaInset(edge: .bottom) {
            QcStickyActionBar(items: [
                QcActionItem(id: "selectMethod", title: "Use this method", style: "primary", disabled: false, busy: busyActionIds.contains("selectMethod")) { triggerAction("selectMethod") },
                QcActionItem(id: "saveDraft", title: "Save draft", style: "secondary", disabled: false, busy: busyActionIds.contains("saveDraft")) { triggerAction("saveDraft") },
                QcActionItem(id: "placeOrder", title: "Place order", style: "primary", disabled: false, busy: busyActionIds.contains("placeOrder")) { triggerAction("placeOrder") }
            ])
        }
        .navigationTitle("Checkout")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            restoreDraft()
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "CheckoutShipping" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_methods()
    }

    @MainActor
    private func loadDataSource_methods() async {
        let token = UUID()
        ds_methods_token = token
        ds_methods_loading = true
        ds_methods_error = nil
        let path = "/api/order-management-module/shipping-methods/get-active"
        do {
            let data = try await session.pathData(path)
            guard ds_methods_token == token else { return }
            ds_methods_record = QcRecordReader.decodeObject(data)
            ds_methods_rows = GatewayRows.decode(data).rows
            ds_methods_loading = false
        } catch {
            guard ds_methods_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_methods_record = [:]
                ds_methods_rows = []
                ds_methods_loading = false
                return
            }
            ds_methods_error = PortalErrors.record(error)
            ds_methods_loading = false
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
            state_shippingMethodId = ""
        case "selectMethod":
            state_shippingMethodId = QcRecordReader.stringValue(ds_methods_record, key: "id")
        case "saveDraft":
            do {
                try screenDraft.save([
                    "dropoffCoord": state_dropoffCoord,
                    "shippingAddress": state_shippingAddress,
                    "shippingMethodId": state_shippingMethodId,
                ])
                toast.show("Draft saved.")
            } catch {
                toast.show("Could not update draft.")
            }
        case "placeOrder":
            guard await QcApprovalPrompt.confirm(title: "Place order", message: "Place this order?", accept: "Confirm", cancel: "Cancel") else { return }
            var writeSucceeded = false
            let path = "/api/order-management-module/orders"
            var body: [String: Any] = [:]
            do {
                body["shippingMethodId"] = try QcMediaStore.jsonValue(((state_shippingMethodId) as Any? ?? NSNull()))
                body["dropoffCoordinates"] = try QcMediaStore.jsonValue(((state_dropoffCoord) as Any? ?? NSNull()))
                body["sellerId"] = try QcMediaStore.jsonValue(((sellerId) as Any? ?? NSNull()))
                body["totalAmount"] = try QcMediaStore.jsonValue(((amount) as Any? ?? NSNull()))
                body["shippingAddress"] = try QcMediaStore.jsonValue(((state_shippingAddress) as Any? ?? NSNull()))
                _ = try await session.pathJSON(path, method: "POST", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "CheckoutShipping"])
            }
        default:
            break
        }
    }
}
