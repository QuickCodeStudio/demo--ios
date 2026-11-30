import SwiftUI
import QuickCodeHTTP
import PricingEngineModuleClient

/// Analysis detail. Buttons come from screens[].ctas.
struct PricingEngineModuleCommissionRulesView: View {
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
        .navigationTitle("Commission rules")
        .navigationBarTitleDisplayMode(.inline)
        .portalShellChrome()

        .task { await load() }
    }

    private func load() async {
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.CommissionRulesGetActiveRulesByModel(query: .init(commissionModelId: Double(keys[0]) ?? 0, pageNumber: Double(1), pageSize: Double(ShellMetrics.listPageSize)))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            guard let item = (try ok.body.json).first else { row = nil; loading = false; return }
            let loaded = GatewayRow(
                    id: UUID().uuidString,
                    recordId: nil,
                    keys: [],
                    title: String(item.scope.rawValue),
                    subtitle: String(item.commissionType.rawValue),
                    image: nil,
                    fields: [
                    PortalValue(id: "id", label: "Id", text: PortalNumber.integer(item.id), kind: .integer, quiet: true),
                    PortalValue(id: "scope", label: "Scope", text: String(item.scope.rawValue), kind: .text),
                    PortalValue(id: "scopeId", label: "Scope Id", text: PortalNumber.integer(item.scopeId), kind: .integer, quiet: true),
                    PortalValue(id: "commissionType", label: "Commission Type", text: String(item.commissionType.rawValue), kind: .text)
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