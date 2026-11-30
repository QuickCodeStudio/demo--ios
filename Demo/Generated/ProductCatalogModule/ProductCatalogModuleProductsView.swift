import SwiftUI
import QuickCodeHTTP
import ProductCatalogModuleClient

struct ProductCatalogModuleProductsView: View {
    @Environment(SessionStore.self) private var session
    @State private var rows: [GatewayRow] = []
    @State private var pageNumber = 1
    @State private var totalCount: Int?
    @State private var search = ""
    @State private var loading = true
    @State private var failure: String?
    @Environment(\.horizontalSizeClass) private var widthClass
    @State private var quantities: [String: Int] = [:]

    private var visible: [GatewayRow] {
        let needle = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return rows }
        return rows.filter { row in
            if row.title.localizedStandardContains(needle) || row.subtitle.localizedStandardContains(needle) {
                return true
            }
            return row.fields.contains { $0.text.localizedStandardContains(needle) || $0.label.localizedStandardContains(needle) }
        }
    }

    private func columnText(_ row: GatewayRow, _ id: String) -> String {
        row.fields.first { $0.id.compare(id, options: [.caseInsensitive]) == .orderedSame }?.text ?? ""
    }

    private var shown: [GatewayRow] {        visible.sorted { columnText($0, "name").localizedStandardCompare(columnText($1, "name")) == .orderedAscending }
    }

    private var columnCount: Int { widthClass == .regular ? 2 : 1 }

    private var listScroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                PortalSearchField(text: $search)
                PortalListSummary(page: pageNumber, rowCount: rows.count, totalCount: totalCount)

                if shown.isEmpty {
                    EmptyState(title: "No records", actionTitle: "Try again") { Task { await load() } }
                } else {
                    Group {
                                            if columnCount <= 1 {
                                                VStack(alignment: .leading, spacing: 12) {
                                                    ForEach(shown) { row in
                                                    VStack(alignment: .leading, spacing: 8) { NavigationLink(value: row.keys) { rowCard(row) }.buttonStyle(.plain); Stepper(value: Binding(get: { quantities[row.id, default: 1] }, set: { quantities[row.id] = $0 }), in: 1...99) { Text("\(quantities[row.id, default: 1])") }.font(.subheadline) }
                                                }
                                                }
                                            } else {
                                                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: columnCount), spacing: 16) {
                                                    ForEach(shown) { row in
                                                    VStack(alignment: .leading, spacing: 8) { NavigationLink(value: row.keys) { rowCard(row) }.buttonStyle(.plain); Stepper(value: Binding(get: { quantities[row.id, default: 1] }, set: { quantities[row.id] = $0 }), in: 1...99) { Text("\(quantities[row.id, default: 1])") }.font(.subheadline) }
                                                }
                                                }
                                            }
                                        }
                }
                PortalListPager(
                    page: pageNumber,
                    rowCount: rows.count,
                    totalCount: totalCount,
                    loading: loading,
                    onSelect: { next in
                        guard next != pageNumber else { return }
                        pageNumber = next
                        Task { await load() }
                    }
                )
            }
            .padding(.vertical, ShellMetrics.screenPadding)
            .padding(.horizontal, ShellMetrics.screenPadding)
        }
    }

    var body: some View {
        Group {
            if loading, rows.isEmpty, failure == nil {
                LoadingState()
            } else if let failure, rows.isEmpty {
                ErrorState(message: failure, retry: { Task { await load() } })
            } else {
                ScreenCanvas {
                    listScroll
                }
            }
        }
        .navigationTitle("Products")
        .navigationBarTitleDisplayMode(.large)
                .navigationDestination(for: [String].self) { keys in
                    ProductCatalogModuleProductView(keys: keys).environment(\.shellIsNavigationRoot, false)
                }
        .portalShellChrome()
        .task { await load() }
    }

    private func rowCard(_ row: GatewayRow) -> some View {
        ProductCardLabel(imageURL: row.image, title: row.title, price: row.subtitle)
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
                    id: String(item.id),
                    recordId: Int(item.id),
                    keys: [],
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