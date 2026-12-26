import SwiftUI

/// Generated from Screen JSON (SellerPayouts). Do not hand-edit.
struct SellerPayoutsView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_payouts_record: [String: Any] = [:]
    @State private var ds_payouts_rows: [GatewayRow] = []
    @State private var ds_payouts_loading: Bool = false
    @State private var ds_payouts_error: String? = nil
    @State private var ds_payouts_token: UUID = UUID()
    @State private var refresh_payouts: Task<Void, Never>?
    @State private var state_approverSign: String = ""
    @State private var state_query: String = ""
    @State private var state_sellerId: String = ""
    @State private var state_status: String = "PENDING"
    @State private var activeSheetId: String? = nil
    @State private var sheet_payoutSignSheet_submitting: Bool = false
    @State private var sheet_payoutSignSheet_error: String? = nil
    @State private var sheet_payoutSignSheet_fieldErrors: [String: String] = [:]
    @State private var form_payoutSignSheet_signGo: String = ""
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "SellerPayouts" }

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
                    QcSearchBar(text: $state_query, placeholder: "Search payouts")
                    QcFilterChips(selection: $state_status, multi: false, options: [
                        QcChipOption(id: "PENDING", title: "Pending"),
                        QcChipOption(id: "APPROVED", title: "Approved"),
                        QcChipOption(id: "PAID", title: "Paid"),
                        QcChipOption(id: "FAILED", title: "Failed"),
                        QcChipOption(id: "all", title: "All")
                    ])
                    QcSectionGrid(columns: 2) {
                        QcMetricCard(title: "Net payout", value: QcRecordReader.stringValue(ds_payouts_record, key: "netPayoutAmount"), format: "currency", currency: "", accent: "neutral")
                        QcMetricCard(title: "Status", value: QcRecordReader.stringValue(ds_payouts_record, key: "status"), format: "", currency: "", accent: "neutral")
                    }
                    if ds_payouts_loading && ds_payouts_rows.isEmpty {
                        QcSectionStateCard(title: "Payouts", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_payouts() } })
                    } else if let err = ds_payouts_error, ds_payouts_rows.isEmpty {
                        QcSectionStateCard(title: "Payouts", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_payouts() } })
                    } else if ds_payouts_rows.isEmpty {
                        if !QcRecordReader.equals(state_status, "all") {
                            QcEmptyState(title: "No payouts in this status", subtitle: "Try another status.", icon: "tray", actionTitle: "Show pending", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else if QcRowProjector.matching(ds_payouts_rows, query: state_query).isEmpty {
                        QcEmptyState(title: "No results", subtitle: "Try a different search.", icon: "magnifyingglass")
                    } else {
                        QcItemTemplateCardList(
                            title: "Payouts",
                            rows: QcRowProjector.matching(ds_payouts_rows, query: state_query).map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: "#\(QcRowProjector.string(row, key: "ID"))",
                                    subtitle: "Requested date: \(QcRowProjector.string(row, key: "REQUESTED_DATE"))",
                                    description: "",
                                    badge: QcRowProjector.string(row, key: "STATUS"),
                                    trailing: QcRowProjector.format(QcRowProjector.string(row, key: "NET_PAYOUT_AMOUNT"), format: "number", currency: ""),
                                    image: "",
                                    accent: "warning"
                                )
                            },
                            accent: "warning",
                            onSelect: nil
                        )
                    }
                    if ((QcRecordReader.equals(state_status, "PENDING"))) {
                    QcActionGroup(items: [
                        (QcRecordReader.equals(state_status, "PENDING")) ? QcActionItem(id: "openSign", title: "Sign & approve", style: "secondary", disabled: false, busy: busyActionIds.contains("openSign")) { triggerAction("openSign") } : nil
                    ].compactMap { $0 })
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if ((QcRecordReader.equals(state_status, "APPROVED")) || (QcRecordReader.equals(state_status, "PENDING"))) {
            QcStickyActionBar(items: [
                (QcRecordReader.equals(state_status, "APPROVED")) ? QcActionItem(id: "markPaid", title: "Mark as paid", style: "secondary", disabled: false, busy: busyActionIds.contains("markPaid")) { triggerAction("markPaid") } : nil,
                (QcRecordReader.equals(state_status, "PENDING")) ? QcActionItem(id: "approvePayout", title: "Approve", style: "primary", disabled: !(!QcRecordReader.stringify((state_approverSign as Any?) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty), busy: busyActionIds.contains("approvePayout")) { triggerAction("approvePayout") } : nil
            ].compactMap { $0 })
            }
        }
        .navigationTitle("Payouts")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onChange(of: [String(describing: state_status)]) { _, _ in
            refresh_payouts?.cancel()
            ds_payouts_token = UUID()
            ds_payouts_loading = true
            ds_payouts_rows = []
            ds_payouts_record = [:]
            refresh_payouts = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_payouts()
            }
        }
        .onDisappear { refresh_payouts?.cancel() }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "SellerPayouts" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
        .sheet(isPresented: Binding(
            get: { activeSheetId == "payoutSignSheet" },
            set: { if !$0 && activeSheetId == "payoutSignSheet" { activeSheetId = nil } }
        )) {
            sheetContent_payoutSignSheet()
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_payouts()
    }

    @MainActor
    private func loadDataSource_payouts() async {
        let token = UUID()
        ds_payouts_token = token
        ds_payouts_loading = true
        ds_payouts_error = nil
        let path = state_status.isEmpty || state_status == "all"
            ? "/api/finance-settlement-module/seller-payouts"
            : "/api/finance-settlement-module/seller-payouts/get-by-status?sellerPayoutStatus=\((state_status).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_payouts_token == token else { return }
            ds_payouts_record = QcRecordReader.decodeObject(data)
            ds_payouts_rows = GatewayRows.decode(data).rows
            ds_payouts_loading = false
        } catch {
            guard ds_payouts_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_payouts_record = [:]
                ds_payouts_rows = []
                ds_payouts_loading = false
                return
            }
            ds_payouts_record = [:]
            ds_payouts_rows = []
            ds_payouts_error = PortalErrors.record(error)
            ds_payouts_loading = false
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
            state_status = "PENDING"
        case "approvePayout":
            guard QcRecordReader.equals(state_status, "PENDING") else { return }
            guard !QcRecordReader.stringify((state_approverSign as Any?) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            guard await QcApprovalPrompt.confirm(title: "Approve", message: "Approve this payout?", accept: "Confirm", cancel: "Cancel") else { return }
            guard QcRecordReader.equals(state_status, "PENDING") else { return }
            guard !QcRecordReader.stringify((state_approverSign as Any?) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            guard await QcDeviceGate.authenticate(reason: "Approve", allowDeviceCredential: false) else {
                toast.show("Authentication required.")
                return
            }
            guard QcRecordReader.equals(state_status, "PENDING") else { return }
            guard !QcRecordReader.stringify((state_approverSign as Any?) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            var writeSucceeded = false
            let path = "/api/finance-settlement-module/seller-payouts/approve/\((QcRecordReader.stringValue(ds_payouts_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            let body: [String: Any] = [:]
            do {
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "SellerPayouts"])
                await loadDataSource_payouts()
                toast.show("Approve completed.")
            }
        case "markPaid":
            guard QcRecordReader.equals(state_status, "APPROVED") else { return }
            guard await QcApprovalPrompt.confirm(title: "Mark as paid", message: "Mark as paid? This changes the record immediately.", accept: "Confirm", cancel: "Cancel") else { return }
            guard QcRecordReader.equals(state_status, "APPROVED") else { return }
            var writeSucceeded = false
            let path = "/api/finance-settlement-module/seller-payouts/mark-as-paid/\((QcRecordReader.stringValue(ds_payouts_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            let body: [String: Any] = [:]
            do {
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "SellerPayouts"])
                await loadDataSource_payouts()
                toast.show("Mark as paid completed.")
            }
        case "openSign":
            guard QcRecordReader.equals(state_status, "PENDING") else { return }
            sheet_payoutSignSheet_error = nil
            sheet_payoutSignSheet_fieldErrors = [:]
            activeSheetId = "payoutSignSheet"
        default:
            break
        }
    }

    @ViewBuilder
    private func sheetContent_payoutSignSheet() -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let err = sheet_payoutSignSheet_error, !err.isEmpty {
                        QcSheetFormErrorBanner(message: err)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Finance approver signature").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Finance approver signature", text: $state_approverSign)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_payoutSignSheet_fieldErrors["sign"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Confirm approve").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Confirm approve", text: $form_payoutSignSheet_signGo)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_payoutSignSheet_fieldErrors["signGo"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                }
                .padding(ShellMetrics.screenPadding)
            }
            .navigationTitle("Approve with signature")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { activeSheetId = nil }
                        .disabled(sheet_payoutSignSheet_submitting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { activeSheetId = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func canSubmitSheet_payoutSignSheet() -> Bool {
        return true
    }
}
