import SwiftUI
import QuickCodeHTTP
import EmailModuleClient

struct EmailModuleBlackListFormView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    var keys: [String] = []
    @State private var loaded = false
    @State private var recipient = ""
    @State private var reason = ""
    @State private var reasonType = "Spam"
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
                    FieldLabel(label: "recipient") { TextField("recipient", text: $recipient) }
                    FieldLabel(label: "reason") { TextField("reason", text: $reason) }
                    SelectField(label: "reason Type", options: [(id: "Spam", name: "Spam"), (id: "Unsubscribed", name: "Unsubscribed"), (id: "InvalidAddress", name: "Invalid Address"), (id: "Bounced", name: "Bounced"), (id: "ManualBlock", name: "Manual Block")], selection: $reasonType)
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
        .navigationTitle(keys.isEmpty ? "Black Lists" : "Edit")
        .task { await loadExisting() }
    }

    private func save() async {
        busy = true
        failure = nil
        do {
            if keys.isEmpty {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.BlackListsInsert(body: .json(.init(value1: .init(
                id: 0,
                recipient: recipient,
                reason: reason,
                reasonType: .init(value1: { switch reasonType {
case "Spam": .Spam
case "Unsubscribed": .Unsubscribed
case "InvalidAddress": .InvalidAddress
case "Bounced": .Bounced
case "ManualBlock": .ManualBlock
default: .Spam
} }())
            ))))
            guard case .created = output else { throw APIFailure.from(status: 0) }
            } else {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.BlackListsUpdate(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0), body: .json(.init(value1: .init(
                id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0,
                recipient: recipient,
                reason: reason,
                reasonType: .init(value1: { switch reasonType {
case "Spam": .Spam
case "Unsubscribed": .Unsubscribed
case "InvalidAddress": .InvalidAddress
case "Bounced": .Bounced
case "ManualBlock": .ManualBlock
default: .Spam
} }())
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
            let output = try await client.BlackListsGetItem(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            recipient = item.recipient ?? ""
            reason = item.reason ?? ""
            reasonType = item.reasonType.map { String($0.value1.rawValue) } ?? "Spam"
        } catch {
            failure = PortalErrors.record(error)
        }
        loaded = true
    }}