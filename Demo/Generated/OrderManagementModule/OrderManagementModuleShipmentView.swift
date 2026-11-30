import SwiftUI
import QuickCodeHTTP
import OrderManagementModuleClient

/// Analysis detail. Buttons come from screens[].ctas.
struct OrderManagementModuleShipmentView: View {
    let keys: [String]
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @State private var row: GatewayRow?
    @State private var loading = true
    @State private var failure: String?
    @State private var confirmAction0 = false
    @State private var confirmAction1 = false
    @State private var scanAction0 = false
    @State private var shipmentTrackingNumber = ""

    var body: some View {
        Group {
            if loading, row == nil, failure == nil {
                LoadingState()
            } else if let failure, row == nil {
                ErrorState(message: failure, retry: { Task { await load() } })
            } else if let row {
                ScreenCanvas {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 28) {
                            PortalRecordHeader(title: row.title, subtitle: row.subtitle, image: row.image)
                            PortalValueList(values: row.fields)

                            TextField("shipment Tracking Number", text: $shipmentTrackingNumber)
                            PortalDetailActionBar(
                                items: [
                                    .init(id: "MARK_AS_SHIPPED", title: "Mark as shipped", perform: { scanAction0 = true }),
                                    .init(id: "MARK_AS_DELIVERED", title: "Mark as delivered", perform: { confirmAction1 = true })
                                ],
                                busy: false
                            )
                        }
                        .padding(.vertical, ShellMetrics.screenPadding)
                        .padding(.horizontal, ShellMetrics.screenPadding)
                        .padding(.bottom, 28)
                    }
                }
            }
        }
        .navigationTitle("Shipment")
        .navigationBarTitleDisplayMode(.inline)
        .portalShellChrome()
        .alert("Mark as shipped?", isPresented: $confirmAction0) {
            Button("Mark as shipped") { Task { await runAction0() } }
            Button("Keep", role: .cancel) {}
        } message: {
            Text("Please confirm before continuing.")
        }
        .alert("Mark as delivered?", isPresented: $confirmAction1) {
            Button("Mark as delivered") { Task { await runAction1() } }
            Button("Keep", role: .cancel) {}
        } message: {
            Text("Please confirm before continuing.")
        }
        .sheet(isPresented: $scanAction0) {
            CodeScanSheet { code in
                scanAction0 = false
                confirmAction0 = true
            }
        }
        .task { await load() }
    }

    private func load() async {
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.ShipmentsGetByOrderId(path: .init(shipmentOrderId: Int32(keys[0]) ?? 0), query: .init(pageNumber: Int32(1), pageSize: Int32(ShellMetrics.listPageSize)))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            guard let item = (try ok.body.json).first else { row = nil; loading = false; return }
            let loaded = GatewayRow(
                    id: String(describing: item.id),
                    recordId: item.id.map { Int($0) },
                    keys: [],
                    title: item.trackingNumber ?? "",
                    subtitle: item.status.map { String($0.value1.rawValue) } ?? "",
                    image: nil,
                    fields: [
                    PortalValue(id: "id", label: "Id", text: item.id.map { PortalNumber.integer($0) } ?? "", kind: .integer, quiet: true),
                    PortalValue(id: "trackingNumber", label: "Tracking Number", text: item.trackingNumber ?? "", kind: .text),
                    PortalValue(id: "status", label: "Status", text: item.status.map { String($0.value1.rawValue) } ?? "", kind: .text),
                    PortalValue(id: "shippedDate", label: "Shipped Date", text: item.shippedDate.map { $0.formatted(date: .abbreviated, time: .shortened) } ?? "", kind: .date)
                    ]
                )
            row = await PortalRefEnricher.enrich(loaded, module: "order-management-module", session: session)

            loading = false
        } catch {
            failure = PortalErrors.record(error)
            loading = false
        }
    }
    private func runAction0() async {
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.ShipmentsMarkAsShipped(path: .init(shipmentId: Int32(keys[0]) ?? 0), body: .json(.init(value1: .init(
                shipmentTrackingNumber: shipmentTrackingNumber
            ))))
            guard case .ok = output else { throw APIFailure.from(status: 0) }
            toast.show("Mark as shipped done")
            await load()
        } catch {
            failure = PortalErrors.record(error)
        }
    }

    private func runAction1() async {
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.ShipmentsMarkAsDelivered(path: .init(shipmentId: Int32(keys[0]) ?? 0), body: .json(.init(value1: .init())))
            guard case .ok = output else { throw APIFailure.from(status: 0) }
            toast.show("Mark as delivered done")
            await load()
        } catch {
            failure = PortalErrors.record(error)
        }
    }
}