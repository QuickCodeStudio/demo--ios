import SwiftUI
import QuickCodeHTTP
import OrderManagementModuleClient

/// Analysis detail. Buttons come from screens[].ctas.
struct OrderManagementModuleOrderView: View {
    let keys: [String]
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @State private var row: GatewayRow?
    @State private var loading = true
    @State private var failure: String?
    @State private var confirmAction0 = false
    @State private var related0: [GatewayRow] = []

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
                            PortalRelatedSection(title: "Items", rows: related0, linksRows: false) { _ in EmptyView() }
                            PortalDetailActionBar(
                                items: [
                                    .init(id: "CANCEL_ORDER", title: "Cancel order", destructive: true, perform: { confirmAction0 = true })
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
        .navigationTitle("Order")
        .navigationBarTitleDisplayMode(.inline)
        .portalShellChrome()
        .alert("Cancel order?", isPresented: $confirmAction0) {
            Button("Cancel order", role: .destructive) { Task { await runAction0() } }
            Button("Keep", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
        .task { await load() }
    }

    private func load() async {
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.OrdersGetByOrderNumber(path: .init(orderOrderNumber: keys[0]))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            let loaded = GatewayRow(
                    id: String(describing: item.id),
                    recordId: item.id.map { Int($0) },
                    keys: [],
                    title: item.totalAmount.map { PortalNumber.decimal($0) } ?? "",
                    subtitle: item.status.map { String($0.value1.rawValue) } ?? "",
                    image: nil,
                    fields: [
                    PortalValue(id: "id", label: "Id", text: item.id.map { PortalNumber.integer($0) } ?? "", kind: .integer, quiet: true),
                    PortalValue(id: "status", label: "Status", text: item.status.map { String($0.value1.rawValue) } ?? "", kind: .text),
                    PortalValue(id: "totalAmount", label: "Total Amount", text: item.totalAmount.map { PortalNumber.decimal($0) } ?? "", kind: .decimal)
                    ]
                )
            row = await PortalRefEnricher.enrich(loaded, module: "order-management-module", session: session)
            do {
                let relatedOutput = try await client.OrderItemsGetByOrderId(path: .init(orderItemOrderId: Int32(keys[0]) ?? 0), query: .init(pageNumber: Int32(1), pageSize: Int32(ShellMetrics.listPageSize)))
                if case .ok(let relatedOk) = relatedOutput {
                    let relatedItems = try relatedOk.body.json
                    related0 = relatedItems.map { item in
                        GatewayRow(
                    id: String(describing: item.id),
                    recordId: item.id.map { Int($0) },
                    keys: [],
                    title: item.productName ?? "",
                    subtitle: item.unitPrice.map { PortalNumber.decimal($0) } ?? "",
                    image: nil,
                    fields: [
                    PortalValue(id: "id", label: "Id", text: item.id.map { PortalNumber.integer($0) } ?? "", kind: .integer, quiet: true),
                    PortalValue(id: "productName", label: "Product Name", text: item.productName ?? "", kind: .text),
                    PortalValue(id: "sku", label: "Sku", text: item.sku ?? "", kind: .text),
                    PortalValue(id: "quantity", label: "Quantity", text: item.quantity.map { PortalNumber.integer($0) } ?? "", kind: .integer),
                    PortalValue(id: "unitPrice", label: "Unit Price", text: item.unitPrice.map { PortalNumber.decimal($0) } ?? "", kind: .decimal),
                    PortalValue(id: "totalPrice", label: "Total Price", text: item.totalPrice.map { PortalNumber.decimal($0) } ?? "", kind: .decimal)
                    ]
                )
                    }
                    related0 = await PortalRefEnricher.enrich(related0, module: "order-management-module", session: session)
                }
            } catch {
                related0 = []
            }
            loading = false
        } catch {
            failure = PortalErrors.record(error)
            loading = false
        }
    }
    private func runAction0() async {
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.OrdersCancelOrder(path: .init(orderId: Int32(keys[0]) ?? 0), body: .json(.init(value1: .init())))
            guard case .ok = output else { throw APIFailure.from(status: 0) }
            toast.show("Cancel order done")
            await load()
        } catch {
            failure = PortalErrors.record(error)
        }
    }
}