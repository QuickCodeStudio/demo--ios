import SwiftUI
import QuickCodeHTTP
import PricingEngineModuleClient

/// Analysis detail. Buttons come from screens[].ctas.
struct PricingEngineModuleSellerCommissionView: View {
    let keys: [String]
    @Environment(SessionStore.self) private var session
    @State private var row: GatewayRow?
    @State private var loading = true
    @State private var failure: String?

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

                        }
                        .padding(.vertical, ShellMetrics.screenPadding)
                        .padding(.horizontal, ShellMetrics.screenPadding)
                        .padding(.bottom, 28)
                    }
                }
            }
        }
        .navigationTitle("Seller commission")
        .navigationBarTitleDisplayMode(.inline)
        .portalShellChrome()

        .task { await load() }
    }

    private func load() async {
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.SellerCommissionAssignmentsGetBySellerId(query: .init(sellerId: Double(keys[0]) ?? 0))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            let loaded = GatewayRow(
                    id: UUID().uuidString,
                    recordId: nil,
                    keys: [],
                    title: item.effectiveDate.formatted(date: .abbreviated, time: .shortened),
                    subtitle: "",
                    image: nil,
                    fields: [
                    PortalValue(id: "commissionModelId", label: "Commission Model Id", text: PortalNumber.integer(item.commissionModelId), kind: .integer, quiet: true),
                    PortalValue(id: "effectiveDate", label: "Effective Date", text: item.effectiveDate.formatted(date: .abbreviated, time: .shortened), kind: .date)
                    ]
                )
            row = await PortalRefEnricher.enrich(loaded, module: "pricing-engine-module", session: session)

            loading = false
        } catch {
            failure = PortalErrors.record(error)
            loading = false
        }
    }
}