import SwiftUI

/// Generated from Screen JSON (CampaignList). Do not hand-edit.
struct CampaignListView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_campaigns_record: [String: Any] = [:]
    @State private var ds_campaigns_rows: [GatewayRow] = []
    @State private var ds_campaigns_loading: Bool = false
    @State private var ds_campaigns_error: String? = nil
    @State private var ds_campaigns_token: UUID = UUID()
    @State private var ds_ranged_record: [String: Any] = [:]
    @State private var ds_ranged_rows: [GatewayRow] = []
    @State private var ds_ranged_loading: Bool = false
    @State private var ds_ranged_error: String? = nil
    @State private var ds_ranged_token: UUID = UUID()
    @State private var refresh_campaigns: Task<Void, Never>?
    @State private var refresh_ranged: Task<Void, Never>?
    @State private var state_query: String = ""
    @State private var state_selectedDate: String = ""
    @State private var state_startDateFrom: String = ""
    @State private var state_startDateTo: String = ""
    @State private var state_status: String = "true"
    @State private var state_view: String = "list"
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "CampaignList" }

    var body: some View {
        if session.canOpenScreen(roles: ["Platform Admin"]) {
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
                    QcSearchBar(text: $state_query, placeholder: "Search campaigns")
                    QcFilterChips(selection: $state_status, multi: false, options: [
                        QcChipOption(id: "true", title: "Active"),
                        QcChipOption(id: "false", title: "Inactive"),
                        QcChipOption(id: "all", title: "All")
                    ])
                    Picker("", selection: $state_view) {
                        Text("List").tag("list")
                        Text("Calendar").tag("calendar")
                    }
                    .pickerStyle(.segmented)
                    if QcRecordReader.equals(state_view, "calendar") {
                        QcCalendarMonth(title: "Campaign calendar", selectedDate: $state_selectedDate, markedDays: QcCalendarMonth.markedDayNumbers(from: ds_campaigns_rows))
                    }
                    if QcRecordReader.equals(state_view, "list") {
                        if ds_campaigns_loading && ds_campaigns_rows.isEmpty {
                            QcSectionStateCard(title: "Campaigns", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_campaigns() } })
                        } else if let err = ds_campaigns_error, ds_campaigns_rows.isEmpty {
                            QcSectionStateCard(title: "Campaigns", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_campaigns() } })
                        } else if ds_campaigns_rows.isEmpty {
                            QcSectionStateCard(title: "Campaigns", isLoading: false, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_campaigns() } })
                        } else if QcRowProjector.matching(ds_campaigns_rows, query: state_query).isEmpty {
                            QcEmptyState(title: "No results", subtitle: "Try a different search.", icon: "magnifyingglass")
                        } else {
                            QcItemTemplateCardList(
                                title: "Campaigns",
                                rows: QcRowProjector.matching(ds_campaigns_rows, query: state_query).map { row in
                                    QcTemplatedRow(
                                        id: row.id,
                                        title: QcRowProjector.string(row, key: "NAME"),
                                        subtitle: "Start date: \(QcRowProjector.string(row, key: "START_DATE")) · End date: \(QcRowProjector.string(row, key: "END_DATE"))",
                                        description: "",
                                        badge: "",
                                        trailing: "",
                                        image: "",
                                        accent: "success"
                                    )
                                },
                                accent: "success",
                                onSelect: nil
                            )
                        }
                    }
                    DatePicker("From", selection: Binding(get: { QcFieldBinding.date(from: state_startDateFrom) }, set: { state_startDateFrom = QcFieldBinding.isoDate($0) }), displayedComponents: .date)
                    DatePicker("Through", selection: Binding(get: { QcFieldBinding.date(from: state_startDateTo) }, set: { state_startDateTo = QcFieldBinding.isoDate($0) }), displayedComponents: .date)
                    QcActionGroup(items: [
                        QcActionItem(id: "filterDates", title: "Apply dates", style: "secondary", disabled: false, busy: busyActionIds.contains("filterDates")) { triggerAction("filterDates") }
                    ])
                    if ds_ranged_loading && ds_ranged_rows.isEmpty {
                        QcSectionStateCard(title: "Matching dates", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_ranged() } })
                    } else if let err = ds_ranged_error, ds_ranged_rows.isEmpty {
                        QcSectionStateCard(title: "Matching dates", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_ranged() } })
                    } else if ds_ranged_rows.isEmpty {
                        if !QcRecordReader.equals(state_status, "all") {
                            QcEmptyState(title: "No campaigns in this view", subtitle: "Try another filter.", icon: "tray", actionTitle: "Show active", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else if QcRowProjector.matching(ds_ranged_rows, query: state_query).isEmpty {
                        QcEmptyState(title: "No results", subtitle: "Try a different search.", icon: "magnifyingglass")
                    } else {
                        QcItemTemplateCardList(
                            title: "Matching dates",
                            rows: QcRowProjector.matching(ds_ranged_rows, query: state_query).map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "NAME"),
                                    subtitle: "Discount percentage: \(QcRowProjector.string(row, key: "DISCOUNT_PERCENTAGE"))",
                                    description: "",
                                    badge: "",
                                    trailing: "",
                                    image: "",
                                    accent: "neutral"
                                )
                            },
                            accent: "neutral",
                            onSelect: nil
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Campaigns")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onChange(of: [String(describing: state_status)]) { _, _ in
            refresh_campaigns?.cancel()
            ds_campaigns_token = UUID()
            ds_campaigns_loading = true
            ds_campaigns_rows = []
            ds_campaigns_record = [:]
            refresh_campaigns = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_campaigns()
            }
        }
        .onDisappear { refresh_campaigns?.cancel() }
        .onChange(of: [String(describing: state_startDateFrom), String(describing: state_startDateTo)]) { _, _ in
            refresh_ranged?.cancel()
            ds_ranged_token = UUID()
            ds_ranged_loading = true
            ds_ranged_rows = []
            ds_ranged_record = [:]
            refresh_ranged = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_ranged()
            }
        }
        .onDisappear { refresh_ranged?.cancel() }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "CampaignList" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await loadDataSource_campaigns() }
            group.addTask { await loadDataSource_ranged() }
        }
    }

    @MainActor
    private func loadDataSource_campaigns() async {
        let token = UUID()
        ds_campaigns_token = token
        ds_campaigns_loading = true
        ds_campaigns_error = nil
        let path = state_status.isEmpty || state_status == "all"
            ? "/api/pricing-engine-module/promotional-campaigns"
            : "/api/pricing-engine-module/promotional-campaigns/get-by-active?isActive=\((state_status).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_campaigns_token == token else { return }
            ds_campaigns_record = QcRecordReader.decodeObject(data)
            ds_campaigns_rows = GatewayRows.decode(data).rows
            ds_campaigns_loading = false
        } catch {
            guard ds_campaigns_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_campaigns_record = [:]
                ds_campaigns_rows = []
                ds_campaigns_loading = false
                return
            }
            ds_campaigns_record = [:]
            ds_campaigns_rows = []
            ds_campaigns_error = PortalErrors.record(error)
            ds_campaigns_loading = false
        }
    }

    @MainActor
    private func loadDataSource_ranged() async {
        let token = UUID()
        ds_ranged_token = token
        ds_ranged_loading = true
        ds_ranged_error = nil
        if state_startDateFrom.isEmpty || state_startDateTo.isEmpty {
            ds_ranged_record = [:]
            ds_ranged_rows = []
            ds_ranged_loading = false
            return
        }
        let path = "/api/pricing-engine-module/promotional-campaigns/get-campaigns-in-date-range?startDate_From=\((state_startDateFrom).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")&startDate_To=\((state_startDateTo).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_ranged_token == token else { return }
            ds_ranged_record = QcRecordReader.decodeObject(data)
            ds_ranged_rows = GatewayRows.decode(data).rows
            ds_ranged_loading = false
        } catch {
            guard ds_ranged_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_ranged_record = [:]
                ds_ranged_rows = []
                ds_ranged_loading = false
                return
            }
            ds_ranged_error = PortalErrors.record(error)
            ds_ranged_loading = false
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
            state_status = "true"
        case "filterDates":
            await loadDataSource_ranged()
        default:
            break
        }
    }
}
