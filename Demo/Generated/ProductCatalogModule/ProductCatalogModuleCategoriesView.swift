import SwiftUI
import QuickCodeHTTP
import ProductCatalogModuleClient

struct ProductCatalogModuleCategoriesView: View {
    @Environment(SessionStore.self) private var session
    @State private var rows: [GatewayRow] = []
    @State private var pageNumber = 1
    @State private var totalCount: Int?
    @State private var search = ""
    @State private var loading = true
    @State private var failure: String?
    @State private var openGroups: Set<String> = []
    @Environment(\.horizontalSizeClass) private var widthClass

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

    private var shown: [GatewayRow] {        visible
    }
    private var sections: [(name: String, rows: [GatewayRow])] {
        let groups = Dictionary(grouping: shown) { columnText($0, "parentCategoryId") }
        return groups.keys.sorted().map { (name: $0, rows: groups[$0] ?? []) }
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
                    ForEach(sections, id: \.name) { section in
                                    PortalFold(groupKey: section.name, catalog: rows, count: section.rows.count, isExpanded: openGroups.contains(section.name), toggle: { if openGroups.contains(section.name) { openGroups.remove(section.name) } else { openGroups.insert(section.name) } }) {
                                        Group {
                                            if columnCount <= 1 {
                                                VStack(alignment: .leading, spacing: 12) {
                                                    ForEach(section.rows) { row in
                                                    NavigationLink(value: row) { rowCard(row) }.buttonStyle(.plain)
                                                }
                                                }
                                            } else {
                                                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: columnCount), spacing: 16) {
                                                    ForEach(section.rows) { row in
                                                    NavigationLink(value: row) { rowCard(row) }.buttonStyle(.plain)
                                                }
                                                }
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
        .navigationTitle("Categories")
        .navigationBarTitleDisplayMode(.large)
                .navigationDestination(for: GatewayRow.self) { row in
                    PortalRecordPage(row: row).environment(\.shellIsNavigationRoot, false)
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
            let output = try await client.CategoriesGetActive(query: .init(pageNumber: Double(pageNumber), pageSize: Double(ShellMetrics.listPageSize)))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
                        let items = try ok.body.json
            rows = items.map { item in
                GatewayRow(
                    id: String(item.id),
                    recordId: Int(item.id),
                    keys: [],
                    title: item.name,
                    subtitle: item.slug,
                    image: remoteMediaURL(item.icon),
                    fields: [
                    PortalValue(id: "id", label: "Id", text: PortalNumber.integer(item.id), kind: .integer, quiet: true),
                    PortalValue(id: "name", label: "Name", text: item.name, kind: .text),
                    PortalValue(id: "slug", label: "Slug", text: item.slug, kind: .text),
                    PortalValue(id: "icon", label: "Icon", text: item.icon, kind: .image),
                    PortalValue(id: "banner", label: "Banner", text: item.banner, kind: .image),
                    PortalValue(id: "introVideo", label: "Intro Video", text: item.introVideo, kind: .video),
                    PortalValue(id: "parentCategoryId", label: "Parent Category Id", text: PortalNumber.integer(item.parentCategoryId), kind: .integer, quiet: true)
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