import SwiftUI

/// Generated from Screen JSON (SellerProducts). Do not hand-edit.
struct SellerProductsView: View {

    init(keys: [String] = []) { _ = keys }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_products_record: [String: Any] = [:]
    @State private var ds_products_rows: [GatewayRow] = []
    @State private var ds_products_loading: Bool = false
    @State private var ds_products_error: String? = nil
    @State private var ds_products_token: UUID = UUID()
    @State private var state_listingPhoto: String = ""
    @State private var state_price: String = ""
    @State private var state_query: String = ""
    @State private var state_stock: String = ""
    @State private var activeSheetId: String? = nil
    @State private var sheet_stockSheet_submitting: Bool = false
    @State private var sheet_stockSheet_error: String? = nil
    @State private var sheet_stockSheet_fieldErrors: [String: String] = [:]
    @State private var form_stockSheet_stockSave: String = ""
    @State private var sheet_priceSheet_submitting: Bool = false
    @State private var sheet_priceSheet_error: String? = nil
    @State private var sheet_priceSheet_fieldErrors: [String: String] = [:]
    @State private var form_priceSheet_priceSave: String = ""
    @State private var sheet_photoSheet_submitting: Bool = false
    @State private var sheet_photoSheet_error: String? = nil
    @State private var sheet_photoSheet_fieldErrors: [String: String] = [:]
    @State private var form_photoSheet_listingAttach: String = ""
    @State private var form_photoSheet_photoSave: String = ""
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { "SellerProducts" }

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
                    QcSearchBar(text: $state_query, placeholder: "Search my products")
                    if ds_products_loading && ds_products_rows.isEmpty {
                        QcSectionStateCard(title: "Active products", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_products() } })
                    } else if let err = ds_products_error, ds_products_rows.isEmpty {
                        QcSectionStateCard(title: "Active products", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_products() } })
                    } else if ds_products_rows.isEmpty {
                        if QcRecordReader.equals(state_query, "__never__") {
                            QcEmptyState(title: "No products yet", subtitle: "Active listings appear here.", icon: "tray", actionTitle: "Clear search", disabled: false) {
                                triggerAction("clearFilters")
                            }
                        }
                    } else if QcRowProjector.matching(ds_products_rows, query: state_query).isEmpty {
                        QcEmptyState(title: "No results", subtitle: "Try a different search.", icon: "magnifyingglass")
                    } else {
                        QcItemTemplateCardList(
                            title: "Active products",
                            rows: QcRowProjector.matching(ds_products_rows, query: state_query).map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "NAME"),
                                    subtitle: "Sku: \(QcRowProjector.string(row, key: "SKU"))",
                                    description: "",
                                    badge: QcRowProjector.string(row, key: "STATUS"),
                                    trailing: "",
                                    image: QcRowProjector.string(row, key: "PHOTO"),
                                    accent: "neutral"
                                )
                            },
                            accent: "neutral",
                            onSelect: { selected in
                                let item = ds_products_rows.first(where: { $0.id == selected.id })
                                Task { await executeActionById("openPrice", item: item) }
                            }
                        )
                    }
                    QcActionGroup(items: [
                        QcActionItem(id: "openPhoto", title: "Photo", style: "secondary", disabled: false, busy: busyActionIds.contains("openPhoto")) { triggerAction("openPhoto") }
                    ])
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .safeAreaInset(edge: .bottom) {
            QcStickyActionBar(items: [
                QcActionItem(id: "openStock", title: "Update stock", style: "secondary", disabled: false, busy: busyActionIds.contains("openStock")) { triggerAction("openStock") },
                QcActionItem(id: "openPrice", title: "Update price", style: "secondary", disabled: false, busy: busyActionIds.contains("openPrice")) { triggerAction("openPrice") }
            ])
        }
        .navigationTitle("Seller products")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "SellerProducts" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
        .sheet(isPresented: Binding(
            get: { activeSheetId == "stockSheet" },
            set: { if !$0 && activeSheetId == "stockSheet" { activeSheetId = nil } }
        )) {
            sheetContent_stockSheet()
        }
        .sheet(isPresented: Binding(
            get: { activeSheetId == "priceSheet" },
            set: { if !$0 && activeSheetId == "priceSheet" { activeSheetId = nil } }
        )) {
            sheetContent_priceSheet()
        }
        .sheet(isPresented: Binding(
            get: { activeSheetId == "photoSheet" },
            set: { if !$0 && activeSheetId == "photoSheet" { activeSheetId = nil } }
        )) {
            sheetContent_photoSheet()
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_products()
    }

    @MainActor
    private func loadDataSource_products() async {
        let token = UUID()
        ds_products_token = token
        ds_products_loading = true
        ds_products_error = nil
        let path = "/api/product-catalog-module/products/get-active-by-seller?productSellerId=\((session.screenClaim("SELLER_ID")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        let cacheKey = QcScreenDraft.storageKey([session.screenClaim("sub"), session.email, session.permissionGroup, "ProductCatalogModule", "SellerProducts", "products", routeSignature, path])
        if let cached = QcOfflineOutboxStore.shared.loadCachedData(key: cacheKey) {
            ds_products_record = QcRecordReader.decodeObject(cached)
            ds_products_rows = GatewayRows.decode(cached).rows
        }
        do {
            let data = try await session.pathData(path)
            guard ds_products_token == token else { return }
            QcOfflineOutboxStore.shared.saveCachedData(data, key: cacheKey)
            ds_products_record = QcRecordReader.decodeObject(data)
            ds_products_rows = GatewayRows.decode(data).rows
            ds_products_loading = false
        } catch {
            guard ds_products_token == token else { return }
            if PortalErrors.isNotFound(error) {
                ds_products_record = [:]
                ds_products_rows = []
                ds_products_loading = false
                return
            }
            if ds_products_record.isEmpty && ds_products_rows.isEmpty {
                ds_products_error = PortalErrors.record(error)
            }
            ds_products_loading = false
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
        case "openStock":
            sheet_stockSheet_error = nil
            sheet_stockSheet_fieldErrors = [:]
            activeSheetId = "stockSheet"
        case "openPrice":
            sheet_priceSheet_error = nil
            sheet_priceSheet_fieldErrors = [:]
            activeSheetId = "priceSheet"
        case "saveStock":
            guard await QcApprovalPrompt.confirm(title: "Save stock", message: "Update stock for this variant?", accept: "Confirm", cancel: "Cancel") else { return }
            var writeSucceeded = false
            let path = "/api/product-catalog-module/product-variants/update-stock/\((QcRecordReader.stringValue(ds_products_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            var body: [String: Any] = [:]
            do {
                body["productVariantStockQuantity"] = try QcMediaStore.jsonValue(((state_stock) as Any? ?? NSNull()))
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "SellerProducts"])
                await loadDataSource_products()
                toast.show("Save stock completed.")
            }
        case "savePrice":
            guard await QcApprovalPrompt.confirm(title: "Save price", message: "Update price for this variant?", accept: "Confirm", cancel: "Cancel") else { return }
            var writeSucceeded = false
            let path = "/api/product-catalog-module/product-variants/update-price/\((QcRecordReader.stringValue(ds_products_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            var body: [String: Any] = [:]
            do {
                body["productVariantPrice"] = try QcMediaStore.jsonValue(((state_price) as Any? ?? NSNull()))
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "SellerProducts"])
                await loadDataSource_products()
                toast.show("Save price completed.")
            }
        case "clearFilters":
            state_query = ""
        case "openPhoto":
            sheet_photoSheet_error = nil
            sheet_photoSheet_fieldErrors = [:]
            activeSheetId = "photoSheet"
        case "uploadListingPhoto":
            toast.show("Action unavailable. No matching API operation.")
        case "saveListingPhoto":
            toast.show("Action unavailable. No matching API operation.")
        default:
            break
        }
    }

    @ViewBuilder
    private func sheetContent_stockSheet() -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let err = sheet_stockSheet_error, !err.isEmpty {
                        QcSheetFormErrorBanner(message: err)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Stock quantity").font(.subheadline.weight(.semibold))
                            if true { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Stock quantity", text: $state_stock)
                            .keyboardType(.decimalPad)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_stockSheet_fieldErrors["stockField"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Save stock").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Save stock", text: $form_stockSheet_stockSave)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_stockSheet_fieldErrors["stockSave"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                }
                .padding(ShellMetrics.screenPadding)
            }
            .navigationTitle("Update stock")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { activeSheetId = nil }
                        .disabled(sheet_stockSheet_submitting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { activeSheetId = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func canSubmitSheet_stockSheet() -> Bool {
        if (true) && (true) && state_stock.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return false }
        return true
    }

    @ViewBuilder
    private func sheetContent_priceSheet() -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let err = sheet_priceSheet_error, !err.isEmpty {
                        QcSheetFormErrorBanner(message: err)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Price").font(.subheadline.weight(.semibold))
                            if true { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Price", text: $state_price)
                            .keyboardType(.decimalPad)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_priceSheet_fieldErrors["priceField"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Save price").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Save price", text: $form_priceSheet_priceSave)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_priceSheet_fieldErrors["priceSave"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                }
                .padding(ShellMetrics.screenPadding)
            }
            .navigationTitle("Update price")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { activeSheetId = nil }
                        .disabled(sheet_priceSheet_submitting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { activeSheetId = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func canSubmitSheet_priceSheet() -> Bool {
        if (true) && (true) && state_price.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return false }
        return true
    }

    @ViewBuilder
    private func sheetContent_photoSheet() -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let err = sheet_photoSheet_error, !err.isEmpty {
                        QcSheetFormErrorBanner(message: err)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Take listing photo").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Take listing photo", text: $state_listingPhoto)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_photoSheet_fieldErrors["listingCam"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Or pick from gallery").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Or pick from gallery", text: $form_photoSheet_listingAttach)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_photoSheet_fieldErrors["listingAttach"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Save photo").font(.subheadline.weight(.semibold))
                            if false { Text("*").font(.subheadline.weight(.bold)).foregroundStyle(.red) }
                        }
                        TextField("Save photo", text: $form_photoSheet_photoSave)
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if let fieldErr = sheet_photoSheet_fieldErrors["photoSave"] {
                            Text(fieldErr).font(.caption).foregroundStyle(.red)
                        }
                    }
                }
                .padding(ShellMetrics.screenPadding)
            }
            .navigationTitle("Listing photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { activeSheetId = nil }
                        .disabled(sheet_photoSheet_submitting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { activeSheetId = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func canSubmitSheet_photoSheet() -> Bool {
        return true
    }
}
