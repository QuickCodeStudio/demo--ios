import SwiftUI

/// Portal "Delivery" page for the ready-made Email/SMS modules. There is no Delivery
/// table behind this menu item: status comes from `delivery/status`, and the test
/// message / queue run actions are Admin-only on the API.
struct DeliveryStatusView: View {
    /// Kebab module segment: `email-module` or `sms-module`.
    let moduleSegment: String
    let title: String
    let isEmail: Bool

    @Environment(SessionStore.self) private var session
    @Environment(\.colorScheme) private var colorScheme

    @State private var status: [String: Any] = [:]
    @State private var loading = false
    @State private var failure: String?
    @State private var recipient = ""
    @State private var busyTest = false
    @State private var busyQueue = false
    @State private var resultText: String?

    private var isAdmin: Bool {
        session.permissionGroup.caseInsensitiveCompare("Admin") == .orderedSame
    }

    private var accounts: [[String: Any]] {
        QcRecordReader.rawValue(status, key: "accounts") as? [[String: Any]] ?? []
    }

    var body: some View {
        Group {
            if loading, status.isEmpty, failure == nil {
                LoadingState()
            } else if let failure, status.isEmpty {
                ErrorState(message: failure, retry: { Task { await reload() } })
            } else {
                ScreenCanvas {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            QcSummaryCard(
                                title: field(status, "channel"),
                                subtitle: "State: \(field(status, "state"))",
                                badge: field(status, "state"),
                                accent: "info"
                            )
                            ForEach(accounts.indices, id: \.self) { index in
                                accountCard(accounts[index])
                            }
                            PortalValueList(values: [
                                PortalValue(id: "unknownAccounts", label: "Unknown accounts", text: unknownAccountsText, kind: .text),
                                PortalValue(id: "queueTriggerConfigured", label: "Queue trigger configured", text: yesNo(boolValue("queueTriggerConfigured")), kind: .text),
                                PortalValue(id: "queueWorker", label: "Queue worker", text: yesNo(boolValue("queueWorker")), kind: .text)
                            ])
                            if isAdmin {
                                testSection
                                queueSection
                            } else {
                                Text("Test sending and queue run require the Admin role.")
                                    .font(.footnote)
                                    .foregroundStyle(Brand.muted(colorScheme))
                            }
                            if let resultText {
                                Text(resultText)
                                    .font(.subheadline)
                                    .foregroundStyle(Brand.muted(colorScheme))
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(ShellMetrics.screenPadding)
                        .padding(.bottom, 24)
                    }
                    .refreshable { await reload() }
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.large)
        .task { await reload() }
    }

    private func accountCard(_ account: [String: Any]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            QcSummaryCard(
                title: field(account, "name"),
                subtitle: field(account, "provider"),
                badge: field(account, "state"),
                accent: "neutral"
            )
            PortalValueList(values: [
                PortalValue(id: "activeSenders", label: "Active senders", text: field(account, "activeSenders"), kind: .text),
                PortalValue(id: "problems", label: "Problems", text: problemsText(account), kind: .text)
            ])
        }
    }

    private var testSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Test message")
                .font(.headline)
                .foregroundStyle(Brand.text(colorScheme))
            if isEmail {
                EmailField(label: "Recipient", text: $recipient)
            } else {
                PhoneField(label: "Recipient", text: $recipient)
            }
            PrimaryButton(title: busyTest ? "Sending..." : "Send test message") {
                Task { await sendTest() }
            }
            .disabled(busyTest || recipient.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private var queueSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Message queue")
                .font(.headline)
                .foregroundStyle(Brand.text(colorScheme))
            Text("Processes due queued \(isEmail ? "emails" : "messages") now. A background worker or scheduler normally does this.")
                .font(.footnote)
                .foregroundStyle(Brand.muted(colorScheme))
            PrimaryButton(title: busyQueue ? "Running..." : "Run queue now") {
                Task { await runQueue() }
            }
            .disabled(busyQueue)
        }
    }

    private func reload() async {
        loading = true
        defer { loading = false }
        do {
            let data = try await session.pathData("/api/\(moduleSegment)/delivery/status")
            status = QcRecordReader.decodeObject(data)
            failure = nil
        } catch {
            if status.isEmpty {
                failure = PortalErrors.record(error)
            }
        }
    }

    private func sendTest() async {
        guard isAdmin, !busyTest else { return }
        let target = recipient.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !target.isEmpty else { return }
        guard await QcApprovalPrompt.confirm(
            title: "Send test message",
            message: "Send a test \(isEmail ? "email" : "SMS") to \(target) now?",
            accept: "Send",
            cancel: "Cancel"
        ) else { return }
        busyTest = true
        defer { busyTest = false }
        do {
            let data = try await session.pathJSON("/api/\(moduleSegment)/delivery/test", method: "POST", body: ["recipient": target])
            let json = QcRecordReader.decodeObject(data)
            let state = field(json, "status")
            let code = field(json, "errorCode")
            if boolValue(json, "accepted") {
                resultText = "Provider accepted the test message (\(state)). Acceptance does not prove delivery."
            } else {
                resultText = "Test message was not accepted: \(state)\(code.isEmpty ? "" : " (\(code))")."
            }
            await reload()
        } catch {
            resultText = PortalErrors.record(error)
        }
    }

    private func runQueue() async {
        guard isAdmin, !busyQueue else { return }
        guard await QcApprovalPrompt.confirm(
            title: "Run queue",
            message: "Process due queued \(isEmail ? "emails" : "messages") now?",
            accept: "Run",
            cancel: "Cancel"
        ) else { return }
        busyQueue = true
        defer { busyQueue = false }
        do {
            let data = try await session.pathJSON("/api/\(moduleSegment)/delivery/queue/run", method: "POST")
            let json = QcRecordReader.decodeObject(data)
            resultText = "Queue run finished: \(field(json, "processed")) processed, \(field(json, "accepted")) accepted, \(field(json, "abandoned")) abandoned."
            await reload()
        } catch {
            resultText = PortalErrors.record(error)
        }
    }

    private func field(_ record: [String: Any], _ key: String) -> String {
        QcRecordReader.stringValue(record, key: key)
    }

    private func boolValue(_ key: String) -> Bool {
        boolValue(status, key)
    }

    private func boolValue(_ record: [String: Any], _ key: String) -> Bool {
        (QcRecordReader.rawValue(record, key: key) as? NSNumber)?.boolValue ?? false
    }

    private func yesNo(_ value: Bool) -> String {
        value ? "Yes" : "No"
    }

    private var unknownAccountsText: String {
        let values = QcRecordReader.rawValue(status, key: "unknownAccounts") as? [String] ?? []
        return values.isEmpty ? "None" : values.joined(separator: ", ")
    }

    private func problemsText(_ account: [String: Any]) -> String {
        let values = QcRecordReader.rawValue(account, key: "problems") as? [String] ?? []
        return values.isEmpty ? "None" : values.joined(separator: "; ")
    }
}
