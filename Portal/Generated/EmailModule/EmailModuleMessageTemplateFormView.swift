import SwiftUI
import QuickCodeHTTP
import EmailModuleClient

struct EmailModuleMessageTemplateFormView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    var keys: [String] = []
    @State private var loaded = false
    @State private var name = ""
    @State private var subject = ""
    @State private var content = ""
    @State private var field_type = "Otp"
    @State private var defaultLanguage = ""
    @State private var parameters = ""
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
                    FieldLabel(label: "subject") { TextField("subject", text: $subject) }
                    LongTextField(label: "content", text: $content)
                    SelectField(label: "type", options: [(id: "Otp", name: "Otp"), (id: "Info", name: "Info"), (id: "Campaign", name: "Campaign")], selection: $field_type)
                    FieldLabel(label: "default Language") { TextField("default Language", text: $defaultLanguage) }
                    FieldLabel(label: "parameters") { TextField("parameters", text: $parameters) }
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
        .navigationTitle(keys.isEmpty ? "Message Templates" : "Edit")
        .task { await loadExisting() }
    }

    private func save() async {
        busy = true
        failure = nil
        do {
            if keys.isEmpty {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.MessageTemplatesInsert(body: .json(.init(value1: .init(
                name: name,
                subject: subject,
                content: content,
                _type: .init(value1: { switch field_type {
case "Otp": .Otp
case "Info": .Info
case "Campaign": .Campaign
default: .Otp
} }()),
                defaultLanguage: defaultLanguage,
                parameters: parameters
            ))))
            guard case .created = output else { throw APIFailure.from(status: 0) }
            } else {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.MessageTemplatesUpdate(path: .init(name: (keys.indices.contains(0) ? keys[0] : "")), body: .json(.init(value1: .init(
                name: (keys.indices.contains(0) ? keys[0] : ""),
                subject: subject,
                content: content,
                _type: .init(value1: { switch field_type {
case "Otp": .Otp
case "Info": .Info
case "Campaign": .Campaign
default: .Otp
} }()),
                defaultLanguage: defaultLanguage,
                parameters: parameters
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
            let output = try await client.MessageTemplatesGetItem(path: .init(name: (keys.indices.contains(0) ? keys[0] : "")))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            name = item.name ?? ""
            subject = item.subject ?? ""
            content = item.content ?? ""
            field_type = item._type.map { String($0.value1.rawValue) } ?? "Otp"
            defaultLanguage = item.defaultLanguage ?? ""
            parameters = item.parameters ?? ""
        } catch {
            failure = PortalErrors.record(error)
        }
        loaded = true
    }}