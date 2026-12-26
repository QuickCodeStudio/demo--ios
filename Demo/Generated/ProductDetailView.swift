import SwiftUI
import UIKit

/// Generated from Screen JSON (ProductDetail). Do not hand-edit.
struct ProductDetailView: View {
    let sku: String

    init(sku: String = "") {
        self.sku = sku
    }

    init(keys: [String]) {
        self.sku = keys.indices.contains(0) ? keys[0] : ""
    }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_product_record: [String: Any] = [:]
    @State private var ds_product_rows: [GatewayRow] = []
    @State private var ds_product_loading: Bool = false
    @State private var ds_product_error: String? = nil
    @State private var ds_product_token: UUID = UUID()
    @State private var ds_variants_record: [String: Any] = [:]
    @State private var ds_variants_rows: [GatewayRow] = []
    @State private var ds_variants_loading: Bool = false
    @State private var ds_variants_error: String? = nil
    @State private var ds_variants_token: UUID = UUID()
    @State private var sharePayload: QcSharePayload?
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { String(describing: sku) }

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
                    if ds_product_loading && ds_product_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: true, errorMessage: nil, emptyMessage: "", onRetry: { Task { await loadDataSource_product() } })
                    } else if let err = ds_product_error, ds_product_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: false, errorMessage: err, emptyMessage: "", onRetry: { Task { await loadDataSource_product() } })
                    } else {
                        QcSummaryCard(title: QcRecordReader.stringValue(ds_product_record, key: "name"), subtitle: QcRecordReader.stringValue(ds_product_record, key: "sku"), badge: QcRecordReader.stringValue(ds_product_record, key: "status"), accent: "info")
                    }
                    QcActionGroup(items: [
                        QcActionItem(id: "shareProduct", title: "Share", style: "secondary", disabled: false, busy: busyActionIds.contains("shareProduct")) { triggerAction("shareProduct") },
                        QcActionItem(id: "copySku", title: "Copy SKU", style: "secondary", disabled: false, busy: busyActionIds.contains("copySku")) { triggerAction("copySku") }
                    ])
                    if horizontalSizeClass == .regular {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .top), count: 2), alignment: .leading, spacing: 16) {
                            QcEntityCard(title: "Seller", value: QcRecordReader.stringValue(ds_product_record, key: "sellerId"), accent: "neutral")
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 16) {
                            QcEntityCard(title: "Seller", value: QcRecordReader.stringValue(ds_product_record, key: "sellerId"), accent: "neutral")
                        }
                    }
                    if ds_product_loading && ds_product_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: true, errorMessage: nil, emptyMessage: "", onRetry: { Task { await loadDataSource_product() } })
                    } else if let err = ds_product_error, ds_product_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: false, errorMessage: err, emptyMessage: "", onRetry: { Task { await loadDataSource_product() } })
                    } else {
                        PortalValueList(values: [
                            PortalValue(id: "name", label: "Name", text: QcRecordReader.stringValue(ds_product_record, key: "name"), kind: .text),
                            PortalValue(id: "sku", label: "Sku", text: QcRecordReader.stringValue(ds_product_record, key: "sku"), kind: .text),
                            PortalValue(id: "status", label: "Status", text: QcRecordReader.stringValue(ds_product_record, key: "status"), kind: .text),
                            PortalValue(id: "sellerId", label: "Seller Id", text: QcRecordReader.stringValue(ds_product_record, key: "sellerId"), kind: .text),
                            PortalValue(id: "description", label: "Description", text: QcRecordReader.stringValue(ds_product_record, key: "description"), kind: .text)
                        ])
                    }
                    if ds_variants_loading && ds_variants_rows.isEmpty {
                        QcSectionStateCard(title: "Active variants", isLoading: true, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_variants() } })
                    } else if let err = ds_variants_error, ds_variants_rows.isEmpty {
                        QcSectionStateCard(title: "Active variants", isLoading: false, errorMessage: err, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_variants() } })
                    } else if ds_variants_rows.isEmpty {
                        QcSectionStateCard(title: "Active variants", isLoading: false, errorMessage: nil, emptyMessage: "No records found.", onRetry: { Task { await loadDataSource_variants() } })
                    } else {
                        QcItemTemplateCardList(
                            title: "Active variants",
                            rows: ds_variants_rows.map { row in
                                QcTemplatedRow(
                                    id: row.id,
                                    title: QcRowProjector.string(row, key: "SKU"),
                                    subtitle: "Stock quantity: \(QcRowProjector.string(row, key: "STOCK_QUANTITY"))",
                                    description: "",
                                    badge: "",
                                    trailing: QcRowProjector.format(QcRowProjector.string(row, key: "PRICE"), format: "number", currency: ""),
                                    image: QcRowProjector.string(row, key: "PHOTO"),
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
        .safeAreaInset(edge: .bottom) {
            QcStickyActionBar(items: [
                QcActionItem(id: "checkout", title: "Buy now", style: "secondary", disabled: false, busy: busyActionIds.contains("checkout")) { triggerAction("checkout") }
            ])
        }
        .navigationTitle("Product")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .sheet(item: $sharePayload) { payload in QcShareSheet(text: payload.text) }
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "ProductDetail" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        // Dependent sources bind to a parent record; load in dependency order.
        await loadDataSource_product()
        await loadDataSource_variants()
    }

    @MainActor
    private func loadDataSource_product() async {
        let token = UUID()
        ds_product_token = token
        ds_product_loading = true
        ds_product_error = nil
        let path = "/api/product-catalog-module/products/get-by-sku?productSku=\((sku).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        let cacheKey = QcScreenDraft.storageKey([session.screenClaim("sub"), session.email, session.permissionGroup, "ProductCatalogModule", "ProductDetail", "product", routeSignature, path])
        if let cached = QcOfflineOutboxStore.shared.loadCachedData(key: cacheKey) {
            ds_product_record = QcRecordReader.decodeObject(cached)
            ds_product_rows = GatewayRows.decode(cached).rows
        }
        do {
            let data = try await session.pathData(path)
            guard ds_product_token == token else { return }
            QcOfflineOutboxStore.shared.saveCachedData(data, key: cacheKey)
            ds_product_record = QcRecordReader.decodeObject(data)
            ds_product_rows = GatewayRows.decode(data).rows
            ds_product_loading = false
        } catch {
            guard ds_product_token == token else { return }
            if ds_product_record.isEmpty && ds_product_rows.isEmpty {
                ds_product_error = PortalErrors.record(error)
            }
            ds_product_loading = false
        }
    }

    @MainActor
    private func loadDataSource_variants() async {
        let token = UUID()
        ds_variants_token = token
        ds_variants_loading = true
        ds_variants_error = nil
        let path = "/api/product-catalog-module/product-variants/get-active-by-product-id?productVariantProductId=\((QcRecordReader.stringValue(ds_product_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_variants_token == token else { return }
            ds_variants_record = QcRecordReader.decodeObject(data)
            ds_variants_rows = GatewayRows.decode(data).rows
            ds_variants_loading = false
        } catch {
            guard ds_variants_token == token else { return }
            ds_variants_error = PortalErrors.record(error)
            ds_variants_loading = false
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
        case "shareProduct":
            let text = QcRecordReader.stringValue(ds_product_record, key: "name")
            guard !text.isEmpty else { toast.show("Nothing to share."); return }
            sharePayload = QcSharePayload(text: text)
        case "copySku":
            UIPasteboard.general.string = QcRecordReader.stringValue(ds_product_record, key: "sku")
            toast.show("Copied to clipboard.")
        case "checkout":
            navDestination = QcScreenRoute(name: "CheckoutShipping", keys: [(item.map { QcRowProjector.string($0, key: "price") } ?? QcRecordReader.stringValue(ds_variants_record, key: "price")), (item.map { QcRowProjector.string($0, key: "sellerId") } ?? QcRecordReader.stringValue(ds_product_record, key: "sellerId")), (item.map { QcRowProjector.string($0, key: "sku") } ?? QcRecordReader.stringValue(ds_variants_record, key: "sku"))])
        default:
            break
        }
    }
}
