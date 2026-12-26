import SwiftUI
import QuickCodeHTTP
import EmailModuleClient

struct EmailModuleOtpMessageFormView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    var keys: [String] = []
    @State private var loaded = false
    @State private var deliveryKey = ""
    @State private var transactionRef = ""
    @State private var maskedRecipient = ""
    @State private var templateName = ""
    @State private var language = ""
    @State private var status = "Pending"
    @State private var createdDate = Date()
    @State private var expiresDate = Date()
    @State private var attemptCount = ""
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
                    FieldLabel(label: "delivery Key") { TextField("delivery Key", text: $deliveryKey) }
                    FieldLabel(label: "transaction Ref") { TextField("transaction Ref", text: $transactionRef) }
                    FieldLabel(label: "masked Recipient") { TextField("masked Recipient", text: $maskedRecipient) }
                    PortalForeignKeyField(label: "template Name", module: "email-module", model: "message-templates", text: $templateName)
                    FieldLabel(label: "language") { TextField("language", text: $language) }
                    SelectField(label: "status", options: [(id: "Pending", name: "Pending"), (id: "Processing", name: "Processing"), (id: "Sent", name: "Sent"), (id: "Failed", name: "Failed"), (id: "Expired", name: "Expired"), (id: "InvalidRecipient", name: "Invalid Recipient"), (id: "ServiceUnavailable", name: "Service Unavailable"), (id: "QuotaExceeded", name: "Quota Exceeded"), (id: "Timeout", name: "Timeout"), (id: "Unknown", name: "Unknown")], selection: $status)
                    DateField(label: "created Date", date: $createdDate)
                        .disabled(!keys.isEmpty)
                    DateField(label: "expires Date", date: $expiresDate)
                    NumberField(label: "attempt Count", text: $attemptCount)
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
        .navigationTitle(keys.isEmpty ? "Otp Messages" : "Edit")
        .task { await loadExisting() }
    }

    private func save() async {
        busy = true
        failure = nil
        do {
            if keys.isEmpty {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.OtpMessagesInsert(body: .json(.init(value1: .init(
                id: 0,
                deliveryKey: deliveryKey,
                transactionRef: transactionRef,
                maskedRecipient: maskedRecipient,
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
                createdDate: createdDate,
                expiresDate: expiresDate,
                attemptCount: Int32(attemptCount) ?? 0
            ))))
            guard case .created = output else { throw APIFailure.from(status: 0) }
            } else {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.OtpMessagesUpdate(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0), body: .json(.init(value1: .init(
                id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0,
                deliveryKey: deliveryKey,
                transactionRef: transactionRef,
                maskedRecipient: maskedRecipient,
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
                createdDate: createdDate,
                expiresDate: expiresDate,
                attemptCount: Int32(attemptCount) ?? 0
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
            let output = try await client.OtpMessagesGetItem(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            deliveryKey = item.deliveryKey ?? ""
            transactionRef = item.transactionRef ?? ""
            maskedRecipient = item.maskedRecipient ?? ""
            templateName = item.templateName ?? ""
            language = item.language ?? ""
            status = item.status.map { String($0.value1.rawValue) } ?? "Pending"
            createdDate = item.createdDate ?? Date()
            expiresDate = item.expiresDate ?? Date()
            attemptCount = item.attemptCount.map { PortalNumber.integer($0) } ?? ""
        } catch {
            failure = PortalErrors.record(error)
        }
        loaded = true
    }}