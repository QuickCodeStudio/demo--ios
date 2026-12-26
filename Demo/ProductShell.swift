import SwiftUI

/// Product / Demo target: analysis screens in the shared portal shell.
enum AppShellContent {
    static let loadsRemoteMenus = false
    static let combinesApplications = true
    static let guestApplication = "Customer site"
    static let groupApplications = ShellCatalog.groupApplications

    static var homePage: ShellPage {
        ShellPage(id: "home", title: "Home", symbol: "rectangle.3.group.fill", group: "Overview", route: .home)
    }

    static var menuPages: [ShellPage] { ShellCatalog.menuPages }

    @ViewBuilder
    static func homeDashboard(pages: [ShellPage], open: @escaping (ShellPage) -> Void) -> some View {
        ProductHomeView(pages: pages, open: open)
    }

    @ViewBuilder
    static func resourcePage(module: String, model: String, title: String) -> some View {
        switch title {
        case "Shop", "ShopHome":
            ShopHomeView(keys: [])
        case "Products", "ProductBrowse":
            ProductBrowseView(keys: [])
        case "Product", "ProductDetail":
            ProductDetailView(keys: [])
        case "Seller products", "SellerProducts":
            SellerProductsView(keys: [])
        case "Product approval", "ProductApproval":
            ProductApprovalView(keys: [])
        case "Brands", "BrandBrowse":
            BrandBrowseView(keys: [])
        case "Categories", "CategoryBrowse":
            CategoryBrowseView(keys: [])
        case "Sellers", "SellerQueue":
            SellerQueueView(keys: [])
        case "Store", "StoreProfile":
            StoreProfileView(keys: [])
        case "Find stores", "StoreLocator":
            StoreLocatorView(keys: [])
        case "Seller documents", "SellerDocumentReview":
            SellerDocumentReviewView(keys: [])
        case "Bank accounts", "BankAccounts":
            BankAccountsView(keys: [])
        case "My orders", "MyOrders":
            MyOrdersView(keys: [])
        case "All orders", "AllOrders":
            AllOrdersView(keys: [])
        case "Seller orders", "SellerOrders":
            SellerOrdersView(keys: [])
        case "Order", "OrderDetail":
            OrderDetailView(keys: [])
        case "Checkout", "CheckoutShipping":
            CheckoutShippingView(keys: [])
        case "Shipment", "ShipmentDetail":
            ShipmentDetailView(keys: [])
        case "Returns", "ReturnQueue":
            ReturnQueueView(keys: [])
        case "Return request form", "ReturnForm":
            ReturnFormView(keys: [])
        case "My requests", "MyReturns":
            MyReturnsView(keys: [])
        case "Return request detail", "ReturnReview":
            ReturnReviewView(keys: [])
        case "Commission models", "CommissionModels":
            CommissionModelsView(keys: [])
        case "Commission rules", "CommissionRulesDetail":
            CommissionRulesDetailView(keys: [])
        case "Seller commission", "SellerCommissionDetail":
            SellerCommissionDetailView(keys: [])
        case "Campaigns", "CampaignList":
            CampaignListView(keys: [])
        case "Payouts", "SellerPayouts":
            SellerPayoutsView(keys: [])
        case "Commission entries", "CommissionEntries":
            CommissionEntriesView(keys: [])
        case "Ledger", "LedgerList":
            LedgerListView(keys: [])
        case "Payout periods", "PayoutPeriods":
            PayoutPeriodsView(keys: [])
        default:
            if let screen = ShellCatalog.screen(module: module, model: model, title: title) {
                AnalysisScreenView(screen: screen)
            } else {
                ContentUnavailableView("Screen unavailable", systemImage: "rectangle.dashed", description: Text(title))
            }
        }
    }

