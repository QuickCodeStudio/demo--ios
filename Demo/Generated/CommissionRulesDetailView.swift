import SwiftUI

/// Generated from Screen JSON (CommissionRulesDetail). Do not hand-edit.
struct CommissionRulesDetailView: View {
    let commissionModelId: String

    init(commissionModelId: String = "") {
        self.commissionModelId = commissionModelId
    }

    init(keys: [String]) {
        self.commissionModelId = keys.indices.contains(0) ? keys[0] : ""
    }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_rules_record: [String: Any] = [:]
    @State private var ds_rules_rows: [GatewayRow] = []
    @State private var ds_rules_loading: Bool = false
    @State private var ds_rules_error: String? = nil
    @State private var ds_rules_token: UUID = UUID()
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { String(describing: commissionModelId) }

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
                    QcSummaryCard(title: "Commission rules", subtitle: "Model \(commissionModelId)", badge: "", accent: "info")
                    if horizontalSizeClass == .regular {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .top), count: 2), alignment: .leading, spacing: 16) {
                            if ds_rules_loading && ds_rules_record.isEmpty {
                                QcSectionStateCard(title: "Commission breakdown", isLoading: true, errorMessage: nil, emptyMessage: "", onRetry: { Task { await loadDataSource_rules() } })
                            } else if let err = ds_rules_error, ds_rules_record.isEmpty {
                                QcSectionStateCard(title: "Commission breakdown", isLoading: false, errorMessage: err, emptyMessage: "", onRetry: { Task { await loadDataSource_rules() } })
                            } else {
                                QcMetricChartCard(title: "Commission breakdown", items: QcRecordReader.chartItems(record: ds_rules_record, fields: []))
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 16) {
                            if ds_rules_loading && ds_rules_record.isEmpty {
                                QcSectionStateCard(title: "Commission breakdown", isLoading: true, errorMessage: nil, emptyMessage: "", onRetry: { Task { await loadDataSource_rules() } })
                            } else if let err = ds_rules_error, ds_rules_record.isEmpty {
                                QcSectionStateCard(title: "Commission breakdown", isLoading: false, errorMessage: err, emptyMessage: "", onRetry: { Task { await loadDataSource_rules() } })
                            } else {
                                QcMetricChartCard(title: "Commission breakdown", items: QcRecordReader.chartItems(record: ds_rules_record, fields: []))
                            }
                        }
                    }
                    if ds_rules_loading && ds_rules_rows.isEmpty {
                        QcSectionStateCard(title: "Active rules", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_rules() } })
                    } else if let err = ds_rules_error, ds_rules_rows.isEmpty {
                        QcSectionStateCard(title: "Active rules", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_rules() } })
                    } else if ds_rules_rows.isEmpty {
                        QcSectionStateCard(title: "Active rules", isLoading: false, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_rules() } })
                    } else {
                        QcItemTemplateCardList(
                            title: "Active rules",
                            rows: ds_rules_rows.map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "COMMISSION_TYPE"),
                                    subtitle: row.subtitle,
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
                    if ds_rules_loading && ds_rules_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: true, errorMessage: nil, emptyMessage: "", onRetry: { Task { await loadDataSource_rules() } })
                    } else if let err = ds_rules_error, ds_rules_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: false, errorMessage: err, emptyMessage: "", onRetry: { Task { await loadDataSource_rules() } })
                    } else {
                        PortalValueList(values: [
                            PortalValue(id: "scope", label: "Scope", text: QcRecordReader.stringValue(ds_rules_record, key: "scope"), kind: .text),
                            PortalValue(id: "scopeId", label: "Scope Id", text: QcRecordReader.stringValue(ds_rules_record, key: "scopeId"), kind: .text),
                            PortalValue(id: "commissionType", label: "Commission Type", text: QcRecordReader.stringValue(ds_rules_record, key: "commissionType"), kind: .text),
                            PortalValue(id: "percentageRate", label: "Percentage Rate", text: QcRecordReader.stringValue(ds_rules_record, key: "percentageRate"), kind: .text),
                            PortalValue(id: "fixedAmount", label: "Fixed Amount", text: QcRecordReader.stringValue(ds_rules_record, key: "fixedAmount"), kind: .text)
                        ])
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Commission rules")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "CommissionRulesDetail" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_rules()
    }

    @MainActor
    private func loadDataSource_rules() async {
        let token = UUID()
        ds_rules_token = token
        ds_rules_loading = true
        ds_rules_error = nil
        let path = "/api/pricing-engine-module/commission-rules/get-active-rules-by-model?commissionModelId=\((commissionModelId).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        let cacheKey = QcScreenDraft.storageKey([session.screenClaim("sub"), session.email, session.permissionGroup, "PricingEngineModule", "CommissionRulesDetail", "rules", routeSignature, path])
        if let cached = QcOfflineOutboxStore.shared.loadCachedData(key: cacheKey) {
            ds_rules_record = QcRecordReader.decodeObject(cached)
            ds_rules_rows = GatewayRows.decode(cached).rows
        }
        do {
            let data = try await session.pathData(path)
            guard ds_rules_token == token else { return }
            QcOfflineOutboxStore.shared.saveCachedData(data, key: cacheKey)
            ds_rules_record = QcRecordReader.decodeObject(data)
            ds_rules_rows = GatewayRows.decode(data).rows
            ds_rules_loading = false
        } catch {
            guard ds_rules_token == token else { return }
            if ds_rules_record.isEmpty && ds_rules_rows.isEmpty {
                ds_rules_error = PortalErrors.record(error)
            }
            ds_rules_loading = false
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
