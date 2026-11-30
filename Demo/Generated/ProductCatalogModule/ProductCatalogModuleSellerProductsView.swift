import SwiftUI
import QuickCodeHTTP
import ProductCatalogModuleClient

/// Analysis filterBinding: SELLER_ID ← session.
struct ProductCatalogModuleSellerProductsView: View {
    @Environment(SessionStore.self) private var session
    @State private var rows: [GatewayRow] = []
    @State private var pageNumber = 1
    @State private var search = ""
    @State private var loading = true
    @State private var failure: String?

    private var visible: [GatewayRow] {
        let needle = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return rows }
        return rows.filter {
            $0.title.localizedStandardContains(needle)
                || $0.subtitle.localizedStandardContains(needle)
                || $0.fields.contains { $0.text.localizedStandardContains(needle) }
        }
    }

    private func columnText(_ row: GatewayRow, _ id: String) -> String {
        row.fields.first { $0.id.compare(id, options: [.caseInsensitive]) == .orderedSame }?.text ?? ""
    }

    private var shown: [GatewayRow] {        visible
    }

    private var listScroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {

                PortalSearchField(text: $search)
                Text(rows.isEmpty ? "No records" : "\(shown.count) records")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if shown.isEmpty {
                    EmptyState(title: "No records", actionTitle: "Try again") {
                        Task { await load() }
                    }
                } else {
                    ForEach(shown) { row in
                                    NavigationLink(value: row) {
                                        RecordListRow(row: row)
                                    }
                                    .buttonStyle(.plain)
                                }
                }
            }
            .padding(.vertical, ShellMetrics.screenPadding)
            .padding(.horizontal, ShellMetrics.screenPadding)
        }
        .portalStretchRefresh { await load(reset: true) }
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
        .navigationTitle("Seller products")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(for: GatewayRow.self) { row in
            PortalRecordPage(row: row).environment(\.shellIsNavigationRoot, false)
        }
        .portalShellChrome()
        .task { await load() }
    }

    private func load(reset: Bool = false) async {
        if reset { pageNumber = 1 }
        loading = true
        failure = nil
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.ProductsGetActiveBySeller(query: .init(productSellerId: nil, pageNumber: Double(pageNumber), pageSize: Double(ShellMetrics.listPageSize)))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
                        let items = try ok.body.json
            rows = items.map { item in
                GatewayRow(
                    id: String(item.id),
                    recordId: Int(item.id),
                    keys: [],
                    title: item.name,
                    subtitle: String(item.status.rawValue),
                    image: remoteMediaURL(item.photo),
                    fields: [
                    PortalValue(id: "id", label: "Id", text: PortalNumber.integer(item.id), kind: .integer, quiet: true),
                    PortalValue(id: "sku", label: "Sku", text: item.sku, kind: .text),
                    PortalValue(id: "name", label: "Name", text: item.name, kind: .text),
                    PortalValue(id: "status", label: "Status", text: String(item.status.rawValue), kind: .text),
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