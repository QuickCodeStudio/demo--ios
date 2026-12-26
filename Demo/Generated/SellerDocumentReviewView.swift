import SwiftUI

/// Generated from Screen JSON (SellerDocumentReview). Do not hand-edit.
struct SellerDocumentReviewView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_documents_record: [String: Any] = [:]
    @State private var ds_documents_rows: [GatewayRow] = []
    @State private var ds_documents_loading: Bool = false
    @State private var ds_documents_error: String? = nil
    @State private var ds_documents_token: UUID = UUID()
    @State private var refresh_documents: Task<Void, Never>?
    @State private var state_docPhoto: String = ""
    @State private var state_rejectionReason: String = ""
    @State private var state_reviewerSign: String = ""
    @State private var state_status: String = "PENDING"
    @State private var activeSheetId: String? = nil
    @State private var sheet_rejectDocumentSheet_submitting: Bool = false
    @State private var sheet_rejectDocumentSheet_error: String? = nil
    @State private var sheet_rejectDocumentSheet_fieldErrors: [String: String] = [:]
    @State private var form_rejectDocumentSheet_confirmReject: String = ""
    @State private var sheet_verifyDocumentSheet_submitting: Bool = false
    @State private var sheet_verifyDocumentSheet_error: String? = nil
    @State private var sheet_verifyDocumentSheet_fieldErrors: [String: String] = [:]
    @State private var form_verifyDocumentSheet_docAttach: String = ""
    @State private var form_verifyDocumentSheet_confirmVerify: String = ""
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "SellerDocumentReview" }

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
                    QcFilterChips(selection: $state_status, multi: false, options: [
                        QcChipOption(id: "PENDING", title: "Pending"),
                        QcChipOption(id: "VERIFIED", title: "Verified"),
                        QcChipOption(id: "REJECTED", title: "Rejected"),
                        QcChipOption(id: "all", title: "All")
                    ])
                    if ds_documents_loading && ds_documents_rows.isEmpty {
                        QcSectionStateCard(title: "Documents", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_documents() } })
                    } else if let err = ds_documents_error, ds_documents_rows.isEmpty {
                        QcSectionStateCard(title: "Documents", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_documents() } })
                    } else if ds_documents_rows.isEmpty {
                        if !QcRecordReader.equals(state_status, "all") {
                            QcEmptyState(title: "No documents in this status", subtitle: "Try another status.", icon: "tray", actionTitle: "Show pending", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else {
                        QcItemTemplateCardList(
                            title: "Documents",
                            rows: ds_documents_rows.map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "DOCUMENT_TYPE"),
                                    subtitle: "Uploaded date: \(QcRowProjector.string(row, key: "UPLOADED_DATE"))",
                                    description: "",
                                    badge: QcRowProjector.string(row, key: "STATUS"),
                                    trailing: "",
                                    image: "",
                                    accent: "warning"
                                )
                            },
                            accent: "warning",
                            onSelect: nil
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if ((QcRecordReader.equals(state_status, "PENDING")) || (QcRecordReader.equals(state_status, "PENDING"))) {
            QcStickyActionBar(items: [
                (QcRecordReader.equals(state_status, "PENDING")) ? QcActionItem(id: "openReject", title: "Reject", style: "secondary", disabled: false, busy: busyActionIds.contains("openReject")) { triggerAction("openReject") } : nil,
                (QcRecordReader.equals(state_status, "PENDING")) ? QcActionItem(id: "openVerify", title: "Verify", style: "primary", disabled: false, busy: busyActionIds.contains("openVerify")) { triggerAction("openVerify") } : nil
            ].compactMap { $0 })
            }
        }
        .navigationTitle("Seller documents")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onChange(of: [String(describing: state_status)]) { _, _ in
            refresh_documents?.cancel()
            ds_documents_token = UUID()
            ds_documents_loading = true
            ds_documents_rows = []
            ds_documents_record = [:]
            refresh_documents = Task {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await loadDataSource_documents()
            }
        }
        .onDisappear { refresh_documents?.cancel() }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "SellerDocumentReview" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
        .sheet(isPresented: Binding(
            get: { activeSheetId == "rejectDocumentSheet" },
            set: { if !$0 && activeSheetId == "rejectDocumentSheet" { activeSheetId = nil } }
        )) {
            sheetContent_rejectDocumentSheet()
        }
        .sheet(isPresented: Binding(
            get: { activeSheetId == "verifyDocumentSheet" },
            set: { if !$0 && activeSheetId == "verifyDocumentSheet" { activeSheetId = nil } }
        )) {
            sheetContent_verifyDocumentSheet()
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_documents()
    }

    @MainActor
    private func loadDataSource_documents() async {
        let token = UUID()
        ds_documents_token = token
        ds_documents_loading = true
        ds_documents_error = nil
        let path = state_status.isEmpty || state_status == "all"
            ? "/api/seller-management-module/seller-documents"
            : "/api/seller-management-module/seller-documents/get-by-status/\((state_status).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_documents_token == token else { return }
            ds_documents_record = QcRecordReader.decodeObject(data)
            ds_documents_rows = GatewayRows.decode(data).rows
            ds_documents_loading = false
        } catch {
            guard ds_documents_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_documents_record = [:]
                ds_documents_rows = []
                ds_documents_loading = false
                return
            }
            ds_documents_record = [:]
            ds_documents_rows = []
            ds_documents_error = PortalErrors.record(error)
            ds_documents_loading = false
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
        case "openReject":
            guard QcRecordReader.equals(state_status, "PENDING") else { return }
            sheet_rejectDocumentSheet_error = nil
            sheet_rejectDocumentSheet_fieldErrors = [:]
            activeSheetId = "rejectDocumentSheet"
        case "openVerify":
            guard QcRecordReader.equals(state_status, "PENDING") else { return }
            sheet_verifyDocumentSheet_error = nil
            sheet_verifyDocumentSheet_fieldErrors = [:]
            activeSheetId = "verifyDocumentSheet"
        case "uploadDoc":
            var writeSucceeded = false
            let path = "/api/seller-management-module/seller-documents/update-file/\((QcRecordReader.stringValue(ds_documents_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            var body: [String: Any] = [:]
            do {
                body["sellerDocumentFileUrl"] = try QcMediaStore.jsonValue(((state_docPhoto) as Any? ?? NSNull()))
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "SellerDocumentReview"])
            }
        case "verifyDocument":
            guard QcRecordReader.equals(state_status, "PENDING") else { return }
            guard !QcRecordReader.stringify((state_reviewerSign as Any?) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            guard await QcApprovalPrompt.confirm(title: "Verify", message: "Verify this document?", accept: "Confirm", cancel: "Cancel") else { return }
            guard QcRecordReader.equals(state_status, "PENDING") else { return }
            guard !QcRecordReader.stringify((state_reviewerSign as Any?) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            guard await QcDeviceGate.authenticate(reason: "Verify", allowDeviceCredential: false) else {
                toast.show("Authentication required.")
                return
            }
            guard QcRecordReader.equals(state_status, "PENDING") else { return }
            guard !QcRecordReader.stringify((state_reviewerSign as Any?) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            var writeSucceeded = false
            let path = "/api/seller-management-module/seller-documents/verify/\((QcRecordReader.stringValue(ds_documents_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            var body: [String: Any] = [:]
            do {
                body["sellerDocumentReviewerSign"] = try QcMediaStore.jsonValue(((state_reviewerSign) as Any? ?? NSNull()))
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "SellerDocumentReview"])
                await loadDataSource_documents()
            }
        case "rejectDocument":
            guard QcRecordReader.equals(state_status, "PENDING") else { return }
            guard await QcApprovalPrompt.confirm(title: "Reject", message: "Reject? This changes the record immediately.", accept: "Confirm", cancel: "Cancel") else { return }
            guard QcRecordReader.equals(state_status, "PENDING") else { return }
            guard await QcDeviceGate.authenticate(reason: "Reject", allowDeviceCredential: false) else {
                toast.show("Authentication required.")
                return
            }
            guard QcRecordReader.equals(state_status, "PENDING") else { return }
            var writeSucceeded = false
            let path = "/api/seller-management-module/seller-documents/reject/\((QcRecordReader.stringValue(ds_documents_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            var body: [String: Any] = [:]
            do {
                body["sellerDocumentRejectionReason"] = try QcMediaStore.jsonValue(((state_rejectionReason) as Any? ?? NSNull()))
                body["sellerDocumentDocPhoto"] = try QcMediaStore.jsonValue(((state_docPhoto) as Any? ?? NSNull()))
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "SellerDocumentReview"])
                await loadDataSource_documents()
            }
        default:
            break
        }
    }

    @ViewBuilder
    private func sheetContent_rejectDocumentSheet() -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let err = sheet_rejectDocumentSheet_error, !err.isEmpty {
                        QcSheetFormErrorBanner(message: err)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Capture unclear page").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Capture unclear page", text: $state_docPhoto)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_rejectDocumentSheet_fieldErrors["docCam"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Rejection reason").font(.subheadline.weight(.semibold))
                            if true { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Rejection reason", text: $state_rejectionReason)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_rejectDocumentSheet_fieldErrors["reason"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Dictate reason").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Dictate reason", text: $state_rejectionReason)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_rejectDocumentSheet_fieldErrors["reasonVoice"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Reject").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Reject", text: $form_rejectDocumentSheet_confirmReject)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_rejectDocumentSheet_fieldErrors["confirmReject"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                }
                .padding(ShellMetrics.screenPadding)
            }
            .navigationTitle("Reject document")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { activeSheetId = nil }
                        .disabled(sheet_rejectDocumentSheet_submitting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { activeSheetId = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func canSubmitSheet_rejectDocumentSheet() -> Bool {
        if (true) && (true) && state_rejectionReason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return false }
        return true
    }

    @ViewBuilder
    private func sheetContent_verifyDocumentSheet() -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let err = sheet_verifyDocumentSheet_error, !err.isEmpty {
                        QcSheetFormErrorBanner(message: err)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Document file").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Document file", text: $form_verifyDocumentSheet_docAttach)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_verifyDocumentSheet_fieldErrors["docAttach"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Reviewer sign-off").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Reviewer sign-off", text: $state_reviewerSign)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_verifyDocumentSheet_fieldErrors["reviewerSign"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Verify").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Verify", text: $form_verifyDocumentSheet_confirmVerify)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_verifyDocumentSheet_fieldErrors["confirmVerify"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                }
                .padding(ShellMetrics.screenPadding)
            }
            .navigationTitle("Verify document")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { activeSheetId = nil }
                        .disabled(sheet_verifyDocumentSheet_submitting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { activeSheetId = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func canSubmitSheet_verifyDocumentSheet() -> Bool {
        return true
    }
}
