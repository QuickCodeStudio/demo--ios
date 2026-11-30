import SwiftUI
import QuickCodeHTTP

@main
struct DemoApp: App {
    /// Storefront: anonymous Public JWT (not Admin API key).
    @State private var gate = AppGatewayGate(access: .password)

    init() {
        ClientHeaders.applicationName = ""
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                if let session = gate.session {
                    RootView()
                        .environment(session)
                        .environment(\.openGatewayPicker, gate.openPicker)
                        .portalShakeToReport()
                        .id(GatewayServer.url.absoluteString)
                } else {
                    Color.clear.ignoresSafeArea()
                }

                if gate.showingPicker {
                    GatewayEndpointPicker(
                        allowsDismissWithoutChange: gate.session != nil,
                        onConfirm: gate.confirm,
                        onCancel: gate.cancelPicker
                    )
                    .transition(.opacity)
                    .zIndex(10)
                }
            }
        }
    }
}

struct RootView: View {
    @Environment(SessionStore.self) private var session
    @State private var splashVisible = true

    var body: some View {
        Group {
            if splashVisible {
                SplashView()
            } else if session.token == nil {
                // Anon mint failed — allow account login as fallback.
                LoginView()
            } else {
                // Same shell as Portal; AppShellContent supplies analysis / curated screens.
                PortalMenuView()
            }
        }
        .task {
            async let hold: Void = holdSplash()
            await session.restore()
            if session.token == nil {
                _ = try? await session.ensureAnonymous()
            }
            await hold
            splashVisible = false
        }
    }

    private func holdSplash() async {
        try? await Task.sleep(for: .milliseconds(2600))
    }
}
