import SwiftUI

/// Combined product app: after a password, pick which application membership to continue as.
/// Shown only when the account has more than one application role.
struct GroupChoiceSheet: View {
    @Environment(SessionStore.self) private var session
    @Environment(\.colorScheme) private var colorScheme
    @State private var failure: String?
    @State private var busy = false
    @State private var pending: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Continue as")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Brand.text(colorScheme))
                Text("Choose the application for this session.")
                    .font(.subheadline)
                    .foregroundStyle(Brand.muted(colorScheme))
            }

            VStack(spacing: 8) {
                ForEach(session.applicationGroups) { group in
                    choice(group)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 22)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .presentationDetents([.height(sheetHeight)])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
        .interactiveDismissDisabled(busy)
        .overlay {
            if busy {
                ZStack {
                    Rectangle()
                        .fill(.ultraThinMaterial)
                    VStack(spacing: 12) {
                        QcLoadingMark(width: 72, showsStream: true, label: nil)
                        Text("Switching role")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Brand.text(colorScheme))
                    }
                }
                .ignoresSafeArea()
                .transition(.opacity)
            }
        }
        .animation(.smooth(duration: 0.2), value: busy)
        .onDisappear { session.finishGroupChoice() }
        .alert("Could not switch", isPresented: Binding(
            get: { failure != nil },
            set: { if !$0 { failure = nil } }
        )) {
            Button("OK", role: .cancel) { failure = nil }
        } message: {
            Text(failure ?? "")
        }
    }

    private var sheetHeight: CGFloat {
        118 + CGFloat(max(session.applicationGroups.count, 1)) * 76
    }

    private func choice(_ group: AppMembership) -> some View {
        let title = group.application.isEmpty ? group.name : group.application
        let current = group.name.caseInsensitiveCompare(session.permissionGroup) == .orderedSame
        return Button {
            Task { await choose(group) }
        } label: {
            HStack(spacing: 12) {
                Text(String(title.prefix(1)).uppercased())
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Brand.action)
                    .frame(width: 36, height: 36)
                    .background(Brand.action.opacity(colorScheme == .dark ? 0.22 : 0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Brand.text(colorScheme))
                    if !group.application.isEmpty {
                        Text(group.name)
                            .font(.caption)
                            .foregroundStyle(Brand.muted(colorScheme))
                    }
                }
                Spacer(minLength: 0)
                if busy && pending?.caseInsensitiveCompare(group.name) == .orderedSame {
                    ProgressView()
                } else if current {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Brand.action)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                current ? Brand.action.opacity(colorScheme == .dark ? 0.18 : 0.1) : Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
        }
        .buttonStyle(.plain)
        .disabled(busy)
    }

    private func choose(_ group: AppMembership) async {
        if group.name.caseInsensitiveCompare(session.permissionGroup) == .orderedSame {
            session.finishGroupChoice()
            session.groupChoiceOpen = false
            return
        }
        pending = group.name
        busy = true
        defer {
            busy = false
            pending = nil
        }
        do {
            try await session.switchGroup(to: group.name)
        } catch {
            failure = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
