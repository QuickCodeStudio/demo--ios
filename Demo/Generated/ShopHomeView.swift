import SwiftUI

/// Generated from Screen JSON (ShopHome). Do not hand-edit.
struct ShopHomeView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var state_selectedShortcuts: String = "products,orders,brands"
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "ShopHome" }

    var body: some View {
        if session.canOpenScreen(roles: ["Buyer", "Public"]) {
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
                    QcSummaryCard(title: "Shop", subtitle: "Browse catalog, find stores, and track orders", badge: "", accent: "primary")
                    QcShortcutGrid(columns: 3) {
                        if true {
                        QcShortcutTile(title: "Products", icon: "bag", disabled: false) {
                            triggerAction("openProducts")
                        }
                        }
                        if true {
                        QcShortcutTile(title: "Brands", icon: "tag", disabled: false) {
                            triggerAction("openBrands")
                        }
                        }
                        if true {
                        QcShortcutTile(title: "Categories", icon: "square.grid.2x2", disabled: false) {
                            triggerAction("openCategories")
                        }
                        }
                        if true {
                        QcShortcutTile(title: "My orders", icon: "list.bullet", disabled: false) {
                            triggerAction("openMyorders")
                        }
                        }
                        if true {
                        QcShortcutTile(title: "Find stores", icon: "map", disabled: false) {
                            triggerAction("openFindstores")
                        }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Shop")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "ShopHome" {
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
        case "openProducts":
            navDestination = QcScreenRoute(name: "ProductBrowse", keys: [])
        case "openBrands":
            navDestination = QcScreenRoute(name: "BrandBrowse", keys: [])
        case "openCategories":
            navDestination = QcScreenRoute(name: "CategoryBrowse", keys: [])
        case "openMyorders":
            navDestination = QcScreenRoute(name: "MyOrders", keys: [])
        case "openFindstores":
            navDestination = QcScreenRoute(name: "StoreLocator", keys: [])
        default:
            break
        }
    }
}
