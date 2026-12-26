import SwiftUI

/// Generated from Screen JSON (ProductBrowse). Do not hand-edit.
struct ProductBrowseView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_featured_record: [String: Any] = [:]
    @State private var ds_featured_rows: [GatewayRow] = []
    @State private var ds_featured_loading: Bool = false
    @State private var ds_featured_error: String? = nil
    @State private var ds_featured_token: UUID = UUID()
    @State private var ds_results_record: [String: Any] = [:]
    @State private var ds_results_rows: [GatewayRow] = []
    @State private var ds_results_loading: Bool = false
    @State private var ds_results_error: String? = nil
    @State private var ds_results_token: UUID = UUID()
    @State private var refresh_results: Task<Void, Never>?
    @State private var state_query: String = ""
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "ProductBrowse" }

    var body: some View {
        if session.canOpenScreen(roles: ["Buyer", "Public"]) {
            screenContent
        } else if session.isGuest {
            Button("Sign in") { session.promptSignIn() }.buttonStyle(.borderedProminent)
        } else {
            ContentUnavailableView("Access unavailable", systemImage: "lock")
        }
    }
    private var screenContent: some View {
        ScreenCanvas {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    QcSearchBar(text: $state_query, placeholder: "Search products")
                    if ds_featured_loading && ds_featured_rows.isEmpty {
                        QcSectionStateCard(title: "Featured", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_featured() } })
                    } else if let err = ds_featured_error, ds_featured_rows.isEmpty {
                        QcSectionStateCard(title: "Featured", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_featured() } })
                    } else if ds_featured_rows.isEmpty {
                        QcSectionStateCard(title: "Featured", isLoading: false, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_featured() } })
                    } else {
                        QcItemTemplateCardList(
                            title: "Featured",
                            rows: ds_featured_rows.map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "NAME"),
                                    subtitle: "Sku: \(QcRowProjector.string(row, key: "SKU"))",
                                    description: "",
                                    badge: "",
                                    trailing: "",
                                    image: QcRowProjector.string(row, key: "PHOTO"),
                                    accent: "primary"
                                )
                            },
                            accent: "primary",
                            onSelect: { selected in
                                let item = ds_featured_rows.first(where: { $0.id == selected.id })
                                Task { await executeActionById("openProduct", item: item) }
                            }
                        )
                    }
                    if ds_results_loading && ds_results_rows.isEmpty {
                        QcSectionStateCard(title: "Results", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_results() } })
                    } else if let err = ds_results_error, ds_results_rows.isEmpty {
                        QcSectionStateCard(title: "Results", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_results() } })
                    } else if ds_results_rows.isEmpty {
                        if !QcRecordReader.equals(state_query, "") {
                            QcEmptyState(title: "No products match", subtitle: "Clear search to see featured items.", icon: "tray", actionTitle: "Clear search", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else {
                        QcItemTemplateCardList(
                            title: "Results",
                            rows: ds_results_rows.map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "NAME"),
                                    subtitle: "Sku: \(QcRowProjector.string(row, key: "SKU"))",
                                    description: "",
                                    badge: "",
                                    trailing: "",
                                    image: QcRowProjector.string(row, key: "PHOTO"),
                                    accent: "neutral"
                                )
                            },
                            accent: "neutral",
                            onSelect: { selected in
                                let item = ds_results_rows.first(where: { $0.id == selected.id })
                                Task { await executeActionById("openProduct", item: item) }
                            }
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Products")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onChange(of: [String(describing: state_query)]) { _, _ in
            refresh_results?.cancel()
            ds_results_token = UUID()
            ds_results_loading = true
            ds_results_rows = []
            ds_results_record = [:]
            refresh_results = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_results()
            }
        }
        .onDisappear { refresh_results?.cancel() }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "ProductBrowse" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await loadDataSource_featured() }
            group.addTask { await loadDataSource_results() }
        }
    }

    @MainActor
    private func loadDataSource_featured() async {
        let token = UUID()
        ds_featured_token = token
        ds_featured_loading = true
        ds_featured_error = nil
        let path = "/api/product-catalog-module/products/get-featured"
        let cacheKey = QcScreenDraft.storageKey([session.screenClaim("sub"), session.email, session.permissionGroup, "ProductCatalogModule", "ProductBrowse", "featured", routeSignature, path])
        if let cached = QcOfflineOutboxStore.shared.loadCachedData(key: cacheKey) {
            ds_featured_record = QcRecordReader.decodeObject(cached)
            ds_featured_rows = GatewayRows.decode(cached).rows
        }
        do {
            let data = try await session.pathData(path)
            guard ds_featured_token == token else { return }
            QcOfflineOutboxStore.shared.saveCachedData(data, key: cacheKey)
            ds_featured_record = QcRecordReader.decodeObject(data)
            ds_featured_rows = GatewayRows.decode(data).rows
            ds_featured_loading = false
        } catch {
            guard ds_featured_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_featured_record = [:]
                ds_featured_rows = []
                ds_featured_loading = false
                return
            }
            if ds_featured_record.isEmpty && ds_featured_rows.isEmpty {
                ds_featured_error = PortalErrors.record(error)
            }
            ds_featured_loading = false
        }
    }

    @MainActor
    private func loadDataSource_results() async {
        let token = UUID()
        ds_results_token = token
        ds_results_loading = true
        ds_results_error = nil
        if state_query.isEmpty {
            ds_results_record = [:]
            ds_results_rows = []
            ds_results_loading = false
            return
        }
        let path = "/api/product-catalog-module/products/search-products?productName=\((state_query).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_results_token == token else { return }
            ds_results_record = QcRecordReader.decodeObject(data)
            ds_results_rows = GatewayRows.decode(data).rows
            ds_results_loading = false
        } catch {
            guard ds_results_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_results_record = [:]
                ds_results_rows = []
                ds_results_loading = false
                return
            }
            ds_results_error = PortalErrors.record(error)
            ds_results_loading = false
        }
    }

    private func triggerAction(_ actionId: String) {
        guard !busyActionIds.contains(actionId) else { return }
        Task { await executeActionById(actionId) }
    }

    @MainActor
    private func executeActionById(_ actionId: String, item: GatewayRow? = nil) async {
        guard !busyActionIds.contains(actionId) else { return }
        busyActionIds.insert(actionId)
        defer { busyActionIds.remove(actionId) }
        switch actionId {
        case "clearFilters":
            state_query = ""
        case "openProduct":
            navDestination = QcScreenRoute(name: "ProductDetail", keys: [(item.map { QcRowProjector.string($0, key: "sku") } ?? QcRecordReader.stringValue(ds_results_record, key: "sku"))])
        default:
            break
        }
    }
}
