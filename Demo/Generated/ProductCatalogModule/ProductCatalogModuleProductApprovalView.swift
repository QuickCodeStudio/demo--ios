import SwiftUI
import QuickCodeHTTP
import ProductCatalogModuleClient

struct ProductCatalogModuleProductApprovalView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @State private var rows: [GatewayRow] = []
    @State private var pageNumber = 1
    @State private var totalCount: Int?
    @State private var search = ""
    @State private var loading = true
    @State private var failure: String?
    @State private var ctaKeys0: [String] = []
    @State private var confirmCta0 = false
    @State private var ctaKeys1: [String] = []
    @State private var confirmCta1 = false
    @State private var picked: Set<String> = []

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

    private var listScroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                PortalSearchField(text: $search)
                PortalListSummary(page: pageNumber, rowCount: rows.count, totalCount: totalCount)
                if !picked.isEmpty {
                    Button("Apply to \(picked.count)") {
                        let chosen = rows.filter { picked.contains($0.id) }
                        Task {
                            for row in chosen {
                                await runCta0(row.keys)
                            }
                            picked = []
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
                if shown.isEmpty {
                    EmptyState(title: "No records", actionTitle: "Try again") { Task { await load() } }
                } else {
                    ForEach(shown) { row in
                                    HStack(alignment: .top, spacing: 8) { Button { if picked.contains(row.id) { picked.remove(row.id) } else { picked.insert(row.id) } } label: { Image(systemName: picked.contains(row.id) ? "checkmark.circle.fill" : "circle") }.buttonStyle(.plain); VStack(alignment: .leading, spacing: 6) { VStack(alignment: .leading, spacing: 6) {
NavigationLink(value: row) { rowCard(row) }.buttonStyle(.plain)
HStack(spacing: 8) {
 Button("Approve") { ctaKeys0 = row.keys; confirmCta0 = true }.font(.caption.weight(.semibold)).buttonStyle(.bordered)
 Button("Reject") { ctaKeys1 = row.keys; confirmCta1 = true }.tint(.red).font(.caption.weight(.semibold)).buttonStyle(.bordered) }
} } }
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
        .navigationTitle("Product approval")
        .navigationBarTitleDisplayMode(.large)
                .navigationDestination(for: GatewayRow.self) { row in
                    PortalRecordPage(row: row).environment(\.shellIsNavigationRoot, false)
                }
        .alert("Approve?", isPresented: $confirmCta0) {
            Button("Approve") { Task { await runCta0(ctaKeys0) } }
            Button("Keep", role: .cancel) {}
        } message: {
            Text("Please confirm before continuing.")
        }
        .alert("Reject?", isPresented: $confirmCta1) {
            Button("Reject", role: .destructive) { Task { await runCta1(ctaKeys1) } }
            Button("Keep", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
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
            let output = try await client.ProductsGetPendingApproval(query: .init(pageNumber: Double(pageNumber), pageSize: Double(ShellMetrics.listPageSize)))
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
                    PortalValue(id: "sellerId", label: "Seller Id", text: PortalNumber.integer(item.sellerId), kind: .integer, quiet: true),
                    PortalValue(id: "photo", label: "Photo", text: item.photo, kind: .image),
                    PortalValue(id: "video", label: "Video", text: item.video, kind: .video),
                    PortalValue(id: "datasheet", label: "Datasheet", text: item.datasheet, kind: .pdf)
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

    private func runCta0(_ keys: [String]) async {
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.ProductsApprove(path: .init(productId: keys[0]), body: .json(.init()))
            guard case .ok = output else { throw APIFailure.from(status: 0) }
            toast.show("Approve done")
            await load()
        } catch {
            failure = PortalErrors.record(error)
        }
    }

    private func runCta1(_ keys: [String]) async {
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.ProductsReject(path: .init(productId: keys[0]), body: .json(.init()))
            guard case .ok = output else { throw APIFailure.from(status: 0) }
            toast.show("Reject done")
            await load()
        } catch {
            failure = PortalErrors.record(error)
        }
    }
}