import SwiftUI
import QuickCodeHTTP

@main
struct DemoApp: App {
    /// Storefront: anonymous Public JWT (not Admin API key).
    @State private var gate = AppGatewayGate(access: .password)

    init() {
        QcMediaStore.pruneUnsaved()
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
                        .onOpenURL { url in
                            NotificationCenter.default.post(name: .qcDeepLink, object: url)
                        }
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
            } else if session.token == nil || (session.isGuest && !session.hasGuestScreens) {
                LoginView()
            } else {
                PortalMenuView()
            }
        }
        .task {
            async let hold: Void = holdSplash()
            await session.restore()
            await hold
            splashVisible = false
        }
    }

    private func holdSplash() async {
        try? await Task.sleep(for: .milliseconds(2600))
    }
}
