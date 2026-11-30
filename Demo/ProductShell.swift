import SwiftUI

/// Product / Demo target: analysis (or curated) screens in the shared portal shell.
enum AppShellContent {
    static let loadsRemoteMenus = false
    static let combinesApplications = true
    static let guestApplication = "Customer site"
    static let groupApplications: [String: String] = [
        "Platform Admin": "Marketplace Admin",
        "Seller": "Seller Portal",
        "Buyer": "Customer site",
    ]

    static var homePage: ShellPage {
        ShellPage(id: "home", title: "Home", symbol: "rectangle.3.group.fill", group: "Overview", route: .home)
    }

    static var menuPages: [ShellPage] {
        [
            ShellPage(id: "FinanceSettlementModule.FinanceSettlementModulePayouts", title: "Payouts", symbol: "square.stack", group: "Browse", route: .resource(module: "FinanceSettlementModule", model: "SellerPayouts", title: "Payouts"), application: "Marketplace Admin"),
            ShellPage(id: "FinanceSettlementModule.FinanceSettlementModuleCommissionEntries", title: "Commission entries", symbol: "square.stack", group: "Browse", route: .resource(module: "FinanceSettlementModule", model: "CommissionEntries", title: "Commission entries"), application: "Marketplace Admin"),
            ShellPage(id: "FinanceSettlementModule.FinanceSettlementModuleLedger", title: "Ledger", symbol: "square.stack", group: "Browse", route: .resource(module: "FinanceSettlementModule", model: "TransactionLedgers", title: "Ledger"), application: "Seller Portal"),
            ShellPage(id: "FinanceSettlementModule.FinanceSettlementModulePayoutPeriods", title: "Payout periods", symbol: "square.stack", group: "Browse", route: .resource(module: "FinanceSettlementModule", model: "PayoutPeriods", title: "Payout periods"), application: "Marketplace Admin"),
            ShellPage(id: "OrderManagementModule.OrderManagementModuleMyOrders", title: "My orders", symbol: "list.bullet.rectangle", group: "Browse", route: .resource(module: "OrderManagementModule", model: "Orders", title: "My orders"), application: "Customer site"),
            ShellPage(id: "OrderManagementModule.OrderManagementModuleAllOrders", title: "All orders", symbol: "list.bullet.rectangle.fill", group: "Browse", route: .resource(module: "OrderManagementModule", model: "Orders", title: "All orders"), application: "Marketplace Admin"),
            ShellPage(id: "OrderManagementModule.OrderManagementModuleSellerOrders", title: "Seller orders", symbol: "list.bullet.rectangle", group: "Browse", route: .resource(module: "OrderManagementModule", model: "Orders", title: "Seller orders"), application: "Seller Portal"),
            ShellPage(id: "OrderManagementModule.OrderManagementModuleCheckout", title: "Checkout", symbol: "cart", group: "Browse", route: .resource(module: "OrderManagementModule", model: "ShippingMethods", title: "Checkout"), application: "Customer site"),
            ShellPage(id: "OrderManagementModule.OrderManagementModuleReturns", title: "Returns", symbol: "square.stack", group: "Browse", route: .resource(module: "OrderManagementModule", model: "ReturnRequests", title: "Returns"), application: "Seller Portal"),
            ShellPage(id: "PricingEngineModule.PricingEngineModuleCommissionModels", title: "Commission models", symbol: "square.stack", group: "Browse", route: .resource(module: "PricingEngineModule", model: "CommissionModels", title: "Commission models"), application: "Marketplace Admin"),
            ShellPage(id: "PricingEngineModule.PricingEngineModuleCampaigns", title: "Campaigns", symbol: "square.stack", group: "Browse", route: .resource(module: "PricingEngineModule", model: "PromotionalCampaigns", title: "Campaigns"), application: "Marketplace Admin"),
            ShellPage(id: "ProductCatalogModule.ProductCatalogModuleShop", title: "Shop", symbol: "shippingbox", group: "Browse", route: .resource(module: "ProductCatalogModule", model: "Products", title: "Shop"), application: "Customer site"),
            ShellPage(id: "ProductCatalogModule.ProductCatalogModuleProducts", title: "Products", symbol: "shippingbox", group: "Browse", route: .resource(module: "ProductCatalogModule", model: "Products", title: "Products"), application: "Customer site"),
            ShellPage(id: "ProductCatalogModule.ProductCatalogModuleSellerProducts", title: "Seller products", symbol: "shippingbox", group: "Browse", route: .resource(module: "ProductCatalogModule", model: "Products", title: "Seller products"), application: "Seller Portal"),
            ShellPage(id: "ProductCatalogModule.ProductCatalogModuleProductApproval", title: "Product approval", symbol: "shippingbox", group: "Browse", route: .resource(module: "ProductCatalogModule", model: "Products", title: "Product approval"), application: "Marketplace Admin"),
            ShellPage(id: "ProductCatalogModule.ProductCatalogModuleBrands", title: "Brands", symbol: "seal", group: "Browse", route: .resource(module: "ProductCatalogModule", model: "Brands", title: "Brands"), application: "Customer site"),
            ShellPage(id: "ProductCatalogModule.ProductCatalogModuleCategories", title: "Categories", symbol: "square.grid.2x2", group: "Browse", route: .resource(module: "ProductCatalogModule", model: "Categories", title: "Categories"), application: "Customer site"),
            ShellPage(id: "SellerManagementModule.SellerManagementModuleSellers", title: "Sellers", symbol: "square.stack", group: "Browse", route: .resource(module: "SellerManagementModule", model: "Sellers", title: "Sellers"), application: "Marketplace Admin"),
            ShellPage(id: "SellerManagementModule.SellerManagementModuleStore", title: "Store", symbol: "square.stack", group: "Browse", route: .resource(module: "SellerManagementModule", model: "Stores", title: "Store"), application: "Seller Portal"),
            ShellPage(id: "SellerManagementModule.SellerManagementModuleSellerDocuments", title: "Seller documents", symbol: "square.stack", group: "Browse", route: .resource(module: "SellerManagementModule", model: "SellerDocuments", title: "Seller documents"), application: "Marketplace Admin"),
            ShellPage(id: "SellerManagementModule.SellerManagementModuleBankAccounts", title: "Bank accounts", symbol: "square.stack", group: "Browse", route: .resource(module: "SellerManagementModule", model: "SellerBankAccounts", title: "Bank accounts"), application: "Seller Portal"),
        ]
    }

