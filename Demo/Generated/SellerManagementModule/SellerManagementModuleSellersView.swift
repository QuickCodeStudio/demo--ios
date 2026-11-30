import SwiftUI
import QuickCodeHTTP
import SellerManagementModuleClient

struct SellerManagementModuleSellersView: View {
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
    @State private var ctaKeys2: [String] = []
    @State private var confirmCta2 = false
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

    private var shown: [GatewayRow] {        visible.sorted { columnText($0, "joinedDate").localizedStandardCompare(columnText($1, "joinedDate")) == .orderedAscending }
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
NavigationLink(value: row.keys) { rowCard(row) }.buttonStyle(.plain)
HStack(spacing: 8) {
 Button("Approve") { ctaKeys0 = row.keys; confirmCta0 = true }.font(.caption.weight(.semibold)).buttonStyle(.bordered)
 Button("Suspend") { ctaKeys1 = row.keys; confirmCta1 = true }.tint(.red).font(.caption.weight(.semibold)).buttonStyle(.bordered)
 Button("Reject") { ctaKeys2 = row.keys; confirmCta2 = true }.tint(.red).font(.caption.weight(.semibold)).buttonStyle(.bordered) }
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
        .navigationTitle("Sellers")
        .navigationBarTitleDisplayMode(.large)
                .navigationDestination(for: [String].self) { keys in
                    PricingEngineModuleSellerCommissionView(keys: keys).environment(\.shellIsNavigationRoot, false)
                }
        .alert("Approve?", isPresented: $confirmCta0) {
            Button("Approve") { Task { await runCta0(ctaKeys0) } }
            Button("Keep", role: .cancel) {}
        } message: {
            Text("Please confirm before continuing.")
        }
        .alert("Suspend?", isPresented: $confirmCta1) {
            Button("Suspend", role: .destructive) { Task { await runCta1(ctaKeys1) } }
            Button("Keep", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
        .alert("Reject?", isPresented: $confirmCta2) {
            Button("Reject", role: .destructive) { Task { await runCta2(ctaKeys2) } }
            Button("Keep", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
        .portalShellChrome()
        .task { await load() }
    }

    private func rowCard(_ row: GatewayRow) -> some View {
        RecordListRow(row: row)
    }

    private func load() async {
        loading = true
        failure = nil
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.SellersGetByStatus(path: .init(sellerStatus: .init(value1: .PendingVerification)), query: .init(pageNumber: Int32(pageNumber), pageSize: Int32(ShellMetrics.listPageSize)))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
                        let items = try ok.body.json
            rows = items.map { item in
                GatewayRow(
                    id: String(describing: item.id),
                    recordId: item.id.map { Int($0) },
                    keys: [],
                    title: item.companyName ?? "",
                    subtitle: item.joinedDate.map { $0.formatted(date: .abbreviated, time: .shortened) } ?? "",
                    image: nil,
                    fields: [
                    PortalValue(id: "id", label: "Id", text: item.id.map { PortalNumber.integer($0) } ?? "", kind: .integer, quiet: true),
                    PortalValue(id: "companyName", label: "Company Name", text: item.companyName ?? "", kind: .text),
                    PortalValue(id: "contactEmail", label: "Contact Email", text: item.contactEmail ?? "", kind: .email),
                    PortalValue(id: "joinedDate", label: "Joined Date", text: item.joinedDate.map { $0.formatted(date: .abbreviated, time: .shortened) } ?? "", kind: .date)
                    ]
                )
            }
            rows = await PortalRefEnricher.enrich(rows, module: "seller-management-module", session: session)
            loading = false
        } catch {
            failure = PortalErrors.record(error)
            loading = false
        }
    }

    private func runCta0(_ keys: [String]) async {
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.SellersApprove(path: .init(sellerId: Int32(keys[0]) ?? 0), body: .json(.init(value1: .init())))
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
            let output = try await client.SellersSuspend(path: .init(sellerId: Int32(keys[0]) ?? 0), body: .json(.init(value1: .init())))
            guard case .ok = output else { throw APIFailure.from(status: 0) }
            toast.show("Suspend done")
            await load()
        } catch {
            failure = PortalErrors.record(error)
        }
    }

    private func runCta2(_ keys: [String]) async {
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.SellersReject(path: .init(sellerId: Int32(keys[0]) ?? 0), body: .json(.init(value1: .init())))
            guard case .ok = output else { throw APIFailure.from(status: 0) }
            toast.show("Reject done")
            await load()
        } catch {
            failure = PortalErrors.record(error)
        }
    }
}