import SwiftUI
import QuickCodeHTTP
import EmailModuleClient

struct EmailModuleSenderFormView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    var keys: [String] = []
    @State private var loaded = false
    @State private var name = ""
    @State private var emailAddress = ""
    @State private var providerType = "Ses"
    @State private var credentialProfile = ""
    @State private var isActive = false
    @State private var priority = ""
    @State private var dailyLimit = ""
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
                    FieldLabel(label: "email Address") { TextField("email Address", text: $emailAddress) }
                    SelectField(label: "provider Type", options: [(id: "Ses", name: "Ses"), (id: "Smtp", name: "Smtp"), (id: "Sendgrid", name: "Sendgrid"), (id: "CustomHttp", name: "Custom Http")], selection: $providerType)
                    FieldLabel(label: "credential Profile") { TextField("credential Profile", text: $credentialProfile) }
                    SwitchField(label: "is Active", isOn: $isActive)
                    NumberField(label: "priority", text: $priority)
                    NumberField(label: "daily Limit", text: $dailyLimit)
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
        .navigationTitle(keys.isEmpty ? "Senders" : "Edit")
        .task { await loadExisting() }
    }

    private func save() async {
        busy = true
        failure = nil
        do {
            if keys.isEmpty {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.SendersInsert(body: .json(.init(value1: .init(
                id: 0,
                name: name,
                emailAddress: emailAddress,
                providerType: .init(value1: { switch providerType {
case "Ses": .Ses
case "Smtp": .Smtp
case "Sendgrid": .Sendgrid
case "CustomHttp": .CustomHttp
default: .Ses
} }()),
                credentialProfile: credentialProfile,
                isActive: isActive,
                priority: Int32(priority) ?? 0,
                dailyLimit: Int32(dailyLimit) ?? 0
            ))))
            guard case .created = output else { throw APIFailure.from(status: 0) }
            } else {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.SendersUpdate(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0), body: .json(.init(value1: .init(
                id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0,
                name: name,
                emailAddress: emailAddress,
                providerType: .init(value1: { switch providerType {
case "Ses": .Ses
case "Smtp": .Smtp
case "Sendgrid": .Sendgrid
case "CustomHttp": .CustomHttp
default: .Ses
} }()),
                credentialProfile: credentialProfile,
                isActive: isActive,
                priority: Int32(priority) ?? 0,
                dailyLimit: Int32(dailyLimit) ?? 0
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
            let output = try await client.SendersGetItem(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            name = item.name ?? ""
            emailAddress = item.emailAddress ?? ""
            providerType = item.providerType.map { String($0.value1.rawValue) } ?? "Ses"
            credentialProfile = item.credentialProfile ?? ""
            isActive = item.isActive ?? false
            priority = item.priority.map { PortalNumber.integer($0) } ?? ""
            dailyLimit = item.dailyLimit.map { PortalNumber.integer($0) } ?? ""
        } catch {
            failure = PortalErrors.record(error)
        }
        loaded = true
    }}