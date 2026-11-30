import SwiftUI
import QuickCodeHTTP
import IdentityClient

struct IdentityModulePermissionGroupFormView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    var keys: [String] = []
    @State private var loaded = false
    @State private var name = ""
    @State private var description = ""
    @State private var kind = "Portal"
    @State private var applicationName = ""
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
                    FieldLabel(label: "description") { TextField("description", text: $description) }
                    SelectField(label: "kind", options: [(id: "Portal", name: "Portal"), (id: "Application", name: "Application"), (id: "Guest", name: "Guest")], selection: $kind)
                    FieldLabel(label: "application Name") { TextField("application Name", text: $applicationName) }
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
        .navigationTitle(keys.isEmpty ? "Permission Groups" : "Edit")
        .task { await loadExisting() }
    }

    private func save() async {
        busy = true
        failure = nil
        do {
            if keys.isEmpty {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.PermissionGroupsInsert(body: .json(.init(value1: .init(
                name: name,
                description: description,
                kind: .init(value1: { switch kind {
case "Portal": .Portal
case "Application": .Application
case "Guest": .Guest
default: .Portal
} }()),
                applicationName: applicationName
            ))))
            guard case .created = output else { throw APIFailure.from(status: 0) }
            } else {
            let client = makeClient(authorizer: SessionAuthorizer(session: session))
            let output = try await client.PermissionGroupsUpdate(path: .init(name: (keys.indices.contains(0) ? keys[0] : "")), body: .json(.init(value1: .init(
                name: (keys.indices.contains(0) ? keys[0] : ""),
                description: description,
                kind: .init(value1: { switch kind {
case "Portal": .Portal
case "Application": .Application
case "Guest": .Guest
default: .Portal
} }()),
                applicationName: applicationName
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
            let output = try await client.PermissionGroupsGetItem(path: .init(name: (keys.indices.contains(0) ? keys[0] : "")))
            guard case .ok(let ok) = output else { throw APIFailure.from(status: 0) }
            let item = try ok.body.json
            name = item.name ?? ""
            description = item.description ?? ""
            kind = item.kind.map { String($0.value1.rawValue) } ?? "Portal"
            applicationName = item.applicationName ?? ""
        } catch {
            failure = PortalErrors.record(error)
        }
        loaded = true
    }}