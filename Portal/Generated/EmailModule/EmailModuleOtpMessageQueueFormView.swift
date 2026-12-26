import SwiftUI
import QuickCodeHTTP
import EmailModuleClient

struct EmailModuleOtpMessageQueueFormView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    var keys: [String] = []
    @State private var loaded = false
    @State private var otpMessageId = ""
    @State private var senderId = ""
    @State private var priority = ""
    @State private var status = "Pending"
    @State private var attemptCount = ""
    @State private var nextAttemptDate = Date()
    @State private var expiresDate = Date()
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
                    PortalForeignKeyField(label: "otp Message", module: "email-module", model: "otp-messages", text: $otpMessageId)
                    PortalForeignKeyField(label: "sender", module: "email-module", model: "senders", text: $senderId)
                    NumberField(label: "priority", text: $priority)
                    SelectField(label: "status", options: [(id: "Pending", name: "Pending"), (id: "Processing", name: "Processing"), (id: "Sent", name: "Sent"), (id: "Failed", name: "Failed"), (id: "Expired", name: "Expired"), (id: "InvalidRecipient", name: "Invalid Recipient"), (id: "ServiceUnavailable", name: "Service Unavailable"), (id: "QuotaExceeded", name: "Quota Exceeded"), (id: "Timeout", name: "Timeout"), (id: "Unknown", name: "Unknown")], selection: $status)
                    NumberField(label: "attempt Count", text: $attemptCount)
                    DateField(label: "next Attempt Date", date: $nextAttemptDate)
                    DateField(label: "expires Date", date: $expiresDate)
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
        .navigationTitle(keys.isEmpty ? "Otp Message Queues" : "Edit")
        .task { await loadExisting() }
    }

    private func save() async {
        busy = true
        failure = nil
        do {
            if keys.isEmpty {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.OtpMessageQueuesInsert(body: .json(.init(value1: .init(
                id: 0,
                otpMessageId: Int32(otpMessageId) ?? 0,
                senderId: Int32(senderId) ?? 0,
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
                expiresDate: expiresDate,
                lockId: lockId,
                lockedUntilDate: lockedUntilDate,
                processDate: processDate
            ))))
            guard case .created = output else { throw APIFailure.from(status: 0) }
            } else {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.OtpMessageQueuesUpdate(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0), body: .json(.init(value1: .init(
                id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0,
                otpMessageId: Int32(otpMessageId) ?? 0,
                senderId: Int32(senderId) ?? 0,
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
                expiresDate: expiresDate,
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
            let output = try await client.OtpMessageQueuesGetItem(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            otpMessageId = item.otpMessageId.map { PortalNumber.integer($0) } ?? ""
            senderId = item.senderId.map { PortalNumber.integer($0) } ?? ""
            priority = item.priority.map { PortalNumber.integer($0) } ?? ""
            status = item.status.map { String($0.value1.rawValue) } ?? "Pending"
            attemptCount = item.attemptCount.map { PortalNumber.integer($0) } ?? ""
            nextAttemptDate = item.nextAttemptDate ?? Date()
            expiresDate = item.expiresDate ?? Date()
            lockId = item.lockId ?? ""
            lockedUntilDate = item.lockedUntilDate ?? Date()
            processDate = item.processDate ?? Date()
        } catch {
            failure = PortalErrors.record(error)
        }
        loaded = true
    }}