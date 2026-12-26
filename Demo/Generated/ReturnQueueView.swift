import SwiftUI

/// Generated from Screen JSON (ReturnQueue). Do not hand-edit.
struct ReturnQueueView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_returns_record: [String: Any] = [:]
    @State private var ds_returns_rows: [GatewayRow] = []
    @State private var ds_returns_loading: Bool = false
    @State private var ds_returns_error: String? = nil
    @State private var ds_returns_token: UUID = UUID()
    @State private var refresh_returns: Task<Void, Never>?
    @State private var state_evidencePhoto: String = ""
    @State private var state_signature: String = ""
    @State private var state_status: String = "REQUESTED"
    @State private var state_voiceNote: String = ""
    @State private var activeSheetId: String? = nil
    @State private var sheet_returnEvidenceSheet_submitting: Bool = false
    @State private var sheet_returnEvidenceSheet_error: String? = nil
    @State private var sheet_returnEvidenceSheet_fieldErrors: [String: String] = [:]
    @State private var form_returnEvidenceSheet_evAttach: String = ""
    @State private var form_returnEvidenceSheet_evDone: String = ""
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "ReturnQueue" }

    var body: some View {
        if session.canOpenScreen(roles: ["Seller"]) {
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
                    QcFilterChips(selection: $state_status, multi: false, options: [
                        QcChipOption(id: "REQUESTED", title: "Pending"),
                        QcChipOption(id: "APPROVED", title: "Approved"),
                        QcChipOption(id: "REJECTED", title: "Rejected"),
                        QcChipOption(id: "COMPLETED", title: "Completed"),
                        QcChipOption(id: "all", title: "All")
                    ])
                    if ds_returns_loading && ds_returns_rows.isEmpty {
                        QcSectionStateCard(title: "Return requests", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_returns() } })
                    } else if let err = ds_returns_error, ds_returns_rows.isEmpty {
                        QcSectionStateCard(title: "Return requests", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_returns() } })
                    } else if ds_returns_rows.isEmpty {
                        if !QcRecordReader.equals(state_status, "all") {
                            QcEmptyState(title: "No returns in this status", subtitle: "Try another status.", icon: "tray", actionTitle: "Show pending", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else {
                        QcItemTemplateCardList(
                            title: "Return requests",
                            rows: ds_returns_rows.map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "REASON"),
                                    subtitle: "Requested date: \(QcRowProjector.string(row, key: "REQUESTED_DATE"))",
                                    description: "",
                                    badge: QcRowProjector.string(row, key: "STATUS"),
                                    trailing: "",
                                    image: "",
                                    accent: "warning"
                                )
                            },
                            accent: "warning",
                            onSelect: !(QcRecordReader.equals(state_status, "REQUESTED")) ? nil : { selected in
                                let item = ds_returns_rows.first(where: { $0.id == selected.id })
                                Task { await executeActionById("review", item: item) }
                            }
                        )
                    }
                    QcActionGroup(items: [
                        QcActionItem(id: "openEvidence", title: "Evidence", style: "secondary", disabled: false, busy: busyActionIds.contains("openEvidence")) { triggerAction("openEvidence") }
                    ])
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Return approval queue")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onChange(of: [String(describing: state_status)]) { _, _ in
            refresh_returns?.cancel()
            ds_returns_token = UUID()
            ds_returns_loading = true
            ds_returns_rows = []
            ds_returns_record = [:]
            refresh_returns = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_returns()
            }
        }
        .onDisappear { refresh_returns?.cancel() }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "ReturnQueue" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
        .sheet(isPresented: Binding(
            get: { activeSheetId == "returnEvidenceSheet" },
            set: { if !$0 && activeSheetId == "returnEvidenceSheet" { activeSheetId = nil } }
        )) {
            sheetContent_returnEvidenceSheet()
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_returns()
    }

    @MainActor
    private func loadDataSource_returns() async {
        let token = UUID()
        ds_returns_token = token
        ds_returns_loading = true
        ds_returns_error = nil
        let path = state_status.isEmpty || state_status == "all"
            ? "/api/order-management-module/return-requests/get-returns-by-seller/\((session.screenClaim("SELLER_ID")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            : "/api/order-management-module/return-requests/get-returns-by-seller-and-status/\((session.screenClaim("SELLER_ID")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")/\((state_status).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_returns_token == token else { return }
            ds_returns_record = QcRecordReader.decodeObject(data)
            ds_returns_rows = GatewayRows.decode(data).rows
            ds_returns_loading = false
        } catch {
            guard ds_returns_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_returns_record = [:]
                ds_returns_rows = []
                ds_returns_loading = false
                return
            }
            ds_returns_record = [:]
            ds_returns_rows = []
            ds_returns_error = PortalErrors.record(error)
            ds_returns_loading = false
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
            state_status = "REQUESTED"
        case "openEvidence":
            sheet_returnEvidenceSheet_error = nil
            sheet_returnEvidenceSheet_fieldErrors = [:]
            activeSheetId = "returnEvidenceSheet"
        case "uploadReturnEvidence":
            var writeSucceeded = false
            let path = "/api/order-management-module/return-requests/save-evidence/\((QcRecordReader.stringValue(ds_returns_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            var body: [String: Any] = [:]
            do {
                body["returnRequestEvidencePhoto"] = try QcMediaStore.jsonValue(((state_evidencePhoto) as Any? ?? NSNull()))
                body["returnRequestSignature"] = try QcMediaStore.jsonValue(((state_signature) as Any? ?? NSNull()))
                body["returnRequestVoiceNote"] = try QcMediaStore.jsonValue(((state_voiceNote) as Any? ?? NSNull()))
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "ReturnQueue"])
            }
        case "saveEvidence":
            var writeSucceeded = false
            let path = "/api/order-management-module/return-requests/save-evidence/\((QcRecordReader.stringValue(ds_returns_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            var body: [String: Any] = [:]
            do {
                body["returnRequestEvidencePhoto"] = try QcMediaStore.jsonValue(((state_evidencePhoto) as Any? ?? NSNull()))
                body["returnRequestSignature"] = try QcMediaStore.jsonValue(((state_signature) as Any? ?? NSNull()))
                body["returnRequestVoiceNote"] = try QcMediaStore.jsonValue(((state_voiceNote) as Any? ?? NSNull()))
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "ReturnQueue"])
            }
        case "review":
            guard QcRecordReader.equals(state_status, "REQUESTED") else { return }
            navDestination = QcScreenRoute(name: "ReturnReview", keys: [(item.map { QcRowProjector.string($0, key: "id") } ?? QcRecordReader.stringValue(ds_returns_record, key: "id")), (item.map { QcRowProjector.string($0, key: "reason") } ?? QcRecordReader.stringValue(ds_returns_record, key: "reason")), (item.map { QcRowProjector.string($0, key: "requestedDate") } ?? QcRecordReader.stringValue(ds_returns_record, key: "requestedDate"))])
        default:
            break
        }
    }

    @ViewBuilder
    private func sheetContent_returnEvidenceSheet() -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let err = sheet_returnEvidenceSheet_error, !err.isEmpty {
                        QcSheetFormErrorBanner(message: err)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Photo of returned item").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Photo of returned item", text: $state_evidencePhoto)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_returnEvidenceSheet_fieldErrors["evCam"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Extra files").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Extra files", text: $form_returnEvidenceSheet_evAttach)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_returnEvidenceSheet_fieldErrors["evAttach"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Dictate rejection reason").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Dictate rejection reason", text: $state_voiceNote)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_returnEvidenceSheet_fieldErrors["evVoice"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Seller acknowledgement").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Seller acknowledgement", text: $state_signature)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_returnEvidenceSheet_fieldErrors["evSign"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Save evidence").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Save evidence", text: $form_returnEvidenceSheet_evDone)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_returnEvidenceSheet_fieldErrors["evDone"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                }
                .padding(ShellMetrics.screenPadding)
            }
            .navigationTitle("Return evidence")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { activeSheetId = nil }
                        .disabled(sheet_returnEvidenceSheet_submitting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { activeSheetId = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func canSubmitSheet_returnEvidenceSheet() -> Bool {
        return true
    }
}
