import SwiftUI
import QuickCodeHTTP
import EmailModuleClient

struct EmailModuleSenderUsageFormView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    var keys: [String] = []
    @State private var loaded = false
    @State private var usageKey = ""
    @State private var senderId = ""
    @State private var usageDate = Date()
    @State private var sentCount = ""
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
                    FieldLabel(label: "usage Key") { TextField("usage Key", text: $usageKey) }
                    PortalForeignKeyField(label: "sender", module: "email-module", model: "senders", text: $senderId)
                    DateField(label: "usage Date", date: $usageDate)
                    NumberField(label: "sent Count", text: $sentCount)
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
        .navigationTitle(keys.isEmpty ? "Sender Usages" : "Edit")
        .task { await loadExisting() }
    }

    private func save() async {
        busy = true
        failure = nil
        do {
            if keys.isEmpty {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.SenderUsagesInsert(body: .json(.init(value1: .init(
                id: 0,
                usageKey: usageKey,
                senderId: Int32(senderId) ?? 0,
                usageDate: usageDate,
                sentCount: Int32(sentCount) ?? 0
            ))))
            guard case .created = output else { throw APIFailure.from(status: 0) }
            } else {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.SenderUsagesUpdate(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0), body: .json(.init(value1: .init(
                id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0,
                usageKey: usageKey,
                senderId: Int32(senderId) ?? 0,
                usageDate: usageDate,
                sentCount: Int32(sentCount) ?? 0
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
            let output = try await client.SenderUsagesGetItem(path: .init(id: Int32((keys.indices.contains(0) ? keys[0] : "")) ?? 0))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            usageKey = item.usageKey ?? ""
            senderId = item.senderId.map { PortalNumber.integer($0) } ?? ""
            usageDate = item.usageDate ?? Date()
            sentCount = item.sentCount.map { PortalNumber.integer($0) } ?? ""
        } catch {
            failure = PortalErrors.record(error)
        }
        loaded = true
    }}