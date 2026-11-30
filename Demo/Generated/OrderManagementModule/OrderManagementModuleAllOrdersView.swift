import SwiftUI
import QuickCodeHTTP
import OrderManagementModuleClient

/// Analysis filterBinding: CUSTOMER_ID ← picker (+ lookup).
struct OrderManagementModuleAllOrdersView: View {
    @Environment(SessionStore.self) private var session
    @State private var rows: [GatewayRow] = []
    @State private var pageNumber = 1
    @State private var search = ""
    @State private var loading = true
    @State private var failure: String?
    @State private var filterOptions: [(id: Int32, label: String)] = []
    @State private var selectedFilterId: Int32?
    @State private var optionsLoading = true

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

    private var shown: [GatewayRow] {        visible.sorted { columnText($0, "orderDate").localizedStandardCompare(columnText($1, "orderDate")) == .orderedAscending }
    }

    private var listScroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {

                            if optionsLoading && filterOptions.isEmpty {
                                PortalLookupCombo(
                                    title: "C U S T O M E R_I D",
                                    options: [],
                                    selection: $selectedFilterId,
                                    isLoadingOptions: true,
                                    isRefreshing: false
                                )
                            } else if filterOptions.isEmpty {
                                Text("No C U S T O M E R_I D values found")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            } else {
                                PortalLookupCombo(
                                    title: "C U S T O M E R_I D",
                                    options: filterOptions,
                                    selection: $selectedFilterId,
                                    isLoadingOptions: optionsLoading,
                                    isRefreshing: loading
                                )
                                .onChange(of: selectedFilterId) { _, _ in
                                    Task { await load(reset: true) }
                                }
                            }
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
                                    NavigationLink(value: row.keys) {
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
            if loading, rows.isEmpty, failure == nil, selectedFilterId != nil {
                LoadingState()
            } else if let failure, rows.isEmpty {
                ErrorState(message: failure, retry: { Task { await load() } })
            } else {
                ScreenCanvas {
                    listScroll
                }
            }
        }
        .navigationTitle("All orders")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(for: [String].self) { keys in
            OrderManagementModuleOrderView(keys: keys).environment(\.shellIsNavigationRoot, false)
        }
        .portalShellChrome()
        .task {
            await loadOptions()
            await load()
        }
    }

    private func loadOptions() async {
        optionsLoading = true
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.OrdersList(query: .init(page: Int32(pageNumber), size: Int32(ShellMetrics.listPageSize), includeCount: true))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let items = (try ok.body.json).items ?? []
            var seen = Set<Int32>()
            var options: [(id: Int32, label: String)] = []
            for item in items {
                guard let raw = item.customerId else { continue }
                let id = Int32(raw)
                if seen.insert(id).inserted {
                    let label: String
                    label = String(id)
                    options.append((id: id, label: label))
                }
            }
            filterOptions = options.sorted { $0.label.localizedStandardCompare($1.label) == .orderedAscending }
            if selectedFilterId == nil {
                selectedFilterId = filterOptions.first?.id ?? session.customerId
            }
            optionsLoading = false
        } catch {
            filterOptions = []
            if selectedFilterId == nil { selectedFilterId = session.customerId }
            optionsLoading = false
        }
    }
    private func load(reset: Bool = false) async {
        if reset { pageNumber = 1 }
        guard selectedFilterId != nil else { rows = []; loading = false; return }
        loading = true
        failure = nil
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.OrdersGetByCustomerId(path: .init(orderCustomerId: Int32(selectedFilterId ?? session.customerId)), query: .init(pageNumber: Int32(pageNumber), pageSize: Int32(ShellMetrics.listPageSize)))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
                        let items = try ok.body.json
            rows = items.map { item in
                GatewayRow(
                    id: [item.orderNumber ?? ""].joined(separator: "|"),
                    recordId: item.id.map { Int($0) },
                    keys: [item.orderNumber ?? ""],
                    title: item.orderNumber ?? "",
                    subtitle: item.status.map { String($0.value1.rawValue) } ?? "",
                    image: nil,
                    fields: [
                    PortalValue(id: "id", label: "Id", text: item.id.map { PortalNumber.integer($0) } ?? "", kind: .integer, quiet: true),
                    PortalValue(id: "orderNumber", label: "Order Number", text: item.orderNumber ?? "", kind: .text),
                    PortalValue(id: "status", label: "Status", text: item.status.map { String($0.value1.rawValue) } ?? "", kind: .text),
                    PortalValue(id: "totalAmount", label: "Total Amount", text: item.totalAmount.map { PortalNumber.decimal($0) } ?? "", kind: .decimal),
                    PortalValue(id: "orderDate", label: "Order Date", text: item.orderDate.map { $0.formatted(date: .abbreviated, time: .shortened) } ?? "", kind: .date)
                    ]
                )
            }
            rows = await PortalRefEnricher.enrich(rows, module: "order-management-module", session: session)
            loading = false
        } catch {
            failure = PortalErrors.record(error)
            loading = false
        }
    }
}