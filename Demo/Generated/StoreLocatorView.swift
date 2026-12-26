import SwiftUI

/// Generated from Screen JSON (StoreLocator). Do not hand-edit.
struct StoreLocatorView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_stores_record: [String: Any] = [:]
    @State private var ds_stores_rows: [GatewayRow] = []
    @State private var ds_stores_loading: Bool = false
    @State private var ds_stores_error: String? = nil
    @State private var ds_stores_token: UUID = UUID()
    @State private var state_mapCoord: String = ""
    @State private var state_myCoord: String = ""
    @State private var state_query: String = ""
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "StoreLocator" }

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
            ScrollViewReader { scroller in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    QcSearchBar(text: $state_query, placeholder: "Search stores")
                    QcMapViewPanel(title: "Stores near you", selectedCoordinate: $state_mapCoord, pins: QcMapViewPanel.pins(from: QcRowProjector.matching(ds_stores_rows, query: state_query)), userCoordinate: state_myCoord)
                        .id("map")
                    QcLocationPicker(value: $state_myCoord, title: "Your location")
                    if ds_stores_loading && ds_stores_rows.isEmpty {
                        QcSectionStateCard(title: "Stores", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_stores() } })
                    } else if let err = ds_stores_error, ds_stores_rows.isEmpty {
                        QcSectionStateCard(title: "Stores", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_stores() } })
                    } else if ds_stores_rows.isEmpty {
                        QcEmptyState(title: "No stores yet", subtitle: "Active stores appear here.", icon: "mappin")
                    } else if QcRowProjector.matching(ds_stores_rows, query: state_query).isEmpty {
                        QcEmptyState(title: "No results", subtitle: "Try a different search.", icon: "magnifyingglass")
                    } else {
                        QcItemTemplateCardList(
                            title: "Stores",
                            rows: QcRowProjector.matching(ds_stores_rows, query: state_query).map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "NAME"),
                                    subtitle: QcRowProjector.string(row, key: "DESCRIPTION"),
                                    description: "",
                                    badge: "",
                                    trailing: QcMapViewPanel.distance(from: state_myCoord, to: row),
                                    image: QcRowProjector.string(row, key: "LOGO_URL"),
                                    accent: "info"
                                )
                            },
                            accent: "info",
                            onSelect: { selected in
                                guard let item = ds_stores_rows.first(where: { $0.id == selected.id }) else { return }
                                let place = QcMapViewPanel.coordinateText(of: item)
                                guard !place.isEmpty else { return }
                                state_mapCoord = place
                                withAnimation { scroller.scrollTo("map", anchor: .center) }
                            }
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
            }
        }
        .navigationTitle("Find stores")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "StoreLocator" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_stores()
    }

    @MainActor
    private func loadDataSource_stores() async {
        let token = UUID()
        ds_stores_token = token
        ds_stores_loading = true
        ds_stores_error = nil
        let path = "/api/seller-management-module/stores/get-active-stores"
        let cacheKey = QcScreenDraft.storageKey([session.screenClaim("sub"), session.email, session.permissionGroup, "SellerManagementModule", "StoreLocator", "stores", routeSignature, path])
        if let cached = QcOfflineOutboxStore.shared.loadCachedData(key: cacheKey) {
            ds_stores_record = QcRecordReader.decodeObject(cached)
            ds_stores_rows = GatewayRows.decode(cached).rows
        }
        do {
            let data = try await session.pathData(path)
            guard ds_stores_token == token else { return }
            QcOfflineOutboxStore.shared.saveCachedData(data, key: cacheKey)
            ds_stores_record = QcRecordReader.decodeObject(data)
            ds_stores_rows = GatewayRows.decode(data).rows
            ds_stores_loading = false
        } catch {
            guard ds_stores_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_stores_record = [:]
                ds_stores_rows = []
                ds_stores_loading = false
                return
            }
            if ds_stores_record.isEmpty && ds_stores_rows.isEmpty {
                ds_stores_error = PortalErrors.record(error)
            }
            ds_stores_loading = false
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
        default:
            break
        }
    }
}
