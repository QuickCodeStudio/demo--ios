import SwiftUI

/// Generated from Screen JSON (SellerCommissionDetail). Do not hand-edit.
struct SellerCommissionDetailView: View {
    let sellerId: String

    init(sellerId: String = "") {
        self.sellerId = sellerId
    }

    init(keys: [String]) {
        self.sellerId = keys.indices.contains(0) ? keys[0] : ""
    }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_assignment_record: [String: Any] = [:]
    @State private var ds_assignment_rows: [GatewayRow] = []
    @State private var ds_assignment_loading: Bool = false
    @State private var ds_assignment_error: String? = nil
    @State private var ds_assignment_token: UUID = UUID()
    @State private var state_commissionModelId: String = ""
    @State private var activeSheetId: String? = nil
    @State private var sheet_assignCommissionSheet_submitting: Bool = false
    @State private var sheet_assignCommissionSheet_error: String? = nil
    @State private var sheet_assignCommissionSheet_fieldErrors: [String: String] = [:]
    @State private var form_assignCommissionSheet_assignBtn: String = ""
    @State private var activeDialogId: String? = nil
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { String(describing: sellerId) }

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
                    if ds_assignment_loading && ds_assignment_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: true, errorMessage: nil, emptyMessage: "", onRetry: { Task { await loadDataSource_assignment() } })
                    } else if let err = ds_assignment_error, ds_assignment_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: false, errorMessage: err, emptyMessage: "", onRetry: { Task { await loadDataSource_assignment() } })
                    } else {
                        QcSummaryCard(title: QcRecordReader.stringValue(ds_assignment_record, key: "commissionModelId"), subtitle: QcRecordReader.stringValue(ds_assignment_record, key: "effectiveDate"), badge: "", accent: "primary")
                    }
                    if horizontalSizeClass == .regular {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .top), count: 2), alignment: .leading, spacing: 16) {
                            QcEntityCard(title: "Commission model", value: QcRecordReader.stringValue(ds_assignment_record, key: "commissionModelId"), accent: "neutral")
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 16) {
                            QcEntityCard(title: "Commission model", value: QcRecordReader.stringValue(ds_assignment_record, key: "commissionModelId"), accent: "neutral")
                        }
                    }
                    if ds_assignment_loading && ds_assignment_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: true, errorMessage: nil, emptyMessage: "", onRetry: { Task { await loadDataSource_assignment() } })
                    } else if let err = ds_assignment_error, ds_assignment_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: false, errorMessage: err, emptyMessage: "", onRetry: { Task { await loadDataSource_assignment() } })
                    } else {
                        PortalValueList(values: [
                            PortalValue(id: "commissionModelId", label: "Commission Model Id", text: QcRecordReader.stringValue(ds_assignment_record, key: "commissionModelId"), kind: .text),
                            PortalValue(id: "effectiveDate", label: "Effective Date", text: QcRecordReader.stringValue(ds_assignment_record, key: "effectiveDate"), kind: .text)
                        ])
                    }
                    QcActionGroup(items: [
                        QcActionItem(id: "openAssignModel", title: "Assign model", style: "secondary", disabled: false, busy: busyActionIds.contains("openAssignModel")) { triggerAction("openAssignModel") },
                        QcActionItem(id: "showPolicyInfo", title: "Policy", style: "secondary", disabled: false, busy: busyActionIds.contains("showPolicyInfo")) { triggerAction("showPolicyInfo") }
                    ])
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Seller commission")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "SellerCommissionDetail" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
        .sheet(isPresented: Binding(
            get: { activeSheetId == "assignCommissionSheet" },
            set: { if !$0 && activeSheetId == "assignCommissionSheet" { activeSheetId = nil } }
        )) {
            sheetContent_assignCommissionSheet()
        }
        .alert("Commission policy", isPresented: Binding(
            get: { activeDialogId == "commissionPolicyDialog" },
            set: { if !$0 && activeDialogId == "commissionPolicyDialog" { activeDialogId = nil } }
        )) {
            Button("Close", role: .cancel) { activeDialogId = nil }
        } message: {
            Text("Seller commission assignments take effect on the next settlement period.")
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_assignment()
    }

    @MainActor
    private func loadDataSource_assignment() async {
        let token = UUID()
        ds_assignment_token = token
        ds_assignment_loading = true
        ds_assignment_error = nil
        let path = "/api/pricing-engine-module/seller-commission-assignments/get-by-seller-id?sellerId=\((sellerId).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_assignment_token == token else { return }
            ds_assignment_record = QcRecordReader.decodeObject(data)
            ds_assignment_rows = GatewayRows.decode(data).rows
            ds_assignment_loading = false
        } catch {
            guard ds_assignment_token == token else { return }
            ds_assignment_error = PortalErrors.record(error)
            ds_assignment_loading = false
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
        case "openAssignModel":
            sheet_assignCommissionSheet_error = nil
            sheet_assignCommissionSheet_fieldErrors = [:]
            activeSheetId = "assignCommissionSheet"
        case "showPolicyInfo":
            activeDialogId = "commissionPolicyDialog"
        case "assignModel":
            guard await QcApprovalPrompt.confirm(title: "Assign", message: "Assign this commission model?", accept: "Confirm", cancel: "Cancel") else { return }
            toast.show("Action unavailable. No matching API operation.")
        default:
            break
        }
    }

    @ViewBuilder
    private func sheetContent_assignCommissionSheet() -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let err = sheet_assignCommissionSheet_error, !err.isEmpty {
                        QcSheetFormErrorBanner(message: err)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Commission model id").font(.subheadline.weight(.semibold))
                            if true { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Commission model id", text: $state_commissionModelId)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_assignCommissionSheet_fieldErrors["modelIdField"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Assign").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Assign", text: $form_assignCommissionSheet_assignBtn)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_assignCommissionSheet_fieldErrors["assignBtn"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                }
                .padding(ShellMetrics.screenPadding)
            }
            .navigationTitle("Assign commission model")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { activeSheetId = nil }
                        .disabled(sheet_assignCommissionSheet_submitting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { activeSheetId = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func canSubmitSheet_assignCommissionSheet() -> Bool {
        if (true) && (true) && state_commissionModelId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return false }
        return true
    }
}
