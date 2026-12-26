import SwiftUI
import QuickCodeHTTP
import EmailModuleClient

struct EmailModuleMessageQueueFormView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    var keys: [String] = []
    @State private var loaded = false
    @State private var messageId = ""
    @State private var campaignId = ""
    @State private var senderId = ""
    @State private var recipient = ""
    @State private var priority = ""
    @State private var status = "Pending"
    @State private var attemptCount = ""
    @State private var nextAttemptDate = Date()
    @State private var lockId = ""
    @State private var lockedUntilDate = Date()
    @State private var processDate = Date()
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
                    PortalForeignKeyField(label: "message", module: "email-module", model: "messages", text: $messageId)
                    PortalForeignKeyField(label: "campaign", module: "email-module", model: "campaigns", text: $campaignId)
                    PortalForeignKeyField(label: "sender", module: "email-module", model: "senders", text: $senderId)
                    FieldLabel(label: "recipient") { TextField("recipient", text: $recipient) }
                    NumberField(label: "priority", text: $priority)
                    SelectField(label: "status", options: [(id: "Pending", name: "Pending"), (id: "Processing", name: "Processing"), (id: "Sent", name: "Sent"), (id: "Failed", name: "Failed"), (id: "Expired", name: "Expired"), (id: "InvalidRecipient", name: "Invalid Recipient"), (id: "ServiceUnavailable", name: "Service Unavailable"), (id: "QuotaExceeded", name: "Quota Exceeded"), (id: "Timeout", name: "Timeout"), (id: "Unknown", name: "Unknown")], selection: $status)
                    NumberField(label: "attempt Count", text: $attemptCount)
                    DateField(label: "next Attempt Date", date: $nextAttemptDate)
                    FieldLabel(label: "lock Id") { TextField("lock Id", text: $lockId) }
                    DateField(label: "locked Until Date", date: $lockedUntilDate)
                    DateField(label: "process Date", date: $processDate)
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
        .navigationTitle(keys.isEmpty ? "Message Queues" : "Edit")
        .task { await loadExisting() }
    }

    private func save() async {
        busy = true
        failure = nil
        do {
            if keys.isEmpty {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.MessageQueuesInsert(body: .json(.init(value1: .init(
                id: 0,
                messageId: Int32(messageId) ?? 0,
                campaignId: Int32(campaignId) ?? 0,
                senderId: Int32(senderId) ?? 0,
                recipient: recipient,
                priority: Int32(priority) ?? 0,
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
                nextAttemptDate: nextAttemptDate,
                lockId: lockId,
                lockedUntilDate: lockedUntilDate,
                processDate: processDate
            ))))
            guard case .created = output else { throw APIFailure.from(status: 0) }
            } else {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.MessageQueuesUpdate(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0), body: .json(.init(value1: .init(
                id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0,
                messageId: Int32(messageId) ?? 0,
                campaignId: Int32(campaignId) ?? 0,
                senderId: Int32(senderId) ?? 0,
                recipient: recipient,
                priority: Int32(priority) ?? 0,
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
                nextAttemptDate: nextAttemptDate,
                lockId: lockId,
                lockedUntilDate: lockedUntilDate,
                processDate: processDate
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
            let output = try await client.MessageQueuesGetItem(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            messageId = item.messageId.map { PortalNumber.integer($0) } ?? ""
            campaignId = item.campaignId.map { PortalNumber.integer($0) } ?? ""
            senderId = item.senderId.map { PortalNumber.integer($0) } ?? ""
            recipient = item.recipient ?? ""
            priority = item.priority.map { PortalNumber.integer($0) } ?? ""
            status = item.status.map { String($0.value1.rawValue) } ?? "Pending"
            attemptCount = item.attemptCount.map { PortalNumber.integer($0) } ?? ""
            nextAttemptDate = item.nextAttemptDate ?? Date()
            lockId = item.lockId ?? ""
            lockedUntilDate = item.lockedUntilDate ?? Date()
            processDate = item.processDate ?? Date()
        } catch {
            failure = PortalErrors.record(error)
        }
        loaded = true
    }}