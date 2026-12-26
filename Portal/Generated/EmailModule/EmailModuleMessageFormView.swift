import SwiftUI
import QuickCodeHTTP
import EmailModuleClient

struct EmailModuleMessageFormView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    var keys: [String] = []
    @State private var loaded = false
    @State private var requestKey = ""
    @State private var campaignId = ""
    @State private var recipient = ""
    @State private var subject = ""
    @State private var field_body = ""
    @State private var templateName = ""
    @State private var language = ""
    @State private var status = "Pending"
    @State private var attemptCount = ""
    @State private var createdDate = Date()
    @State private var lastAttemptDate = Date()
    @State private var sentDate = Date()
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
                    FieldLabel(label: "request Key") { TextField("request Key", text: $requestKey) }
                    PortalForeignKeyField(label: "campaign", module: "email-module", model: "campaigns", text: $campaignId)
                    FieldLabel(label: "recipient") { TextField("recipient", text: $recipient) }
                    FieldLabel(label: "subject") { TextField("subject", text: $subject) }
                    LongTextField(label: "body", text: $field_body)
                    PortalForeignKeyField(label: "template Name", module: "email-module", model: "message-templates", text: $templateName)
                    FieldLabel(label: "language") { TextField("language", text: $language) }
                    SelectField(label: "status", options: [(id: "Pending", name: "Pending"), (id: "Processing", name: "Processing"), (id: "Sent", name: "Sent"), (id: "Failed", name: "Failed"), (id: "Expired", name: "Expired"), (id: "InvalidRecipient", name: "Invalid Recipient"), (id: "ServiceUnavailable", name: "Service Unavailable"), (id: "QuotaExceeded", name: "Quota Exceeded"), (id: "Timeout", name: "Timeout"), (id: "Unknown", name: "Unknown")], selection: $status)
                    NumberField(label: "attempt Count", text: $attemptCount)
                    DateField(label: "created Date", date: $createdDate)
                        .disabled(!keys.isEmpty)
                    DateField(label: "last Attempt Date", date: $lastAttemptDate)
                    DateField(label: "sent Date", date: $sentDate)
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
        .navigationTitle(keys.isEmpty ? "Messages" : "Edit")
        .task { await loadExisting() }
    }

    private func save() async {
        busy = true
        failure = nil
        do {
            if keys.isEmpty {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.MessagesInsert(body: .json(.init(value1: .init(
                id: 0,
                requestKey: requestKey,
                campaignId: Int32(campaignId) ?? 0,
                recipient: recipient,
                subject: subject,
                body: field_body,
                templateName: templateName,
                language: language,
                status: .init(value1: { switch status {
case "Pending": .Pending
case "Processing": .Processing
case "Sent": .Sent
case "Failed": .Failed
case "Expired": .Expired
case "InvalidRecipient": .InvalidRecipient
case "ServiceUnavailable": .ServiceUnavailable
case "QuotaExceeded": .QuotaExceeded
case "Timeout": .Timeout
case "Unknown": .Unknown
default: .Pending
} }()),
                attemptCount: Int32(attemptCount) ?? 0,
                createdDate: createdDate,
                lastAttemptDate: lastAttemptDate,
                sentDate: sentDate
            ))))
            guard case .created = output else { throw APIFailure.from(status: 0) }
            } else {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.MessagesUpdate(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0), body: .json(.init(value1: .init(
                id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0,
                requestKey: requestKey,
                campaignId: Int32(campaignId) ?? 0,
                recipient: recipient,
                subject: subject,
                body: field_body,
                templateName: templateName,
                language: language,
                status: .init(value1: { switch status {
case "Pending": .Pending
case "Processing": .Processing
case "Sent": .Sent
case "Failed": .Failed
case "Expired": .Expired
case "InvalidRecipient": .InvalidRecipient
case "ServiceUnavailable": .ServiceUnavailable
case "QuotaExceeded": .QuotaExceeded
case "Timeout": .Timeout
case "Unknown": .Unknown
default: .Pending
} }()),
                attemptCount: Int32(attemptCount) ?? 0,
                createdDate: createdDate,
                lastAttemptDate: lastAttemptDate,
                sentDate: sentDate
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
            let output = try await client.MessagesGetItem(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            requestKey = item.requestKey ?? ""
            campaignId = item.campaignId.map { PortalNumber.integer($0) } ?? ""
            recipient = item.recipient ?? ""
            subject = item.subject ?? ""
            field_body = item.body ?? ""
            templateName = item.templateName ?? ""
            language = item.language ?? ""
            status = item.status.map { String($0.value1.rawValue) } ?? "Pending"
            attemptCount = item.attemptCount.map { PortalNumber.integer($0) } ?? ""
            createdDate = item.createdDate ?? Date()
            lastAttemptDate = item.lastAttemptDate ?? Date()
            sentDate = item.sentDate ?? Date()
        } catch {
            failure = PortalErrors.record(error)
        }
        loaded = true
    }}