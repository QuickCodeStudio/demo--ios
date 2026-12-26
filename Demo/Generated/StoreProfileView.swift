import SwiftUI

/// Generated from Screen JSON (StoreProfile). Do not hand-edit.
struct StoreProfileView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_store_record: [String: Any] = [:]
    @State private var ds_store_rows: [GatewayRow] = []
    @State private var ds_store_loading: Bool = false
    @State private var ds_store_error: String? = nil
    @State private var ds_store_token: UUID = UUID()
    @State private var state_description: String = ""
    @State private var state_logoUrl: String = ""
    @State private var state_name: String = ""
    @State private var state_storeCoord: String = "41.015,28.98"
    @State private var activeSheetId: String? = nil
    @State private var sheet_editStoreSheet_submitting: Bool = false
    @State private var sheet_editStoreSheet_error: String? = nil
    @State private var sheet_editStoreSheet_fieldErrors: [String: String] = [:]
    @State private var form_editStoreSheet_saveBtn: String = ""
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "StoreProfile" }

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
                    if ds_store_loading && ds_store_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: true, errorMessage: nil, emptyMessage: "", onRetry: { Task { await loadDataSource_store() } })
                    } else if let err = ds_store_error, ds_store_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: false, errorMessage: err, emptyMessage: "", onRetry: { Task { await loadDataSource_store() } })
                    } else {
                        QcSummaryCard(title: QcRecordReader.stringValue(ds_store_record, key: "name"), subtitle: QcRecordReader.stringValue(ds_store_record, key: "slug"), badge: QcRecordReader.stringValue(ds_store_record, key: "isActive"), accent: "primary")
                    }
                    if ds_store_loading && ds_store_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: true, errorMessage: nil, emptyMessage: "", onRetry: { Task { await loadDataSource_store() } })
                    } else if let err = ds_store_error, ds_store_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: false, errorMessage: err, emptyMessage: "", onRetry: { Task { await loadDataSource_store() } })
                    } else {
                        PortalValueList(values: [
                            PortalValue(id: "name", label: "Name", text: QcRecordReader.stringValue(ds_store_record, key: "name"), kind: .text),
                            PortalValue(id: "slug", label: "Slug", text: QcRecordReader.stringValue(ds_store_record, key: "slug"), kind: .text),
                            PortalValue(id: "isActive", label: "Is Active", text: QcRecordReader.stringValue(ds_store_record, key: "isActive"), kind: .text),
                            PortalValue(id: "description", label: "Description", text: QcRecordReader.stringValue(ds_store_record, key: "description"), kind: .text)
                        ])
                    }
                    QcMapViewPanel(title: "Store on map", selectedCoordinate: $state_storeCoord, pins: QcMapViewPanel.pins(from: ds_store_rows))
                    QcLocationPicker(value: $state_storeCoord, title: "Set store coordinates")
                    QcCameraCapture(value: $state_logoUrl, title: "Storefront photo")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .safeAreaInset(edge: .bottom) {
            QcStickyActionBar(items: [
                QcActionItem(id: "openEdit", title: "Update profile", style: "primary", disabled: false, busy: busyActionIds.contains("openEdit")) { triggerAction("openEdit") }
            ])
        }
        .navigationTitle("Store")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "StoreProfile" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
        .sheet(isPresented: Binding(
            get: { activeSheetId == "editStoreSheet" },
            set: { if !$0 && activeSheetId == "editStoreSheet" { activeSheetId = nil } }
        )) {
            sheetContent_editStoreSheet()
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_store()
    }

    @MainActor
    private func loadDataSource_store() async {
        let token = UUID()
        ds_store_token = token
        ds_store_loading = true
        ds_store_error = nil
        let path = "/api/seller-management-module/stores/get-by-seller-id?storeSellerId=\((session.screenClaim("SELLER_ID")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        let cacheKey = QcScreenDraft.storageKey([session.screenClaim("sub"), session.email, session.permissionGroup, "SellerManagementModule", "StoreProfile", "store", routeSignature, path])
        if let cached = QcOfflineOutboxStore.shared.loadCachedData(key: cacheKey) {
            ds_store_record = QcRecordReader.decodeObject(cached)
            ds_store_rows = GatewayRows.decode(cached).rows
        }
        do {
            let data = try await session.pathData(path)
            guard ds_store_token == token else { return }
            QcOfflineOutboxStore.shared.saveCachedData(data, key: cacheKey)
            ds_store_record = QcRecordReader.decodeObject(data)
            ds_store_rows = GatewayRows.decode(data).rows
            ds_store_loading = false
        } catch {
            guard ds_store_token == token else { return }
            if ds_store_record.isEmpty && ds_store_rows.isEmpty {
                ds_store_error = PortalErrors.record(error)
            }
            ds_store_loading = false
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
        case "openEdit":
            sheet_editStoreSheet_error = nil
            sheet_editStoreSheet_fieldErrors = [:]
            activeSheetId = "editStoreSheet"
        case "saveProfile":
            guard await QcApprovalPrompt.confirm(title: "Save profile", message: "Save store profile?", accept: "Confirm", cancel: "Cancel") else { return }
            var writeSucceeded = false
            let path = "/api/seller-management-module/stores/update-profile/\((QcRecordReader.stringValue(ds_store_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            var body: [String: Any] = [:]
            do {
                body["storeName"] = try QcMediaStore.jsonValue(((state_name) as Any? ?? NSNull()))
                body["storeDescription"] = try QcMediaStore.jsonValue(((state_description) as Any? ?? NSNull()))
                body["storeLogoUrl"] = try QcMediaStore.jsonValue(((state_logoUrl) as Any? ?? NSNull()))
                body["storeCoordinates"] = try QcMediaStore.jsonValue(((state_storeCoord) as Any? ?? NSNull()))
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "StoreProfile"])
                await loadDataSource_store()
            }
        default:
            break
        }
    }

    @ViewBuilder
    private func sheetContent_editStoreSheet() -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let err = sheet_editStoreSheet_error, !err.isEmpty {
                        QcSheetFormErrorBanner(message: err)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Name").font(.subheadline.weight(.semibold))
                            if true { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Name", text: $state_name)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_editStoreSheet_fieldErrors["nameField"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Description").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Description", text: $state_description)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_editStoreSheet_fieldErrors["descField"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Logo URL").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Logo URL", text: $state_logoUrl)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_editStoreSheet_fieldErrors["logoField"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Storefront photo").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Storefront photo", text: $state_logoUrl)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_editStoreSheet_fieldErrors["logoCam"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Save profile").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Save profile", text: $form_editStoreSheet_saveBtn)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_editStoreSheet_fieldErrors["saveBtn"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                }
                .padding(ShellMetrics.screenPadding)
            }
            .navigationTitle("Update store profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { activeSheetId = nil }
                        .disabled(sheet_editStoreSheet_submitting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { activeSheetId = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func canSubmitSheet_editStoreSheet() -> Bool {
        if (true) && (true) && state_name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return false }
        return true
    }
}
