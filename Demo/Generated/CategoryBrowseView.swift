import SwiftUI

/// Generated from Screen JSON (CategoryBrowse). Do not hand-edit.
struct CategoryBrowseView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_categories_record: [String: Any] = [:]
    @State private var ds_categories_rows: [GatewayRow] = []
    @State private var ds_categories_loading: Bool = false
    @State private var ds_categories_error: String? = nil
    @State private var ds_categories_token: UUID = UUID()
    @State private var ds_children_record: [String: Any] = [:]
    @State private var ds_children_rows: [GatewayRow] = []
    @State private var ds_children_loading: Bool = false
    @State private var ds_children_error: String? = nil
    @State private var ds_children_token: UUID = UUID()
    @State private var refresh_children: Task<Void, Never>?
    @State private var state_parentId: String = ""
    @State private var state_query: String = ""
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "CategoryBrowse" }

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
                    QcSearchBar(text: $state_query, placeholder: "Search categories")
                    if ds_categories_loading && ds_categories_rows.isEmpty {
                        QcSectionStateCard(title: "Categories", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_categories() } })
                    } else if let err = ds_categories_error, ds_categories_rows.isEmpty {
                        QcSectionStateCard(title: "Categories", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_categories() } })
                    } else if ds_categories_rows.isEmpty {
                        QcSectionStateCard(title: "Categories", isLoading: false, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_categories() } })
                    } else if QcRowProjector.matching(ds_categories_rows, query: state_query).isEmpty {
                        QcEmptyState(title: "No results", subtitle: "Try a different search.", icon: "magnifyingglass")
                    } else {
                        QcItemTemplateCardList(
                            title: "Categories",
                            rows: QcRowProjector.matching(ds_categories_rows, query: state_query).map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "NAME"),
                                    subtitle: row.subtitle,
                                    description: "",
                                    badge: "",
                                    trailing: "",
                                    image: QcRowProjector.string(row, key: "ICON"),
                                    accent: "neutral"
                                )
                            },
                            accent: "neutral",
                            onSelect: { selected in
                                let item = ds_categories_rows.first(where: { $0.id == selected.id })
                                Task { await executeActionById("openProducts", item: item) }
                            }
                        )
                    }
                    if ds_children_loading && ds_children_rows.isEmpty {
                        QcSectionStateCard(title: "Subcategories", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_children() } })
                    } else if let err = ds_children_error, ds_children_rows.isEmpty {
                        QcSectionStateCard(title: "Subcategories", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_children() } })
                    } else if ds_children_rows.isEmpty {
                        if QcRecordReader.equals(state_query, "__never__") {
                            QcEmptyState(title: "No categories", subtitle: "Active categories appear here.", icon: "tray", actionTitle: "Reset", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else if QcRowProjector.matching(ds_children_rows, query: state_query).isEmpty {
                        QcEmptyState(title: "No results", subtitle: "Try a different search.", icon: "magnifyingglass")
                    } else {
                        QcItemTemplateCardList(
                            title: "Subcategories",
                            rows: QcRowProjector.matching(ds_children_rows, query: state_query).map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "NAME"),
                                    subtitle: row.subtitle,
                                    description: "",
                                    badge: "",
                                    trailing: "",
                                    image: QcRowProjector.string(row, key: "ICON"),
                                    accent: "neutral"
                                )
                            },
                            accent: "neutral",
                            onSelect: { selected in
                                let item = ds_children_rows.first(where: { $0.id == selected.id })
                                Task { await executeActionById("openProducts", item: item) }
                            }
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Categories")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onChange(of: [String(describing: state_parentId)]) { _, _ in
            refresh_children?.cancel()
            ds_children_token = UUID()
            ds_children_loading = true
            ds_children_rows = []
            ds_children_record = [:]
            refresh_children = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_children()
            }
        }
        .onDisappear { refresh_children?.cancel() }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "CategoryBrowse" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await loadDataSource_categories() }
            group.addTask { await loadDataSource_children() }
        }
    }

    @MainActor
    private func loadDataSource_categories() async {
        let token = UUID()
        ds_categories_token = token
        ds_categories_loading = true
        ds_categories_error = nil
        let path = "/api/product-catalog-module/categories/get-active"
        do {
            let data = try await session.pathData(path)
            guard ds_categories_token == token else { return }
            ds_categories_record = QcRecordReader.decodeObject(data)
            ds_categories_rows = GatewayRows.decode(data).rows
            ds_categories_loading = false
        } catch {
            guard ds_categories_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_categories_record = [:]
                ds_categories_rows = []
                ds_categories_loading = false
                return
            }
            ds_categories_error = PortalErrors.record(error)
            ds_categories_loading = false
        }
    }

    @MainActor
    private func loadDataSource_children() async {
        let token = UUID()
        ds_children_token = token
        ds_children_loading = true
        ds_children_error = nil
        if state_parentId.isEmpty {
            ds_children_record = [:]
            ds_children_rows = []
            ds_children_loading = false
            return
        }
        let path = "/api/product-catalog-module/categories/get-sub-categories?categoryParentCategoryId=\((state_parentId).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_children_token == token else { return }
            ds_children_record = QcRecordReader.decodeObject(data)
            ds_children_rows = GatewayRows.decode(data).rows
            ds_children_loading = false
        } catch {
            guard ds_children_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_children_record = [:]
                ds_children_rows = []
                ds_children_loading = false
                return
            }
            ds_children_error = PortalErrors.record(error)
            ds_children_loading = false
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
            state_parentId = ""
        case "openProducts":
            navDestination = QcScreenRoute(name: "ProductBrowse", keys: [])
        default:
            break
        }
    }
}
