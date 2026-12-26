import SwiftUI
import QuickCodeHTTP
import EmailModuleClient

struct EmailModuleOtpMessageLogFormView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    var keys: [String] = []
    @State private var loaded = false
    @State private var otpMessageId = ""
    @State private var senderId = ""
    @State private var transactionRef = ""
    @State private var maskedRecipient = ""
    @State private var templateName = ""
    @State private var status = "Pending"
    @State private var providerMessageId = ""
    @State private var errorCode = ""
    @State private var attemptDate = Date()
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
                    PortalForeignKeyField(label: "otp Message", module: "email-module", model: "otp-messages", text: $otpMessageId)
                    PortalForeignKeyField(label: "sender", module: "email-module", model: "senders", text: $senderId)
                    FieldLabel(label: "transaction Ref") { TextField("transaction Ref", text: $transactionRef) }
                    FieldLabel(label: "masked Recipient") { TextField("masked Recipient", text: $maskedRecipient) }
                    PortalForeignKeyField(label: "template Name", module: "email-module", model: "message-templates", text: $templateName)
                    SelectField(label: "status", options: [(id: "Pending", name: "Pending"), (id: "Processing", name: "Processing"), (id: "Sent", name: "Sent"), (id: "Failed", name: "Failed"), (id: "Expired", name: "Expired"), (id: "InvalidRecipient", name: "Invalid Recipient"), (id: "ServiceUnavailable", name: "Service Unavailable"), (id: "QuotaExceeded", name: "Quota Exceeded"), (id: "Timeout", name: "Timeout"), (id: "Unknown", name: "Unknown")], selection: $status)
                    FieldLabel(label: "provider Message Id") { TextField("provider Message Id", text: $providerMessageId) }
                    FieldLabel(label: "error Code") { TextField("error Code", text: $errorCode) }
                    DateField(label: "attempt Date", date: $attemptDate)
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
        .navigationTitle(keys.isEmpty ? "Otp Message Logs" : "Edit")
        .task { await loadExisting() }
    }

    private func save() async {
        busy = true
        failure = nil
        do {
            if keys.isEmpty {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.OtpMessageLogsInsert(body: .json(.init(value1: .init(
                id: 0,
                otpMessageId: Int32(otpMessageId) ?? 0,
                senderId: Int32(senderId) ?? 0,
                transactionRef: transactionRef,
                maskedRecipient: maskedRecipient,
                templateName: templateName,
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
                providerMessageId: providerMessageId,
                errorCode: errorCode,
                attemptDate: attemptDate
            ))))
            guard case .created = output else { throw APIFailure.from(status: 0) }
            } else {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.OtpMessageLogsUpdate(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0), body: .json(.init(value1: .init(
                id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0,
                otpMessageId: Int32(otpMessageId) ?? 0,
                senderId: Int32(senderId) ?? 0,
                transactionRef: transactionRef,
                maskedRecipient: maskedRecipient,
                templateName: templateName,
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
                providerMessageId: providerMessageId,
                errorCode: errorCode,
                attemptDate: attemptDate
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
            let output = try await client.OtpMessageLogsGetItem(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            otpMessageId = item.otpMessageId.map { PortalNumber.integer($0) } ?? ""
            senderId = item.senderId.map { PortalNumber.integer($0) } ?? ""
            transactionRef = item.transactionRef ?? ""
            maskedRecipient = item.maskedRecipient ?? ""
            templateName = item.templateName ?? ""
            status = item.status.map { String($0.value1.rawValue) } ?? "Pending"
            providerMessageId = item.providerMessageId ?? ""
            errorCode = item.errorCode ?? ""
            attemptDate = item.attemptDate ?? Date()
        } catch {
            failure = PortalErrors.record(error)
        }
        loaded = true
    }}