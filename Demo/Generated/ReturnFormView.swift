import SwiftUI

/// Generated from Screen JSON (ReturnForm). Do not hand-edit.
struct ReturnFormView: View {
    let itemId: String
    let orderId: String
    let product: String

    init(itemId: String = "", orderId: String = "", product: String = "") {
        self.itemId = itemId
        self.orderId = orderId
        self.product = product
    }

    init(keys: [String]) {
        self.itemId = keys.indices.contains(0) ? keys[0] : ""
        self.orderId = keys.indices.contains(1) ? keys[1] : ""
        self.product = keys.indices.contains(2) ? keys[2] : ""
    }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var state_reason: String = ""
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { String(describing: itemId) + "|" + String(describing: orderId) + "|" + String(describing: product) }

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
                    QcSummaryCard(title: "Item to return", subtitle: product, badge: "", accent: "neutral")
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Why are you returning this item?").font(.subheadline.weight(.semibold))
                        TextField("Why are you returning this item?", text: $state_reason, axis: .vertical)
                            .lineLimit(3...6)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .safeAreaInset(edge: .bottom) {
            QcStickyActionBar(items: [
                QcActionItem(id: "sendRequest", title: "Submit request", style: "secondary", disabled: false, busy: busyActionIds.contains("sendRequest")) { triggerAction("sendRequest") }
            ])
        }
        .navigationTitle("Return request form")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "ReturnForm" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        // No declared dataSources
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
        case "sendRequest":
            guard await QcApprovalPrompt.confirm(title: "Submit request", message: "Submit a return request for this item?", accept: "Confirm", cancel: "Cancel") else { return }
            var writeSucceeded = false
            let path = "/api/order-management-module/return-requests"
            var body: [String: Any] = [:]
            do {
                body["orderId"] = try QcMediaStore.jsonValue(((orderId) as Any? ?? NSNull()))
                body["orderItemId"] = try QcMediaStore.jsonValue(((itemId) as Any? ?? NSNull()))
                body["reason"] = try QcMediaStore.jsonValue(((state_reason) as Any? ?? NSNull()))
                _ = try await session.pathJSON(path, method: "POST", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "ReturnForm"])
            }
        default:
            break
        }
    }
}