    @ViewBuilder
    static func routedPage(_ route: QcScreenRoute) -> some View {
        switch route.name {
        case "ShopHome", "Shop":
            ShopHomeView(keys: route.keys)
        case "ProductBrowse", "Products":
            ProductBrowseView(keys: route.keys)
        case "ProductDetail", "Product":
            ProductDetailView(keys: route.keys)
        case "SellerProducts", "Seller products":
            SellerProductsView(keys: route.keys)
        case "ProductApproval", "Product approval":
            ProductApprovalView(keys: route.keys)
        case "BrandBrowse", "Brands":
            BrandBrowseView(keys: route.keys)
        case "CategoryBrowse", "Categories":
            CategoryBrowseView(keys: route.keys)
        case "SellerQueue", "Sellers":
            SellerQueueView(keys: route.keys)
        case "StoreProfile", "Store":
            StoreProfileView(keys: route.keys)
        case "StoreLocator", "Find stores":
            StoreLocatorView(keys: route.keys)
        case "SellerDocumentReview", "Seller documents":
            SellerDocumentReviewView(keys: route.keys)
        case "BankAccounts", "Bank accounts":
            BankAccountsView(keys: route.keys)
        case "MyOrders", "My orders":
            MyOrdersView(keys: route.keys)
        case "AllOrders", "All orders":
            AllOrdersView(keys: route.keys)
        case "SellerOrders", "Seller orders":
            SellerOrdersView(keys: route.keys)
        case "OrderDetail", "Order":
            OrderDetailView(keys: route.keys)
        case "CheckoutShipping", "Checkout":
            CheckoutShippingView(keys: route.keys)
        case "ShipmentDetail", "Shipment":
            ShipmentDetailView(keys: route.keys)
        case "ReturnQueue", "Returns":
            ReturnQueueView(keys: route.keys)
        case "ReturnForm", "Return request form":
            ReturnFormView(keys: route.keys)
        case "MyReturns", "My requests":
            MyReturnsView(keys: route.keys)
        case "ReturnReview", "Return request detail":
            ReturnReviewView(keys: route.keys)
        case "CommissionModels", "Commission models":
            CommissionModelsView(keys: route.keys)
        case "CommissionRulesDetail", "Commission rules":
            CommissionRulesDetailView(keys: route.keys)
        case "SellerCommissionDetail", "Seller commission":
            SellerCommissionDetailView(keys: route.keys)
        case "CampaignList", "Campaigns":
            CampaignListView(keys: route.keys)
        case "SellerPayouts", "Payouts":
            SellerPayoutsView(keys: route.keys)
        case "CommissionEntries", "Commission entries":
            CommissionEntriesView(keys: route.keys)
        case "LedgerList", "Ledger":
            LedgerListView(keys: route.keys)
        case "PayoutPeriods", "Payout periods":
            PayoutPeriodsView(keys: route.keys)
        default:
            if let screen = ShellCatalog.screen(id: route.name) {
                AnalysisScreenView(screen: screen, keys: route.keys)
            } else {
                ContentUnavailableView("Screen unavailable", systemImage: "rectangle.dashed", description: Text(route.name))
            }
        }
    }

    /// Access Grant Managers are Portal-only; product target keeps the ShellRoute exhaustive.
    @ViewBuilder
    static func managerPage(_ kind: PortalManagerKind) -> some View {
        ContentUnavailableView(
            "Portal only",
            systemImage: "lock.shield",
            description: Text("Access Grant Managers are available in the Portal app.")
        )
        .navigationTitle(kind.rawValue)
        .portalShellChrome()
    }
}

/// End-user home — no admin metrics, no module filter.
struct ProductHomeView: View {
    @Environment(SessionStore.self) private var session
    @Environment(\.colorScheme) private var colorScheme
    let pages: [ShellPage]
    let open: (ShellPage) -> Void

    private var destinations: [ShellPage] {
        pages.filter { $0.route != .home }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let hello = hour < 12 ? "Good morning" : (hour < 18 ? "Good afternoon" : "Good evening")
        let name = session.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? hello : "\(hello), \(name)"
    }

    var body: some View {
        ScreenCanvas {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(greeting)
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(Brand.text(colorScheme))
                        if session.isGuest {
                            Button {
                                session.promptSignIn()
                            } label: {
                                Label("Sign in", systemImage: "person.crop.circle")
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                        }
                    }

                    if destinations.isEmpty {
                        Text(session.isGuest ? "Sign in to open your workspace." : "No screens are assigned to this role.")
                            .font(.subheadline)
                            .foregroundStyle(Brand.muted(colorScheme))
                            .padding(.vertical, 24)
                    } else {
                        VStack(spacing: 10) {
                            ForEach(destinations) { page in
                                Button {
                                    open(page)
                                } label: {
                                    HStack(spacing: 14) {
                                        Image(systemName: page.symbol)
                                            .font(.title3.weight(.semibold))
                                            .foregroundStyle(Brand.action)
                                            .frame(width: 36, height: 36)
                                            .background(Brand.action.opacity(colorScheme == .dark ? 0.22 : 0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(page.title)
                                                .font(.body.weight(.semibold))
                                                .foregroundStyle(Brand.text(colorScheme))
                                            Text(page.group)
                                                .font(.caption)
                                                .foregroundStyle(Brand.muted(colorScheme))
                                        }
                                        Spacer(minLength: 0)
                                        Image(systemName: "chevron.right")
                                            .font(.footnote.weight(.semibold))
                                            .foregroundStyle(Brand.muted(colorScheme))
                                    }
                                    .padding(14)
                                    .background(Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(.vertical, ShellMetrics.screenPadding)
                .padding(.horizontal, ShellMetrics.screenPadding)
            }
            .contentMargins(.horizontal, 0, for: .scrollContent)
            .contentMargins(.top, 0, for: .scrollContent)
            .contentMargins(.bottom, 0, for: .scrollContent)
            .ignoresSafeArea(.container, edges: .bottom)
        }
        .navigationTitle(AppShellContent.homePage.title)
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
    }
}