    @ViewBuilder
    static func homeDashboard(pages: [ShellPage], open: @escaping (ShellPage) -> Void) -> some View {
        ProductHomeView(pages: pages, open: open)
    }

    @ViewBuilder
    static func resourcePage(module: String, model: String, title: String) -> some View {
        switch (module, model, title) {
        case ("FinanceSettlementModule", "SellerPayouts", "Payouts"):
            FinanceSettlementModulePayoutsView()
        case ("FinanceSettlementModule", "TransactionLedgers", "Ledger"):
            FinanceSettlementModuleLedgerView()
        case ("FinanceSettlementModule", "PayoutPeriods", "Payout periods"):
            FinanceSettlementModulePayoutPeriodsView()
        case ("OrderManagementModule", "Orders", "My orders"):
            OrderManagementModuleMyOrdersView()
        case ("OrderManagementModule", "Orders", "All orders"):
            OrderManagementModuleAllOrdersView()
        case ("OrderManagementModule", "Orders", "Seller orders"):
            OrderManagementModuleSellerOrdersView()
        case ("OrderManagementModule", "Orders", "Order"):
            OrderManagementModuleOrderView(keys: [])
        case ("OrderManagementModule", "ShippingMethods", "Checkout"):
            OrderManagementModuleCheckoutView()
        case ("OrderManagementModule", "Shipments", "Shipment"):
            OrderManagementModuleShipmentView(keys: [])
        case ("OrderManagementModule", "ReturnRequests", "Returns"):
            OrderManagementModuleReturnsView()
        case ("PricingEngineModule", "CommissionModels", "Commission models"):
            PricingEngineModuleCommissionModelsView()
        case ("PricingEngineModule", "CommissionRules", "Commission rules"):
            PricingEngineModuleCommissionRulesView(keys: [])
        case ("PricingEngineModule", "SellerCommissionAssignments", "Seller commission"):
            PricingEngineModuleSellerCommissionView(keys: [])
        case ("PricingEngineModule", "PromotionalCampaigns", "Campaigns"):
            PricingEngineModuleCampaignsView()
        case ("ProductCatalogModule", "Products", "Shop"):
            ProductCatalogModuleShopView()
        case ("ProductCatalogModule", "Products", "Products"):
            ProductCatalogModuleProductsView()
        case ("ProductCatalogModule", "Products", "Product"):
            ProductCatalogModuleProductView(keys: [])
        case ("ProductCatalogModule", "Products", "Seller products"):
            ProductCatalogModuleSellerProductsView()
        case ("ProductCatalogModule", "Products", "Product approval"):
            ProductCatalogModuleProductApprovalView()
        case ("ProductCatalogModule", "Brands", "Brands"):
            ProductCatalogModuleBrandsView()
        case ("ProductCatalogModule", "Categories", "Categories"):
            ProductCatalogModuleCategoriesView()
        case ("SellerManagementModule", "Sellers", "Sellers"):
            SellerManagementModuleSellersView()
        case ("SellerManagementModule", "Stores", "Store"):
            SellerManagementModuleStoreView()
        case ("SellerManagementModule", "SellerDocuments", "Seller documents"):
            SellerManagementModuleSellerDocumentsView()
        case ("SellerManagementModule", "SellerBankAccounts", "Bank accounts"):
            SellerManagementModuleBankAccountsView()
        default:
            ContentUnavailableView("Screen unavailable", systemImage: "rectangle.dashed", description: Text(title))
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
                        Text("Browse catalog items and open the screens you need.")
                            .font(.subheadline)
                            .foregroundStyle(Brand.muted(colorScheme))
                    }

                    if destinations.isEmpty {
                        Text("No screens are available yet.")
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
