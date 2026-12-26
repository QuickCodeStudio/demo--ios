import Foundation
import CryptoKit
import UIKit
import UserNotifications

struct QcSharePayload: Identifiable {
    let id = UUID()
    let text: String
}

extension Notification.Name {
    static let qcDeepLink = Notification.Name("qc.deepLink")
}

enum QcScreenActions {
    @MainActor
    static func requestCapability(_ capability: String) async -> Bool {
        let kind: QcPermissionKind
        switch capability.lowercased() {
        case "camera", "qrcodescanner", "qrcode", "documentscanner": kind = .camera
        case "microphone": kind = .microphone
        case "speech", "speechrecognition": kind = .speechRecognition
        case "location", "locationwheninuse": kind = .locationWhenInUse
        case "photos", "photolibrary", "filepicker": kind = .photoLibrary
        case "contacts": kind = .contacts
        case "calendar": kind = .calendar
        case "bluetooth": kind = .bluetooth
        case "nfc":
            return QcPermissionCenter.status(for: .nfc) == .authorized
        case "biometric", "biometrics", "biometricauthentication":
            return await QcDeviceGate.authenticate(reason: "Confirm your identity to continue")
        case "notifications":
            let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])) == true
            if granted {
                await MainActor.run { UIApplication.shared.registerForRemoteNotifications() }
            }
            return granted
        default: return false
        }
        return await QcPermissionCenter.request(kind) == .authorized
    }
}

/// Keep drafts separate per account, application role, screen and record.
struct QcScreenDraft {
    private let name: String

    init(scope: [String]) {
        name = Self.storageKey(scope)
    }

    static func storageKey(_ scope: [String]) -> String {
        let key = scope.map { "\($0.utf8.count):\($0)" }.joined()
        return SHA256.hash(data: Data(key.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private func file() throws -> URL {
        var directory = URL.applicationSupportDirectory.appending(path: "ScreenDrafts", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)
        return directory.appending(path: name)
    }

    func save(_ fields: [String: Any]) throws {
        let data = try JSONSerialization.data(withJSONObject: fields)
        try data.write(to: file(), options: [.atomic, .completeFileProtection])
    }

    func load() throws -> [String: Any] {
        let url = try file()
        guard FileManager.default.fileExists(atPath: url.path) else { return [:] }
        return try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any] ?? [:]
    }

    func clear() throws {
        let url = try file()
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }
}
