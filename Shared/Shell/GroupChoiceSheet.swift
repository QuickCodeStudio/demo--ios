import SwiftUI

/// Combined product app: after a password, pick which application membership to continue as.
struct GroupChoiceSheet: View {
    @Environment(SessionStore.self) private var session
    @State private var failure: String?
    @State private var busy = false

    var body: some View {
        NavigationStack {
            List(session.applicationGroups) { group in
                Button {
                    Task { await choose(group) }
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(group.application.isEmpty ? group.name : group.application)
                            .font(.body.weight(.semibold))
                        if !group.application.isEmpty {
                            Text(group.name)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .disabled(busy)
            }
            .navigationTitle("Continue as")
            .alert("Could not switch", isPresented: Binding(
                get: { failure != nil },
                set: { if !$0 { failure = nil } }
            )) {
                Button("OK", role: .cancel) { failure = nil }
            } message: {
                Text(failure ?? "")
            }
        }
        .onDisappear { session.finishGroupChoice() }
        .presentationDetents([.medium])
    }

    private func choose(_ group: AppMembership) async {
        if group.name.caseInsensitiveCompare(session.permissionGroup) == .orderedSame {
            session.finishGroupChoice()
            session.groupChoiceOpen = false
            return
        }
        busy = true
        defer { busy = false }
        do {
            try await session.switchGroup(to: group.name)
        } catch {
            failure = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
