import SwiftUI

/// Generated from Screen JSON (ShipmentDetail). Do not hand-edit.
struct ShipmentDetailView: View {
    let orderId: String

    init(orderId: String = "") {
        self.orderId = orderId
    }

    init(keys: [String]) {
        self.orderId = keys.indices.contains(0) ? keys[0] : ""
    }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var ds_shipment_record: [String: Any] = [:]
    @State private var ds_shipment_rows: [GatewayRow] = []
    @State private var ds_shipment_loading: Bool = false
    @State private var ds_shipment_error: String? = nil
    @State private var ds_shipment_token: UUID = UUID()
    @State private var state_deliveryCoord: String = "41.0082,28.9784"
    @State private var state_proofPhoto: String = ""
    @State private var state_signature: String = ""
    @State private var state_trackingCode: String = ""
    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil
    @State private var captureActionId: String? = nil
    @State private var captureResult: String? = nil
    @State private var showQrScanner: Bool = false
    @State private var qrScannerTitle: String = "QR Scanner"
    @State private var qrTargetStateKey: String = ""

    private var routeSignature: String { String(describing: orderId) }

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
                    if ds_shipment_loading && ds_shipment_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: true, errorMessage: nil, emptyMessage: "", onRetry: { Task { await loadDataSource_shipment() } })
                    } else if let err = ds_shipment_error, ds_shipment_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: false, errorMessage: err, emptyMessage: "", onRetry: { Task { await loadDataSource_shipment() } })
                    } else {
                        QcSummaryCard(title: QcRecordReader.stringValue(ds_shipment_record, key: "trackingNumber"), subtitle: QcRecordReader.stringValue(ds_shipment_record, key: "shippedDate"), badge: QcRecordReader.stringValue(ds_shipment_record, key: "status"), accent: "info")
                    }
                    if ds_shipment_loading && ds_shipment_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: true, errorMessage: nil, emptyMessage: "", onRetry: { Task { await loadDataSource_shipment() } })
                    } else if let err = ds_shipment_error, ds_shipment_record.isEmpty {
                        QcSectionStateCard(title: "", isLoading: false, errorMessage: err, emptyMessage: "", onRetry: { Task { await loadDataSource_shipment() } })
                    } else {
                        PortalValueList(values: [
                            PortalValue(id: "trackingNumber", label: "Tracking Number", text: QcRecordReader.stringValue(ds_shipment_record, key: "trackingNumber"), kind: .text),
                            PortalValue(id: "status", label: "Status", text: QcRecordReader.stringValue(ds_shipment_record, key: "status"), kind: .text),
                            PortalValue(id: "shippedDate", label: "Shipped Date", text: QcRecordReader.stringValue(ds_shipment_record, key: "shippedDate"), kind: .text),
                            PortalValue(id: "deliveredDate", label: "Delivered Date", text: QcRecordReader.stringValue(ds_shipment_record, key: "deliveredDate"), kind: .text)
                        ])
                    }
                    Button {
                        captureResult = nil
                        captureActionId = nil
                        qrScannerTitle = "Scan parcel tracking QR"
                        qrTargetStateKey = "trackingCode"
                        showQrScanner = true
                    } label: {
                        Label("Scan parcel tracking QR", systemImage: "qrcode.viewfinder")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(14)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    QcMapViewPanel(title: "Delivery map", selectedCoordinate: $state_deliveryCoord, pins: QcMapViewPanel.pins(from: ds_shipment_rows))
                    QcLocationPicker(value: $state_deliveryCoord, title: "Confirm drop-off location")
                    QcCameraCapture(value: $state_proofPhoto, title: "Capture delivery photo")
                    QcSignaturePad(value: $state_signature, title: "Recipient signature")
                    QcAttachmentPanel(title: "Delivery proof files", sources: ["camera", "gallery", "file"]) { fileName, base64Data, mimeType in
                        let path = "/api/order-management-module/shipments/mark-as-delivered/\((QcRecordReader.stringValue(ds_shipment_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
                        var body: [String: Any] = ["fileName": fileName, "mimeType": mimeType, "contentBase64": base64Data]
                        body["shipmentCoordinates"] = try QcMediaStore.jsonValue(((state_deliveryCoord) as Any? ?? NSNull()))
                        body["shipmentProofPhoto"] = try QcMediaStore.jsonValue(((state_proofPhoto) as Any? ?? NSNull()))
                        body["shipmentSignature"] = try QcMediaStore.jsonValue(((state_signature) as Any? ?? NSNull()))
                        _ = try await session.pathJSON(path, method: "PATCH", body: body)
                        NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "ShipmentDetail"])
                        toast.show("File uploaded: \(fileName)")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .safeAreaInset(edge: .bottom) {
            QcStickyActionBar(items: [
                QcActionItem(id: "markDelivered", title: "Mark as delivered", style: "secondary", disabled: !(!QcRecordReader.stringify((state_signature as Any?) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty), busy: busyActionIds.contains("markDelivered")) { triggerAction("markDelivered") },
                QcActionItem(id: "markShipped", title: "Mark as shipped", style: "primary", disabled: false, busy: busyActionIds.contains("markShipped")) { triggerAction("markShipped") }
            ])
        }
        .navigationTitle("Shipment")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "ShipmentDetail" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
        .sheet(isPresented: $showQrScanner, onDismiss: finishCapture) {
            QcQrScannerSheet(title: qrScannerTitle) { captureResult = $0 }
        }
    }

    private func loadAllDataSources() async {
        await loadDataSource_shipment()
    }

    @MainActor
    private func loadDataSource_shipment() async {
        let token = UUID()
        ds_shipment_token = token
        ds_shipment_loading = true
        ds_shipment_error = nil
        let path = "/api/order-management-module/shipments/get-by-order-id/\((orderId).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
        do {
            let data = try await session.pathData(path)
            guard ds_shipment_token == token else { return }
            ds_shipment_record = QcRecordReader.decodeObject(data)
            ds_shipment_rows = GatewayRows.decode(data).rows
            ds_shipment_loading = false
        } catch {
            guard ds_shipment_token == token else { return }
            ds_shipment_error = PortalErrors.record(error)
            ds_shipment_loading = false
        }
    }
    private func finishCapture() {
        let result = captureResult
        let action = captureActionId
        captureResult = nil
        captureActionId = nil
        switch action {
        default:
            guard let result, !result.isEmpty else { return }
            switch qrTargetStateKey {
            case "deliveryCoord": state_deliveryCoord = result
            case "proofPhoto": state_proofPhoto = result
            case "signature": state_signature = result
            case "trackingCode": state_trackingCode = result
            default: break
            }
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
        case "uploadProof":
            var writeSucceeded = false
            let path = "/api/order-management-module/shipments/mark-as-delivered/\((QcRecordReader.stringValue(ds_shipment_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            var body: [String: Any] = [:]
            do {
                body["shipmentCoordinates"] = try QcMediaStore.jsonValue(((state_deliveryCoord) as Any? ?? NSNull()))
                body["shipmentProofPhoto"] = try QcMediaStore.jsonValue(((state_proofPhoto) as Any? ?? NSNull()))
                body["shipmentSignature"] = try QcMediaStore.jsonValue(((state_signature) as Any? ?? NSNull()))
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "ShipmentDetail"])
            }
        case "markShipped":
            guard await QcApprovalPrompt.confirm(title: "Mark as shipped", message: "Mark shipment as shipped?", accept: "Confirm", cancel: "Cancel") else { return }
            var writeSucceeded = false
            let path = "/api/order-management-module/shipments/mark-as-shipped/\((QcRecordReader.stringValue(ds_shipment_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            var body: [String: Any] = [:]
            do {
                body["shipmentTrackingNumber"] = try QcMediaStore.jsonValue(((state_trackingCode) as Any? ?? NSNull()))
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "ShipmentDetail"])
                await loadDataSource_shipment()
            }
        case "markDelivered":
            guard !QcRecordReader.stringify((state_signature as Any?) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            guard await QcApprovalPrompt.confirm(title: "Mark as delivered", message: "Mark as delivered with photo and signature?", accept: "Confirm", cancel: "Cancel") else { return }
            guard !QcRecordReader.stringify((state_signature as Any?) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            var writeSucceeded = false
            let path = "/api/order-management-module/shipments/mark-as-delivered/\((QcRecordReader.stringValue(ds_shipment_record, key: "id")).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            var body: [String: Any] = [:]
            do {
                body["shipmentCoordinates"] = try QcMediaStore.jsonValue(((state_deliveryCoord) as Any? ?? NSNull()))
                body["shipmentProofPhoto"] = try QcMediaStore.jsonValue(((state_proofPhoto) as Any? ?? NSNull()))
                body["shipmentSignature"] = try QcMediaStore.jsonValue(((state_signature) as Any? ?? NSNull()))
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "ShipmentDetail"])
                await loadDataSource_shipment()
            }
        default:
            break
        }
    }
}
