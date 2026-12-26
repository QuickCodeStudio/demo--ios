import SwiftUI
import QuickCodeHTTP
import EmailModuleClient

struct EmailModuleCampaignFormView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    var keys: [String] = []
    @State private var loaded = false
    @State private var name = ""
    @State private var description = ""
    @State private var startDate = Date()
    @State private var endDate = Date()
    @State private var isActive = false
    @State private var priority = ""
    @State private var templateName = ""
    @State private var busy = false
    @State private var failure: String?

    private var ready: Bool { true }

    var body: some View {
                Group {
            if !keys.isEmpty, !loaded {
                LoadingState()
            } else {ScreenCanvas {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    FieldLabel(label: "name") { TextField("name", text: $name) }
                    FieldLabel(label: "description") { TextField("description", text: $description) }
                    DateField(label: "start Date", date: $startDate)
                    DateField(label: "end Date", date: $endDate)
                    SwitchField(label: "is Active", isOn: $isActive)
                    NumberField(label: "priority", text: $priority)
                    PortalForeignKeyField(label: "template Name", module: "email-module", model: "message-templates", text: $templateName)
                    if let failure {
                        Text(failure).foregroundStyle(.red)
                    }
                    PrimaryButton(title: busy ? "Saving…" : "Save") { Task { await save() } }
                        .disabled(busy || !ready)
                }
                .padding(ShellMetrics.screenPadding)
            }
        }
            }
        }
        .navigationTitle(keys.isEmpty ? "Campaigns" : "Edit")
        .task { await loadExisting() }
    }

    private func save() async {
        busy = true
        failure = nil
        do {
            if keys.isEmpty {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.CampaignsInsert(body: .json(.init(value1: .init(
                id: 0,
                name: name,
                description: description,
                startDate: startDate,
                endDate: endDate,
                isActive: isActive,
                priority: Int32(priority) ?? 0,
                templateName: templateName
            ))))
            guard case .created = output else { throw APIFailure.from(status: 0) }
            } else {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.CampaignsUpdate(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0), body: .json(.init(value1: .init(
                id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0,
                name: name,
                description: description,
                startDate: startDate,
                endDate: endDate,
                isActive: isActive,
                priority: Int32(priority) ?? 0,
                templateName: templateName
            ))))
            guard case .ok = output else { throw APIFailure.from(status: 0) }
            }
            toast.show("Saved")
            dismiss()
        } catch {
            failure = PortalErrors.record(error)
        }
        busy = false
    }

    private func loadExisting() async {
        guard !keys.isEmpty, !loaded else {
            loaded = true
            return
        }
        do {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.CampaignsGetItem(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            name = item.name ?? ""
            description = item.description ?? ""
            startDate = item.startDate ?? Date()
            endDate = item.endDate ?? Date()
            isActive = item.isActive ?? false
            priority = item.priority.map { PortalNumber.integer($0) } ?? ""
            templateName = item.templateName ?? ""
        } catch {
            failure = PortalErrors.record(error)
        }
        loaded = true
    }}