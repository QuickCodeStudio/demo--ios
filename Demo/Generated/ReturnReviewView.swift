import SwiftUI

/// Generated from Screen JSON (ReturnReview). Do not hand-edit.
struct ReturnReviewView: View {
    let id: String
    let reason: String
    let requestedDate: String

    init(id: String = "", reason: String = "", requestedDate: String = "") {
        self.id = id
        self.reason = reason
        self.requestedDate = requestedDate
    }

    init(keys: [String]) {
        self.id = keys.indices.contains(0) ? keys[0] : ""
        self.reason = keys.indices.contains(1) ? keys[1] : ""
        self.requestedDate = keys.indices.contains(2) ? keys[2] : ""
    }

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var busyActionIds: Set<String> = []
    @State private var navDestination: QcScreenRoute? = nil

    private var routeSignature: String { String(describing: id) + "|" + String(describing: reason) + "|" + String(describing: requestedDate) }

    var body: some View {
        if session.canOpenScreen(roles: ["Seller"]) {
            screenContent
        } else if session.isGuest {
            Button("Sign in") { session.promptSignIn() }.buttonStyle(.borderedProminent)
        } else {
            ContentUnavailableView("Access unavailable", systemImage: "lock")
        }
    }
    private var screenContent: some View {
        ScreenCanvas {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    QcSummaryCard(title: "Reason for return", subtitle: reason, badge: "", accent: "neutral")
                    QcSummaryCard(title: "Requested on", subtitle: requestedDate, badge: "", accent: "neutral")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .safeAreaInset(edge: .bottom) {
            QcStickyActionBar(items: [
                QcActionItem(id: "rejectReturn", title: "Reject", style: "secondary", disabled: false, busy: busyActionIds.contains("rejectReturn")) { triggerAction("rejectReturn") },
                QcActionItem(id: "approveReturn", title: "Approve", style: "primary", disabled: false, busy: busyActionIds.contains("approveReturn")) { triggerAction("approveReturn") }
            ])
        }
        .navigationTitle("Return request detail")
        .navigationBarTitleDisplayMode(.large)
        .portalShellChrome()
        .task(id: routeSignature) {
            await loadAllDataSources()
        }
        .onReceive(NotificationCenter.default.publisher(for: .qcScreenDataInvalidated)) { note in
            if (note.userInfo?["screenId"] as? String) != "ReturnReview" {
                Task { await loadAllDataSources() }
            }
        }
        .navigationDestination(item: $navDestination) { route in
            AppShellContent.routedPage(route)
        }
    }

    private func loadAllDataSources() async {
        // No declared dataSources
    }

    private func triggerAction(_ actionId: String) {
        guard !busyActionIds.contains(actionId) else { return }
        Task { await executeActionById(actionId) }
    }

    @MainActor
    private func executeActionById(_ actionId: String, item: GatewayRow? = nil) async {
        guard !busyActionIds.contains(actionId) else { return }
        busyActionIds.insert(actionId)
        defer { busyActionIds.remove(actionId) }
        switch actionId {
        case "approveReturn":
            guard await QcApprovalPrompt.confirm(title: "Approve", message: "Approve this return?", accept: "Confirm", cancel: "Cancel") else { return }
            guard await QcDeviceGate.authenticate(reason: "Approve", allowDeviceCredential: false) else {
                toast.show("Authentication required.")
                return
            }
            var writeSucceeded = false
            let path = "/api/order-management-module/return-requests/approve/\((id).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            let body: [String: Any] = [:]
            do {
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "ReturnReview"])
            }
        case "rejectReturn":
            guard await QcApprovalPrompt.confirm(title: "Reject", message: "Reject this return?", accept: "Confirm", cancel: "Cancel") else { return }
            guard await QcDeviceGate.authenticate(reason: "Reject", allowDeviceCredential: false) else {
                toast.show("Authentication required.")
                return
            }
            var writeSucceeded = false
            let path = "/api/order-management-module/return-requests/reject/\((id).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
            let body: [String: Any] = [:]
            do {
                _ = try await session.pathJSON(path, method: "PATCH", body: body.isEmpty ? nil : body)
                writeSucceeded = true
            } catch {
                toast.show(PortalErrors.record(error))
            }
            if writeSucceeded {
                NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "ReturnReview"])
            }
        default:
            break
        }
    }
}
