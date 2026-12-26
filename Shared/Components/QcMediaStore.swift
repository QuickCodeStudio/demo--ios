import Foundation

/// On-device capture files. Screen state stores a stable `qcmedia:` reference.
/// Upload and execute expand that reference to the real bytes.
enum QcMediaStore {
    static let prefix = "qcmedia:"

    struct Item {
        let id: String
        let fileName: String
        let mimeType: String
        let byteCount: Int
        let url: URL
    }

    static func save(data: Data, fileName: String, mimeType: String) -> String? {
        guard !data.isEmpty else { return nil }
        let id = UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(12).lowercased()
        let safeName = sanitized(fileName)
        guard !mimeType.contains("|") else { return nil }
        let folder = directory().appending(path: String(id), directoryHint: .isDirectory)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appending(path: safeName)
            try data.write(to: url, options: [.atomic, .completeFileProtection])
            return "\(prefix)\(id)|\(safeName)|\(mimeType)|\(data.count)"
        } catch {
            return nil
        }
    }

    static func item(for raw: String) -> Item? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix(prefix) else { return nil }
        let parts = trimmed.dropFirst(prefix.count).split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 4, validID(parts[0]), parts[1] == sanitized(parts[1]),
              let count = Int(parts[3]), count > 0 else { return nil }
        let url = directory()
            .appending(path: parts[0], directoryHint: .isDirectory)
            .appending(path: sanitized(parts[1]))
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return Item(
            id: parts[0],
            fileName: parts[1],
            mimeType: parts[2],
            byteCount: count,
            url: url
        )
    }

    static func data(for raw: String) -> Data? {
        guard let item = item(for: raw) else { return nil }
        guard let bytes = try? Data(contentsOf: item.url), bytes.count == item.byteCount else { return nil }
        return bytes
    }

    enum MediaError: LocalizedError {
        case unavailable
        var errorDescription: String? { "The attachment is unavailable. Select or capture it again." }
    }

    static func jsonValue(_ value: Any) throws -> Any {
        if let text = value as? String, text.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix(prefix) {
            guard let bytes = data(for: text) else { throw MediaError.unavailable }
            return bytes.base64EncodedString()
        }
        if let object = value as? [String: Any] { return try object.mapValues(jsonValue) }
        if let list = value as? [Any] { return try list.map(jsonValue) }
        return value
    }

    static func displayName(_ raw: String) -> String {
        raw.hasPrefix(prefix) ? (item(for: raw)?.fileName ?? "Attachment unavailable") : raw
    }

    private static func validID(_ id: String) -> Bool {
        id.count == 12 && id.allSatisfy { $0.isHexDigit }
    }

    // Only for transient attachment-panel files. Retrying uses the retained upload payload.
    static func discardTemporary(_ ref: String) {
        guard let item = item(for: ref) else { return }
        try? FileManager.default.removeItem(at: item.url.deletingLastPathComponent())
    }

    // At launch or sign-out no unsaved screen owns these files. Keep all saved drafts,
    // including other accounts' drafts. If protected data is locked, skip the sweep.
    static func pruneUnsaved() {
        let fm = FileManager.default
        let drafts = URL.applicationSupportDirectory.appending(path: "ScreenDrafts", directoryHint: .isDirectory)
        let media = directory()
        do {
            let folders = try fm.contentsOfDirectory(at: media, includingPropertiesForKeys: nil)
            guard !folders.isEmpty else { return }
            var saved = Set<String>()
            if fm.fileExists(atPath: drafts.path) {
                for url in try fm.contentsOfDirectory(at: drafts, includingPropertiesForKeys: nil, options: .skipsHiddenFiles) {
                    let data = try Data(contentsOf: url)
                    guard let fields = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
                    for case let ref as String in fields.values where ref.hasPrefix(prefix) {
                        if let id = ref.dropFirst(prefix.count).split(separator: "|").first { saved.insert(String(id)) }
                    }
                }
            }
            for folder in folders where validID(folder.lastPathComponent) && !saved.contains(folder.lastPathComponent) {
                try? fm.removeItem(at: folder)
            }
        } catch { return }
    }

    private static func directory() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        var folder = base.appending(path: "QcMedia", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? folder.setResourceValues(values)
        return folder
    }

    private static func sanitized(_ fileName: String) -> String {
        let trimmed = fileName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleaned = trimmed.replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: "|", with: "-")
        return cleaned.isEmpty || cleaned == "." || cleaned == ".." ? "capture.bin" : cleaned
    }
}
