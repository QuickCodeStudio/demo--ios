import SwiftUI
import QuickCodeHTTP
import SellerManagementModuleClient

/// Analysis filterBinding: SELLER_ID ← session.
struct SellerManagementModuleStoreView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @State private var rows: [GatewayRow] = []
    @State private var pageNumber = 1
    @State private var search = ""
    @State private var loading = true
    @State private var failure: String?
    @State private var storeName = ""
    @State private var storeDescription = ""
    @State private var storeLogoUrl = ""
    @State private var ctaKeys0: [String] = []
    @State private var ctaInput0 = false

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

    private var shown: [GatewayRow] {        visible.sorted { columnText($0, "name").localizedStandardCompare(columnText($1, "name")) == .orderedAscending }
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
                                    VStack(alignment: .leading, spacing: 6) {
                                        NavigationLink(value: row) {
                                        RecordListRow(row: row)
                                    }
                                    .buttonStyle(.plain)
                                        HStack(spacing: 8) {
 Button("Update profile") { ctaKeys0 = row.keys; ctaInput0 = true }.font(.caption.weight(.semibold)).buttonStyle(.bordered) }
                                    }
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
        .navigationTitle("Store")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(for: GatewayRow.self) { row in
            PortalRecordPage(row: row).environment(\.shellIsNavigationRoot, false)
        }
        .portalShellChrome()
        .sheet(isPresented: $ctaInput0) {
            NavigationStack {
                Form {
                TextField("store Name", text: $storeName)
                TextField("store Description", text: $storeDescription)
                TextField("store Logo Url", text: $storeLogoUrl)
                }
                .navigationTitle("Update profile")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { ctaInput0 = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Update profile") {
                            ctaInput0 = false
                            Task { await runCta0(ctaKeys0) }
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
        .task { await load() }
    }

    private func load(reset: Bool = false) async {
        if reset { pageNumber = 1 }
        loading = true
        failure = nil
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.StoresGetBySellerId(query: .init(storeSellerId: nil))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            rows = [GatewayRow(
                    id: String(describing: item.id),
                    recordId: item.id.map { Int($0) },
                    keys: [],
                    title: item.name ?? "",
                    subtitle: item.isActive.map { $0 ? "Yes" : "No" } ?? "",
                    image: nil,
                    fields: [
                    PortalValue(id: "id", label: "Id", text: item.id.map { PortalNumber.integer($0) } ?? "", kind: .integer, quiet: true),
                    PortalValue(id: "name", label: "Name", text: item.name ?? "", kind: .text),
                    PortalValue(id: "slug", label: "Slug", text: item.slug ?? "", kind: .text),
                    PortalValue(id: "isActive", label: "Is Active", text: item.isActive.map { $0 ? "Yes" : "No" } ?? "", kind: .bool)
                    ]
                )]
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
            let output = try await client.StoresUpdateProfile(path: .init(storeId: Int32(keys[0]) ?? 0), body: .json(.init(value1: .init(
                storeName: storeName,
                storeDescription: storeDescription,
                storeLogoUrl: storeLogoUrl
            ))))
            guard case .ok = output else { throw APIFailure.from(status: 0) }
            toast.show("Update profile done")
            await load()
        } catch {
            failure = PortalErrors.record(error)
        }
    }
}