import SwiftUI
import QuickCodeHTTP
import ProductCatalogModuleClient

/// Analysis detail. Buttons come from screens[].ctas.
struct ProductCatalogModuleProductView: View {
    let keys: [String]
    @Environment(SessionStore.self) private var session
    @State private var row: GatewayRow?
    @State private var loading = true
    @State private var failure: String?
    @State private var related0: [GatewayRow] = []

    var body: some View {
        Group {
            if loading, row == nil, failure == nil {
                LoadingState()
            } else if let failure, row == nil {
                ErrorState(message: failure, retry: { Task { await load() } })
            } else if let row {
                ScreenCanvas {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 28) {
                            PortalRecordHeader(title: row.title, subtitle: row.subtitle, image: row.image)
                            PortalValueList(values: row.fields)
                            PortalRelatedSection(title: "Variants", rows: related0, linksRows: false) { _ in EmptyView() }
                        }
                        .padding(.vertical, ShellMetrics.screenPadding)
                        .padding(.horizontal, ShellMetrics.screenPadding)
                        .padding(.bottom, 28)
                    }
                }
            }
        }
        .navigationTitle("Product")
        .navigationBarTitleDisplayMode(.inline)
        .portalShellChrome()

        .task { await load() }
    }

    private func load() async {
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.ProductsGetBySku(query: .init(productSku: keys[0]))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            let loaded = GatewayRow(
                    id: String(item.id),
                    recordId: Int(item.id),
                    keys: [],
                    title: item.name,
                    subtitle: String(item.status.rawValue),
                    image: remoteMediaURL(item.photo),
                    fields: [
                    PortalValue(id: "id", label: "Id", text: PortalNumber.integer(item.id), kind: .integer, quiet: true),
                    PortalValue(id: "name", label: "Name", text: item.name, kind: .text),
                    PortalValue(id: "status", label: "Status", text: String(item.status.rawValue), kind: .text),
                    PortalValue(id: "sellerId", label: "Seller Id", text: PortalNumber.integer(item.sellerId), kind: .integer, quiet: true),
                    PortalValue(id: "photo", label: "Photo", text: item.photo, kind: .image),
                    PortalValue(id: "video", label: "Video", text: item.video, kind: .video),
                    PortalValue(id: "datasheet", label: "Datasheet", text: item.datasheet, kind: .pdf)
                    ]
                )
            row = await PortalRefEnricher.enrich(loaded, module: "product-catalog-module", session: session)
            do {
                let relatedOutput = try await client.ProductVariantsGetActiveByProductId(query: .init(productVariantProductId: Double(keys[0]) ?? 0, pageNumber: Double(1), pageSize: Double(ShellMetrics.listPageSize)))
                if case .ok(let relatedOk) = relatedOutput {
                    let relatedItems = try relatedOk.body.json
                    related0 = relatedItems.map { item in
                        GatewayRow(
                    id: String(item.id),
                    recordId: Int(item.id),
                    keys: [],
                    title: item.sku,
                    subtitle: PortalNumber.decimal(item.price),
                    image: nil,
                    fields: [
                    PortalValue(id: "id", label: "Id", text: PortalNumber.integer(item.id), kind: .integer, quiet: true),
                    PortalValue(id: "sku", label: "Sku", text: item.sku, kind: .text),
                    PortalValue(id: "price", label: "Price", text: PortalNumber.decimal(item.price), kind: .decimal),
                    PortalValue(id: "stockQuantity", label: "Stock Quantity", text: PortalNumber.integer(item.stockQuantity), kind: .integer)
                    ]
                )
                    }
                    related0 = await PortalRefEnricher.enrich(related0, module: "product-catalog-module", session: session)
                }
            } catch {
                related0 = []
            }
            loading = false
        } catch {
            failure = PortalErrors.record(error)
            loading = false
        }
    }
}