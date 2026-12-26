import SwiftUI
import QuickCodeHTTP
import EmailModuleClient

struct EmailModuleMessageTemplateTranslationFormView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    var keys: [String] = []
    @State private var loaded = false
    @State private var templateName = ""
    @State private var language = ""
    @State private var subject = ""
    @State private var content = ""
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
                    PortalForeignKeyField(label: "template Name", module: "email-module", model: "message-templates", text: $templateName)
                    FieldLabel(label: "language") { TextField("language", text: $language) }
                    FieldLabel(label: "subject") { TextField("subject", text: $subject) }
                    LongTextField(label: "content", text: $content)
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
        .navigationTitle(keys.isEmpty ? "Message Template Translations" : "Edit")
        .task { await loadExisting() }
    }

    private func save() async {
        busy = true
        failure = nil
        do {
            if keys.isEmpty {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.MessageTemplateTranslationsInsert(body: .json(.init(value1: .init(
                id: 0,
                templateName: templateName,
                language: language,
                subject: subject,
                content: content
            ))))
            guard case .created = output else { throw APIFailure.from(status: 0) }
            } else {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.MessageTemplateTranslationsUpdate(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0), body: .json(.init(value1: .init(
                id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0,
                templateName: templateName,
                language: language,
                subject: subject,
                content: content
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
            let output = try await client.MessageTemplateTranslationsGetItem(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            templateName = item.templateName ?? ""
            language = item.language ?? ""
            subject = item.subject ?? ""
            content = item.content ?? ""
        } catch {
            failure = PortalErrors.record(error)
        }
        loaded = true
    }}