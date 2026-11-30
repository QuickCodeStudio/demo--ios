import SwiftUI
import QuickCodeHTTP
import ProductCatalogModuleClient

/// Analysis dashboard. The primary query fills the page. A row opens openedFrom.
struct ProductCatalogModuleShopView: View {
    @Environment(SessionStore.self) private var session
    @State private var rows: [GatewayRow] = []
    @State private var pageNumber = 1
    @State private var loading = true
    @State private var failure: String?

    var body: some View {
        Group {
            if loading, rows.isEmpty, failure == nil {
                LoadingState()
            } else if let failure, rows.isEmpty {
                ErrorState(message: failure, retry: { Task { await load() } })
            } else if rows.isEmpty {
                EmptyState(title: "Nothing featured", actionTitle: "Try again") { Task { await load() } }
            } else {
                ScreenCanvas {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 16)], spacing: 16) {
                        ForEach(rows) { row in
                            NavigationLink(value: row.keys) { ProductCardLabel(imageURL: row.image, title: row.title, price: row.subtitle) }.buttonStyle(.plain)
                        }
                    }
                        .padding(ShellMetrics.screenPadding)
                    }
                }
            }
        }
        .navigationTitle("Shop")
        .navigationDestination(for: [String].self) { keys in
            ProductCatalogModuleProductView(keys: keys).environment(\.shellIsNavigationRoot, false)
        }
        .portalShellChrome()
        .task { await load() }
    }

    private func load() async {
        loading = true
        failure = nil
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.ProductsGetFeatured(query: .init(pageNumber: Double(pageNumber), pageSize: Double(ShellMetrics.listPageSize)))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
                        let items = try ok.body.json
            rows = items.map { item in
                GatewayRow(
                    id: [item.sku].joined(separator: "|"),
                    recordId: Int(item.id),
                    keys: [item.sku],
                    title: item.name,
                    subtitle: item.sku,
                    image: remoteMediaURL(item.photo),
                    fields: [
                    PortalValue(id: "id", label: "Id", text: PortalNumber.integer(item.id), kind: .integer, quiet: true),
                    PortalValue(id: "sku", label: "Sku", text: item.sku, kind: .text),
                    PortalValue(id: "name", label: "Name", text: item.name, kind: .text),
                    PortalValue(id: "photo", label: "Photo", text: item.photo, kind: .image),
                    PortalValue(id: "video", label: "Video", text: item.video, kind: .video)
                    ]
                )
            }
            rows = await PortalRefEnricher.enrich(rows, module: "product-catalog-module", session: session)
            loading = false
        } catch {
            failure = PortalErrors.record(error)
            loading = false
        }
    }
}