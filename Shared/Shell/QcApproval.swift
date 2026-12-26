import CryptoKit
import SwiftUI
import UIKit

@MainActor
enum QcApprovalPrompt {
    static func confirm(title: String, message: String, accept: String, cancel: String) async -> Bool {
        await ask(title: title, message: message, accept: accept, cancel: cancel, input: false) != nil
    }

    static func choose(title: String, message: String, options: [(label: String, value: String)]) async -> String? {
        await present { continuation in
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            for option in options {
                alert.addAction(UIAlertAction(title: option.label, style: .default) { _ in continuation.resume(returning: option.value) })
            }
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in continuation.resume(returning: nil) })
            return alert
        }
    }

    static func ask(title: String, message: String, accept: String, cancel: String, input: Bool) async -> String? {
        await present { continuation in
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            if input {
                alert.addTextField { field in
                    field.keyboardType = .numberPad
                    field.isSecureTextEntry = true
                    if title == "OTP" { field.textContentType = .oneTimeCode }
                }
            }
            alert.addAction(UIAlertAction(title: cancel, style: .cancel) { _ in continuation.resume(returning: nil) })
            alert.addAction(UIAlertAction(title: accept, style: .default) { [weak alert] _ in
                continuation.resume(returning: input ? alert?.textFields?.first?.text : "")
            })
            return alert
        }
    }

    private static func present(_ make: (CheckedContinuation<String?, Never>) -> UIAlertController) async -> String? {
        // A scan sheet or dialog can still be dismissing when its follow-up fires.
        for _ in 0..<20 {
            guard let host = QcTopController.current(), !Task.isCancelled else { return nil }
            if host.isBeingDismissed || host.isBeingPresented || host.transitionCoordinator != nil {
                try? await Task.sleep(for: .milliseconds(50))
                continue
            }
            guard host.viewIfLoaded?.window != nil, !(host is UIAlertController) else { return nil }
            return await withCheckedContinuation { continuation in
                host.present(make(continuation), animated: true)
            }
        }
        return nil
    }
}

extension SessionStore {
    private struct Challenge: Decodable {
        let id: UUID?
        let channel: String?
        let channels: [String]?
    }
    private struct Status: Decodable { let state: String }

    func approve(_ request: URLRequest, policy: String) async throws -> String {
        let denied = GatewayError(message: "Approval cancelled or denied.", status: 403)
        guard access == .password, !isGuest, let url = request.url, let method = request.httpMethod,
              ["PIN", "OTP", "ApprovalWorkflow"].contains(policy) else { throw denied }
        let subject = screenClaim("sub")
        guard !subject.isEmpty else { throw denied }
        let path = url.path(percentEncoded: true) + (url.query(percentEncoded: true).map { "?" + $0 } ?? "")
        let digest = SHA256.hash(data: request.httpBody ?? Data()).map { String(format: "%02x", $0) }.joined()
        var body = ["method": method, "path": path, "digest": digest, "mode": policy]
        var challenge = try JSONDecoder().decode(Challenge.self,
            from: try await pathJSON("/api/gateway/approvals/request", method: "POST", body: body))
        if challenge.id == nil, let channels = challenge.channels, !channels.isEmpty {
            // The server allows more than one channel and sends nothing until one is chosen.
            guard let channel = await QcApprovalPrompt.choose(title: "Send code", message: "Choose where to receive your code.",
                options: channels.map { (label: $0 == "SMS" ? "SMS" : "Email", value: $0) }), !Task.isCancelled else { throw denied }
            body["channel"] = channel
            challenge = try JSONDecoder().decode(Challenge.self,
                from: try await pathJSON("/api/gateway/approvals/request", method: "POST", body: body))
        }
        guard let id = challenge.id?.uuidString else { throw denied }
        let ticket = "/api/gateway/approvals/" + id
        if policy == "ApprovalWorkflow" {
            while !Task.isCancelled {
                let status = try await pathData(ticket)
                switch try JSONDecoder().decode(Status.self, from: status).state {
                case "approved": break
                case "pending":
                    guard await QcApprovalPrompt.confirm(title: "Waiting for approval",
                        message: "Approval request \(id.prefix(8)) is pending. Check again after the reviewer responds.",
                        accept: "Check status", cancel: "Cancel") else {
                        _ = try? await pathJSON(ticket + "/cancel", method: "POST")
                        throw denied
                    }
                    continue
                default: throw denied
                }
                break
            }
        } else {
            let message = policy == "PIN" ? "Enter your application PIN." :
                challenge.channel == "SMS" ? "Enter the one-time code sent to your phone." :
                challenge.channel == "EMAIL" ? "Enter the one-time code sent to your email." : "Enter the one-time code sent to you."
            guard let code = await QcApprovalPrompt.ask(title: policy, message: message, accept: "Verify", cancel: "Cancel", input: true),
                  !code.isEmpty, !Task.isCancelled, subject == screenClaim("sub") else {
                _ = try? await pathJSON(ticket + "/cancel", method: "POST")
                throw denied
            }
            let result = try await pathJSON(ticket + "/verify", method: "POST", body: ["code": code])
            guard try JSONDecoder().decode(Status.self, from: result).state == "approved" else { throw denied }
        }
        guard !Task.isCancelled, subject == screenClaim("sub") else { throw denied }
        return id
    }
}

struct QcApprovalInbox: View {
    private struct Entry: Decodable, Identifiable {
        let id: UUID
        let title: String
        let requester: String
        let method: String
        let path: String
    }

    @Environment(SessionStore.self) private var session
    @State private var entries: [Entry] = []
    @State private var busy = false
    @State private var errorMessage: String?

    var body: some View {
        List {
            if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
            if busy { ProgressView() }
            if !busy && entries.isEmpty && errorMessage == nil { Text("No pending requests") }
            ForEach(entries) { entry in
                VStack(alignment: .leading, spacing: 8) {
                    Text(entry.title).font(.headline)
                    Text("Requested by \(entry.requester)").font(.subheadline)
                    Text("\(entry.method) \(entry.path)").font(.caption.monospaced())
                    Text("Request \(entry.id.uuidString.prefix(8))").font(.caption)
                    HStack {
                        Button("Reject", role: .destructive) { Task { await decide(entry, approve: false) } }
                        Spacer()
                        Button("Approve") { Task { await decide(entry, approve: true) } }
                    }
                    .buttonStyle(.bordered)
                    .disabled(busy)
                }
            }
        }
        .navigationTitle("Approvals")
        .task { await reload() }
        .refreshable { await reload() }
    }

    private func reload() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            let data = try await session.pathData("/api/gateway/approvals/inbox")
            entries = try JSONDecoder().decode([Entry].self, from: data)
            errorMessage = nil
        } catch { errorMessage = PortalErrors.record(error) }
    }

    private func decide(_ entry: Entry, approve: Bool) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        guard await QcApprovalPrompt.confirm(title: entry.title, message: "\(entry.requester) · \(entry.path)",
            accept: approve ? "Approve" : "Reject", cancel: "Cancel") else { return }
        do {
            _ = try await session.pathJSON("/api/gateway/approvals/\(entry.id.uuidString)/decision",
                                           method: "POST", body: ["approve": approve])
            entries.removeAll { $0.id == entry.id }
            errorMessage = nil
        } catch { errorMessage = PortalErrors.record(error) }
    }
}
