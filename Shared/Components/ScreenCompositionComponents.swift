import AVFoundation
import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
#if canImport(LocalAuthentication)
import LocalAuthentication
#endif
import CoreImage
import CoreImage.CIFilterBuiltins

/// Composed screen primitives for Screen JSON generated SwiftUI views.
/// Uses the shared QuickCode shell tokens (Brand, ShellMetrics, StatusPill, PortalValueList).

enum QcAccentTone {
    static func color(for accent: String, colorScheme: ColorScheme) -> Color {
        switch accent.lowercased() {
        case "info": return Color.blue
        case "success": return Color.green
        case "warning": return Color.orange
        case "danger": return Color.red
        case "primary": return Brand.action
        default: return Color.primary.opacity(colorScheme == .dark ? 0.35 : 0.22)
        }
    }

    static func fill(for accent: String, colorScheme: ColorScheme) -> Color {
        let tone = color(for: accent, colorScheme: colorScheme)
        if accent.lowercased() == "neutral" || accent.isEmpty {
            return Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04)
        }
        return tone.opacity(colorScheme == .dark ? 0.18 : 0.12)
    }
}

struct QcSummaryCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let subtitle: String
    let badge: String
    var accent: String = "neutral"

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(QcAccentTone.color(for: accent, colorScheme: colorScheme))
                .frame(width: 4)
                .padding(.vertical, 4)
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 10) {
                    Text(title.isEmpty ? "-" : title)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Brand.text(colorScheme))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    if !badge.isEmpty {
                        QcStatusBadge(text: badge, accent: accent)
                    }
                }
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Brand.muted(colorScheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .qcCardBackground(QcAccentTone.fill(for: accent, colorScheme: colorScheme))
    }
}

struct QcMetricCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let value: String
    var format: String = ""
    var currency: String = ""
    var accent: String = "neutral"

    private var formattedValue: String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "-" }
        if format.caseInsensitiveCompare("currency") == .orderedSame {
            let code = currency.trimmingCharacters(in: .whitespacesAndNewlines)
            return code.isEmpty ? trimmed : "\(trimmed) \(code)"
        }
        return trimmed
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(Brand.muted(colorScheme))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Text(formattedValue)
                .font(.headline.weight(.semibold))
                .foregroundStyle(Brand.text(colorScheme))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
        .padding(14)
        .qcCardBackground(QcAccentTone.fill(for: accent, colorScheme: colorScheme))
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(QcAccentTone.color(for: accent, colorScheme: colorScheme))
                .frame(width: 3)
                .padding(.vertical, 10)
                .padding(.leading, 2)
        }
    }
}

struct QcStatusBadge: View {
    @Environment(\.colorScheme) private var colorScheme
    let text: String
    var accent: String = "neutral"

    var body: some View {
        let tone = QcAccentTone.color(for: accent, colorScheme: colorScheme)
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(accent.lowercased() == "neutral" || accent.isEmpty ? Brand.text(colorScheme) : tone)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(tone.opacity(0.18), in: Capsule())
    }
}

struct QcEntityCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let value: String
    var accent: String = "neutral"
    var disabled: Bool = false
    var action: (() -> Void)? = nil

    var body: some View {
        Group {
            if let action {
                Button(action: action) {
                    cardContent(showChevron: true)
                }
                .buttonStyle(.plain)
                .disabled(disabled)
            } else {
                cardContent(showChevron: false)
            }
        }
    }

    private func cardContent(showChevron: Bool) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(QcAccentTone.color(for: accent, colorScheme: colorScheme))
                .frame(width: 3, height: 36)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Brand.muted(colorScheme))
                Text(value.isEmpty ? "-" : value)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Brand.text(colorScheme))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Brand.action)
                    .frame(width: 28, height: 28)
                    .background(Brand.action.opacity(0.16), in: Circle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .qcCardBackground(QcAccentTone.fill(for: accent, colorScheme: colorScheme))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.primary.opacity(showChevron ? 0.14 : 0.08), lineWidth: 1)
        )
    }
}

struct QcSectionGrid<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    let columns: Int
    @ViewBuilder let content: () -> Content

    private var effectiveColumns: [GridItem] {
        let count = max(1, columns)
        if sizeClass == .compact && count >= 3 {
            return [GridItem(.adaptive(minimum: 110), spacing: 10)]
        }
        return Array(repeating: GridItem(.flexible(), spacing: 10), count: min(count, 4))
    }

    var body: some View {
        LazyVGrid(columns: effectiveColumns, alignment: .leading, spacing: 10) {
            content()
        }
    }
}

struct QcActionItem: Identifiable {
    let id: String
    let title: String
    let style: String
    let disabled: Bool
    let busy: Bool
    let perform: () -> Void
}

struct QcActionGroup: View {
    @Environment(\.colorScheme) private var colorScheme
    let items: [QcActionItem]

    var body: some View {
        HStack(spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                let isPrimary = item.style.caseInsensitiveCompare("primary") == .orderedSame
                    || (index == 0 && item.style.isEmpty && !items.contains { $0.style.caseInsensitiveCompare("primary") == .orderedSame })
                let isDestructive = item.style.caseInsensitiveCompare("destructive") == .orderedSame
                Button(action: item.perform) {
                    HStack(spacing: 6) {
                        if item.busy {
                            ProgressView()
                                .controlSize(.small)
                                .tint(isPrimary ? .white : Brand.action)
                        }
                        Text(item.title)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(.horizontal, 14)
                    .foregroundStyle(isPrimary ? Color.white : (isDestructive ? Color.red : Brand.text(colorScheme)))
                    .background(
                        isPrimary
                            ? Brand.action
                            : (isDestructive
                                ? Color.red.opacity(0.18)
                                : Color.primary.opacity(colorScheme == .dark ? 0.11 : 0.06)),
                        in: Capsule()
                    )
                    .overlay(
                        Capsule()
                            .strokeBorder(
                                isPrimary
                                    ? Color.white.opacity(0.28)
                                    : (isDestructive ? Color.red.opacity(0.38) : Color.primary.opacity(0.16)),
                                lineWidth: 1
                            )
                    )
                }
                .buttonStyle(.plain)
                .disabled(item.disabled || item.busy)
                .opacity((item.disabled || item.busy) ? 0.45 : 1.0)
            }
        }
    }
}

struct QcStickyActionBar: View {
    @Environment(\.colorScheme) private var colorScheme
    let items: [QcActionItem]

    var body: some View {
        HStack(spacing: 10) {
            ForEach(items) { item in
                let isPrimary = item.style.caseInsensitiveCompare("primary") == .orderedSame
                let isDestructive = item.style.caseInsensitiveCompare("destructive") == .orderedSame
                Button(action: item.perform) {
                    HStack(spacing: 6) {
                        if item.busy {
                            ProgressView()
                                .controlSize(.small)
                                .tint(isPrimary ? .white : Brand.action)
                        }
                        Text(item.title)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .padding(.horizontal, 12)
                    .foregroundStyle(isPrimary ? Color.white : (isDestructive ? Color.red : Brand.text(colorScheme)))
                    .background(
                        isPrimary
                            ? Brand.action
                            : Color.primary.opacity(colorScheme == .dark ? 0.12 : 0.07),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
                .disabled(item.disabled || item.busy)
                .opacity((item.disabled || item.busy) ? 0.45 : 1.0)
            }
        }
        .padding(.horizontal, ShellMetrics.screenPadding)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }
}

struct QcSectionStateCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let isLoading: Bool
    let errorMessage: String?
    let emptyMessage: String
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !title.isEmpty {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Brand.text(colorScheme))
            }
            if isLoading {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Loading...")
                        .font(.subheadline)
                        .foregroundStyle(Brand.muted(colorScheme))
                }
                .padding(.vertical, 8)
            } else if let errorMessage, !errorMessage.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Retry", action: onRetry)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Brand.action)
                }
                .padding(.vertical, 6)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "tray")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(Brand.muted(colorScheme))
                    Text("No records")
                        .font(.headline)
                        .foregroundStyle(Brand.text(colorScheme))
                    Text(emptyMessage == "No records found." ? "There are no records to show." : emptyMessage)
                        .font(.subheadline)
                        .foregroundStyle(Brand.muted(colorScheme))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.03),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
    }
}

struct QcUnsupportedFeatureBanner: View {
    @Environment(\.colorScheme) private var colorScheme
    let featureName: String
    let detail: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "info.circle")
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(featureName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Brand.text(colorScheme))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Brand.muted(colorScheme))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            Color.orange.opacity(colorScheme == .dark ? 0.16 : 0.10),
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
    }
}

extension Notification.Name {
    static let qcScreenDataInvalidated = Notification.Name("QuickCode.ScreenDataInvalidated")
}

struct QcEntityPickerOption: Identifiable, Hashable {
    let id: String
    let label: String
    let subtitle: String
}

struct QcEntityPickerField: View {
    @Environment(SessionStore.self) private var session
    @Environment(\.colorScheme) private var colorScheme

    let title: String
    let endpointPath: String
    let displayField: String
    let valueField: String
    let minSearchLength: Int
    let isRequired: Bool
    let errorText: String?
    @Binding var selectedValue: String
    @Binding var selectedLabel: String

    @State private var query: String = ""
    @State private var results: [QcEntityPickerOption] = []
    @State private var isSearching: Bool = false
    @State private var searchError: String? = nil
    @State private var searchTask: Task<Void, Never>? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Brand.text(colorScheme))
                if isRequired {
                    Text("*")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.red)
                }
            }

            if !selectedValue.isEmpty {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(selectedLabel.isEmpty ? selectedValue : selectedLabel)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Brand.text(colorScheme))
                        if !selectedLabel.isEmpty && selectedLabel != selectedValue {
                            Text(selectedValue)
                                .font(.caption)
                                .foregroundStyle(Brand.muted(colorScheme))
                        }
                    }
                    Spacer(minLength: 8)
                    Button {
                        selectedValue = ""
                        selectedLabel = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Brand.muted(colorScheme))
                    }
                    .buttonStyle(.plain)
                }
                .padding(12)
                .background(
                    Brand.action.opacity(colorScheme == .dark ? 0.18 : 0.10),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
            }

            TextField("Search...", text: $query)
                .textFieldStyle(.plain)
                .padding(12)
                .background(
                    Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.05),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
                .onChange(of: query) { _, newValue in
                    triggerSearch(newValue)
                }

            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.count < minSearchLength {
                if minSearchLength > 0 {
                    Text("Enter at least \(minSearchLength) characters to search.")
                        .font(.caption)
                        .foregroundStyle(Brand.muted(colorScheme))
                }
            } else if isSearching {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Searching...")
                        .font(.caption)
                        .foregroundStyle(Brand.muted(colorScheme))
                }
            } else if let searchError {
                HStack(spacing: 8) {
                    Text(searchError)
                        .font(.caption)
                        .foregroundStyle(.red)
                    Button("Retry") { triggerSearch(query) }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Brand.action)
                }
            } else if results.isEmpty {
                Text("No matching records found.")
                    .font(.caption)
                    .foregroundStyle(Brand.muted(colorScheme))
            } else {
                VStack(spacing: 4) {
                    ForEach(results.prefix(8)) { option in
                        Button {
                            selectedValue = option.id
                            selectedLabel = option.label
                            query = ""
                            results = []
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(option.label)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(Brand.text(colorScheme))
                                    if !option.subtitle.isEmpty {
                                        Text(option.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(Brand.muted(colorScheme))
                                    }
                                }
                                Spacer()
                                if selectedValue == option.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Brand.action)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(
                                Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.03),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if let errorText, !errorText.isEmpty {
                Text(errorText)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .onDisappear {
            searchTask?.cancel()
        }
    }

    private func triggerSearch(_ raw: String) {
        searchTask?.cancel()
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= minSearchLength else {
            results = []
            searchError = nil
            isSearching = false
            return
        }
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 180_000_000)
            guard !Task.isCancelled else { return }
            await runLookup(trimmed)
        }
    }

    @MainActor
    private func runLookup(_ term: String) async {
        isSearching = true
        searchError = nil
        do {
            let encoded = term.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            let sep = endpointPath.contains("?") ? "&" : "?"
            let data = try await session.pathData("\(endpointPath)\(sep)search=\(encoded)")
            let records = QcRecordReader.decodeArray(data)
            results = records.compactMap { record in
                let val = QcRecordReader.stringValue(record, key: valueField)
                let label = QcRecordReader.stringValue(record, key: displayField)
                guard !val.isEmpty || !label.isEmpty else { return nil }
                return QcEntityPickerOption(
                    id: val.isEmpty ? label : val,
                    label: label.isEmpty ? val : label,
                    subtitle: val == label ? "" : val
                )
            }
            isSearching = false
        } catch {
            searchError = PortalErrors.record(error)
            isSearching = false
        }
    }
}

struct QcSheetFormErrorBanner: View {
    @Environment(\.colorScheme) private var colorScheme
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Brand.text(colorScheme))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            Color.red.opacity(colorScheme == .dark ? 0.20 : 0.10),
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
    }
}

struct QcOutboxMutation: Codable, Identifiable, Sendable {
    let id: UUID
    let screenId: String
    let path: String
    let method: String
    let bodyJSON: String
    let conflictPolicy: String
    let createdAt: Date
    var lastError: String?
}

@MainActor
@Observable
final class QcOfflineOutboxStore {
    static let shared = QcOfflineOutboxStore()

    private(set) var queue: [QcOutboxMutation] = []
    private(set) var isFlushing: Bool = false

    var pendingCount: Int { queue.count }

    private let cacheFolder: URL
    private let outboxFile: URL

    private init() {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        cacheFolder = base.appendingPathComponent("QuickCodeScreenCache", isDirectory: true)
        outboxFile = cacheFolder.appendingPathComponent("outbox.json")
        try? FileManager.default.createDirectory(at: cacheFolder, withIntermediateDirectories: true)
        loadOutboxFromDisk()
    }

    func saveCachedData(_ data: Data, key: String) {
        let file = cacheFolder.appendingPathComponent(safeCacheFileName(key))
        try? data.write(to: file, options: .atomic)
    }

    func loadCachedData(key: String) -> Data? {
        let file = cacheFolder.appendingPathComponent(safeCacheFileName(key))
        return try? Data(contentsOf: file)
    }

    func enqueue(screenId: String, path: String, method: String, body: [String: Any], conflictPolicy: String = "ManualReview") {
        let bodyData = (try? JSONSerialization.data(withJSONObject: body)) ?? Data("{}".utf8)
        let bodyJSON = String(data: bodyData, encoding: .utf8) ?? "{}"
        let item = QcOutboxMutation(
            id: UUID(),
            screenId: screenId,
            path: path,
            method: method,
            bodyJSON: bodyJSON,
            conflictPolicy: conflictPolicy,
            createdAt: Date(),
            lastError: nil
        )
        queue.append(item)
        saveOutboxToDisk()
    }

    func flush(using session: SessionStore) async -> Int {
        guard !isFlushing, !queue.isEmpty else { return 0 }
        isFlushing = true
        defer { isFlushing = false }

        var synced = 0
        var remaining: [QcOutboxMutation] = []
        for var item in queue {
            do {
                let rawBody = (try? JSONSerialization.jsonObject(with: Data(item.bodyJSON.utf8))) as? [String: Any] ?? [:]
                _ = try await session.pathJSON(item.path, method: item.method, body: rawBody)
                synced += 1
            } catch {
                item.lastError = PortalErrors.record(error)
                remaining.append(item)
            }
        }
        queue = remaining
        saveOutboxToDisk()
        if synced > 0 {
            NotificationCenter.default.post(name: .qcScreenDataInvalidated, object: nil, userInfo: ["screenId": "outbox"])
        }
        return synced
    }

    static func isOfflineError(_ error: Error) -> Bool {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotConnectToHost, .cannotFindHost, .dataNotAllowed:
                return true
            default:
                return false
            }
        }
        return false
    }

    private func loadOutboxFromDisk() {
        guard let data = try? Data(contentsOf: outboxFile),
              let decoded = try? JSONDecoder().decode([QcOutboxMutation].self, from: data) else {
            return
        }
        queue = decoded
    }

    private func saveOutboxToDisk() {
        if let data = try? JSONEncoder().encode(queue) {
            try? data.write(to: outboxFile, options: .atomic)
        }
    }

    private func safeCacheFileName(_ key: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let cleaned = key.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" }
        return String(cleaned.prefix(80)) + ".cache.json"
    }
}

struct QcOfflineSyncBanner: View {
    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let store = QcOfflineOutboxStore.shared
        if store.pendingCount > 0 {
            HStack(spacing: 10) {
                Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                    .foregroundStyle(Brand.action)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Offline outbox: \(store.pendingCount) pending")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Brand.text(colorScheme))
                    Text("Will sync automatically when back online.")
                        .font(.caption)
                        .foregroundStyle(Brand.muted(colorScheme))
                }
                Spacer(minLength: 8)
                Button(store.isFlushing ? "..." : "Sync") {
                    Task {
                        let synced = await store.flush(using: session)
                        toast.show(synced > 0 ? "Synced \(synced) pending action(s)." : "Could not send pending actions.")
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(Brand.action)
                .disabled(store.isFlushing)
            }
            .padding(12)
            .background(
                Brand.action.opacity(colorScheme == .dark ? 0.16 : 0.10),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
        }
    }
}

struct QcUploadedAttachment: Identifiable, Hashable {
    let id: UUID
    let fileName: String
    let mimeType: String
    let sizeBytes: Int
}

// PhotosPicker grants access to the selected item only, independently of camera access.
private struct QcPhotoLibraryButton<Label: View>: View {
    let onSelection: (String?) -> Void
    @ViewBuilder let label: () -> Label
    @State private var selected: PhotosPickerItem?
    @State private var loading = false

    var body: some View {
        PhotosPicker(selection: $selected, matching: .images) {
            if loading { ProgressView() } else { label() }
        }
        .disabled(loading)
        .task(id: selected) {
            guard let selected else { return }
            loading = true
            defer { loading = false; self.selected = nil }
            let data = try? await selected.loadTransferable(type: Data.self)
            guard !Task.isCancelled else { return }
            guard let data, let image = UIImage(data: data), let jpeg = image.jpegData(compressionQuality: 0.85) else {
                onSelection(nil)
                return
            }
            onSelection(QcMediaStore.save(data: jpeg, fileName: "photo-\(UUID().uuidString.prefix(8)).jpg", mimeType: "image/jpeg"))
        }
    }
}

struct QcAttachmentPanel: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let sources: [String]
    let onUpload: (_ fileName: String, _ base64Data: String, _ mimeType: String) async throws -> Void

    @State private var showFileImporter: Bool = false
    @State private var showCameraCapture: Bool = false
    @State private var allowedTypes: [UTType] = [.data, .image, .pdf]
    @State private var uploading: Bool = false
    @State private var uploadError: String? = nil
    @State private var attachments: [QcUploadedAttachment] = []
    @State private var lastPendingPayload: (String, String, String)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title.isEmpty ? "Attachments" : title)
                    .font(.headline)
                    .foregroundStyle(Brand.text(colorScheme))
                Spacer()
                if uploading {
                    ProgressView().controlSize(.small)
                }
            }

            HStack(spacing: 8) {
                ForEach(sources.isEmpty ? ["file"] : sources, id: \.self) { src in
                    Group {
                        if ["gallery", "photolibrary"].contains(src.lowercased()) {
                            QcPhotoLibraryButton { ref in
                                lastPendingPayload = nil
                                guard let ref else {
                                    uploadError = "Could not load the selected photo."
                                    return
                                }
                                Task { await uploadMedia(ref, fallbackName: "photo.jpg", fallbackMime: "image/jpeg") }
                            } label: { sourceLabelView(src) }
                        } else {
                            Button { openPicker(for: src) } label: { sourceLabelView(src) }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(uploading)
                }
            }

            if let uploadError {
                HStack(spacing: 8) {
                    Text(uploadError)
                        .font(.caption)
                        .foregroundStyle(.red)
                    Spacer(minLength: 4)
                    if let retryPayload = lastPendingPayload {
                        Button("Retry") {
                            Task { await performUpload(fileName: retryPayload.0, base64: retryPayload.1, mimeType: retryPayload.2) }
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Brand.action)
                    }
                }
            }

            if attachments.isEmpty {
                Text("No attachments uploaded yet.")
                    .font(.caption)
                    .foregroundStyle(Brand.muted(colorScheme))
            } else {
                VStack(spacing: 6) {
                    ForEach(attachments) { item in
                        HStack(spacing: 8) {
                            Image(systemName: "paperclip")
                                .foregroundStyle(Brand.action)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.fileName)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(Brand.text(colorScheme))
                                    .lineLimit(1)
                                Text("\(item.mimeType) · \(max(1, item.sizeBytes / 1024)) KB")
                                    .font(.caption2)
                                    .foregroundStyle(Brand.muted(colorScheme))
                            }
                            Spacer()
                        }
                        .padding(10)
                        .background(
                            Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.03),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: allowedTypes, allowsMultipleSelection: false) { result in
            handleFileSelection(result)
        }
        .sheet(isPresented: $showCameraCapture) {
            QcSystemCameraPicker { image in
                showCameraCapture = false
                guard let data = image.jpegData(compressionQuality: 0.85),
                      let ref = QcMediaStore.save(
                        data: data,
                        fileName: "photo-\(UUID().uuidString.prefix(8)).jpg",
                        mimeType: "image/jpeg"
                      ) else {
                    uploadError = "Could not keep the captured photo."
                    return
                }
                Task { await uploadMedia(ref, fallbackName: "photo.jpg", fallbackMime: "image/jpeg") }
            } onCancel: {
                showCameraCapture = false
            }
        }
    }

    private func sourceLabelView(_ source: String) -> some View {
        Label(sourceLabel(source), systemImage: sourceSymbol(source))
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .foregroundStyle(Brand.text(colorScheme))
            .background(Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.06), in: Capsule())
    }

    private func openPicker(for source: String) {
        lastPendingPayload = nil
        uploadError = nil
        switch source.lowercased() {
        case "document":
            Task { await scanDocument() }
            return
        case "camera":
            Task { await captureCamera() }
            return
        default:
            allowedTypes = [.data, .image, .pdf]
        }
        showFileImporter = true
    }

    @MainActor
    private func scanDocument() async {
        guard let payload = await QcDocumentScan.present() else {
            uploadError = "Document scan was cancelled or unavailable."
            return
        }
        await uploadMedia(payload, fallbackName: "scan.pdf", fallbackMime: "application/pdf")
    }

    @MainActor
    private func captureCamera() async {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            uploadError = "Camera unavailable on this device."
            return
        }
        let status = await QcPermissionCenter.request(.camera)
        guard status == .authorized else {
            uploadError = "Camera permission is required to take a photo."
            return
        }
        showCameraCapture = true
    }

    @MainActor
    private func uploadMedia(_ ref: String, fallbackName: String, fallbackMime: String) async {
        defer { QcMediaStore.discardTemporary(ref) }
        guard let item = QcMediaStore.item(for: ref), let data = QcMediaStore.data(for: ref) else {
            uploadError = "Could not read the captured file."
            return
        }
        await performUpload(
            fileName: item.fileName.isEmpty ? fallbackName : item.fileName,
            base64: data.base64EncodedString(),
            mimeType: item.mimeType.isEmpty ? fallbackMime : item.mimeType,
            sizeBytes: data.count
        )
    }

    private func handleFileSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            uploadError = error.localizedDescription
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                let mime = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
                let base64 = data.base64EncodedString()
                Task { await performUpload(fileName: url.lastPathComponent, base64: base64, mimeType: mime, sizeBytes: data.count) }
            } catch {
                uploadError = "Could not read file: \(error.localizedDescription)"
            }
        }
    }

    @MainActor
    private func performUpload(fileName: String, base64: String, mimeType: String, sizeBytes: Int = 0) async {
        lastPendingPayload = (fileName, base64, mimeType)
        uploading = true
        uploadError = nil
        do {
            try await onUpload(fileName, base64, mimeType)
            attachments.insert(
                QcUploadedAttachment(id: UUID(), fileName: fileName, mimeType: mimeType, sizeBytes: sizeBytes > 0 ? sizeBytes : base64.count),
                at: 0
            )
            lastPendingPayload = nil
            uploading = false
        } catch {
            uploadError = PortalErrors.record(error)
            uploading = false
        }
    }

    private func sourceLabel(_ src: String) -> String {
        switch src.lowercased() {
        case "camera": return "Camera"
        case "gallery", "photolibrary": return "Gallery"
        case "document": return "Scan"
        default: return "File"
        }
    }

    private func sourceSymbol(_ src: String) -> String {
        switch src.lowercased() {
        case "camera": return "camera"
        case "gallery", "photolibrary": return "photo"
        case "document": return "doc.viewfinder"
        default: return "doc"
        }
    }
}

struct QcTakePhotoSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let onCapture: (String) -> Void

    @State private var showPicker = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(Brand.action)
                    .frame(width: 72, height: 72)
                    .background(Brand.action.opacity(0.14), in: Circle())

                Text(title.isEmpty ? "Take Photo" : title)
                    .font(.title3.weight(.semibold))

                Text("Take a photo or choose one from your library. It stays on this device until you save.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button {
                        Task {
                            guard await QcPermissionCenter.request(.camera) == .authorized else {
                                dismiss()
                                return
                            }
                            showPicker = true
                        }
                    } label: {
                        Label("Capture Photo", systemImage: "camera.fill")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Brand.action)
                }

                QcPhotoLibraryButton { ref in
                    if let ref { onCapture(ref) }
                    dismiss()
                } label: {
                    Label("Choose from Photos", systemImage: "photo.on.rectangle")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)

                Spacer(minLength: 0)
            }
            .padding(20)
            .navigationTitle("Camera")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showPicker) {
                QcSystemCameraPicker { image in
                    showPicker = false
                    guard let data = image.jpegData(compressionQuality: 0.85),
                          let ref = QcMediaStore.save(
                            data: data,
                            fileName: "photo-\(UUID().uuidString.prefix(8)).jpg",
                            mimeType: "image/jpeg"
                          ) else {
                        dismiss()
                        return
                    }
                    onCapture(ref)
                    dismiss()
                } onCancel: {
                    showPicker = false
                    dismiss()
                }
            }
        }
    }
}

struct QcQrScannerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let onScanned: (String) -> Void

    @State private var codeInput: String = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                QcPermissionGate(
                    kinds: [.camera],
                    title: "Camera access",
                    message: "The camera is used only to scan a QR code on this screen. You can also type the code."
                ) {
                    QcLiveQrCamera { code in
                        onScanned(code)
                        dismiss()
                    }
                    .frame(maxWidth: .infinity, minHeight: 240)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                Text("Or enter the code manually.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                TextField("QR / Barcode value", text: $codeInput)
                    .textFieldStyle(.roundedBorder)
                Spacer()
            }
            .padding(ShellMetrics.screenPadding)
            .navigationTitle(title.isEmpty ? "QR Scanner" : title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        let trimmed = codeInput.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !trimmed.isEmpty {
                            onScanned(trimmed)
                            dismiss()
                        }
                    }
                    .disabled(codeInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

struct QcChartBarItem: Identifiable {
    let id: String
    let label: String
    let value: Double
    let display: String
}

struct QcMetricChartCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let items: [QcChartBarItem]

    private var maxValue: Double {
        max(items.map(\.value).max() ?? 1, 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !title.isEmpty {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Brand.text(colorScheme))
            }
            if items.isEmpty {
                Text("No chart data available.")
                    .font(.caption)
                    .foregroundStyle(Brand.muted(colorScheme))
            } else {
                VStack(spacing: 8) {
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(item.label)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(Brand.text(colorScheme))
                                Spacer()
                                Text(item.display)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Brand.muted(colorScheme))
                            }
                            GeometryReader { proxy in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(Color.primary.opacity(colorScheme == .dark ? 0.12 : 0.08))
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(Brand.action)
                                        .frame(width: max(8, proxy.size.width * CGFloat(max(0, item.value) / maxValue)))
                                }
                            }
                            .frame(height: 10)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
    }
}

enum QcRecordReader {
    static func decodeObject(_ data: Data) -> [String: Any] {
        guard let json = try? JSONSerialization.jsonObject(with: data) else { return [:] }
        if let dict = json as? [String: Any] {
            if let value = dict["value"] as? [String: Any] { return value }
            if let items = dict["items"] as? [[String: Any]], let first = items.first { return first }
            return dict
        }
        if let list = json as? [[String: Any]], let first = list.first {
            return first
        }
        return [:]
    }

    static func decodeArray(_ data: Data) -> [[String: Any]] {
        guard let json = try? JSONSerialization.jsonObject(with: data) else { return [] }
        if let list = json as? [[String: Any]] {
            return list
        }
        if let dict = json as? [String: Any] {
            if let items = dict["items"] as? [[String: Any]] { return items }
            if let value = dict["value"] as? [[String: Any]] { return value }
            if let dataArr = dict["data"] as? [[String: Any]] { return dataArr }
        }
        return []
    }

    static func stringValue(_ record: [String: Any], key: String) -> String {
        if let exact = record[key] {
            return stringify(exact)
        }
        for (k, v) in record where k.caseInsensitiveCompare(key) == .orderedSame {
            return stringify(v)
        }
        return ""
    }

    static func rawValue(_ record: [String: Any], key: String) -> Any? {
        if let exact = record[key] { return exact }
        for (k, v) in record where k.caseInsensitiveCompare(key) == .orderedSame {
            return v
        }
        return nil
    }

    static func stringify(_ value: Any) -> String {
        if value is NSNull { return "" }
        if let str = value as? String { return str }
        if let num = value as? NSNumber {
            if CFGetTypeID(num) == CFBooleanGetTypeID() {
                return num.boolValue ? "true" : "false"
            }
            return num.stringValue
        }
        return String(describing: value)
    }

    static func isTruthy(_ value: Any?) -> Bool {
        guard let value, !(value is NSNull) else { return false }
        if let number = value as? NSNumber { return number.doubleValue != 0 }
        if let string = value as? String { return !string.isEmpty }
        return true
    }

    static func equals(_ lhs: Any?, _ rhs: Any?) -> Bool {
        if lhs == nil && rhs == nil { return true }
        guard let lhs, let rhs else { return false }
        if let lb = lhs as? Bool, let rb = rhs as? Bool { return lb == rb }
        if let ln = lhs as? NSNumber, let rn = rhs as? NSNumber,
           CFGetTypeID(ln) == CFBooleanGetTypeID() || CFGetTypeID(rn) == CFBooleanGetTypeID() {
            return ln.boolValue == rn.boolValue
        }
        if let ld = toDouble(lhs), let rd = toDouble(rhs) { return ld == rd }
        // One service returns PendingPayment, another PENDING_PAYMENT.
        let left = stringify(lhs), right = stringify(rhs)
        return left.caseInsensitiveCompare(right) == .orderedSame
            || left.replacingOccurrences(of: "_", with: "").caseInsensitiveCompare(right.replacingOccurrences(of: "_", with: "")) == .orderedSame
    }

    static func chartItems(record: [String: Any], fields: [String]) -> [QcChartBarItem] {
        fields.compactMap { key in
            guard let raw = rawValue(record, key: key) else { return nil }
            let num = toDouble(raw) ?? 0
            return QcChartBarItem(id: key, label: key, value: num, display: stringify(raw))
        }
    }

    private static func toDouble(_ value: Any) -> Double? {
        if let d = value as? Double { return d }
        if let i = value as? Int { return Double(i) }
        if let n = value as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID() { return n.doubleValue }
        if let s = value as? String { return Double(s) }
        return nil
    }
}

struct QcChipOption: Identifiable, Hashable {
    let id: String
    let title: String
}

struct QcSearchBar: View {
    @Binding var text: String
    var placeholder: String = "Search"

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField(placeholder, text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct QcFilterChips: View {
    @Binding var selection: String
    var multi: Bool = false
    let options: [QcChipOption]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options) { opt in
                    let active = isSelected(opt.id)
                    Button {
                        toggle(opt.id)
                    } label: {
                        Text(opt.title)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .foregroundStyle(active ? Color.white : Color.primary)
                            .background(
                                active ? Brand.action : Color.primary.opacity(0.08),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func isSelected(_ id: String) -> Bool {
        if multi {
            return Set(selection.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }).contains(id)
        }
        return selection == id
    }

    private func toggle(_ id: String) {
        if multi {
            var parts = Set(selection.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty })
            if parts.contains(id) { parts.remove(id) } else { parts.insert(id) }
            selection = parts.sorted().joined(separator: ",")
        } else {
            selection = id
        }
    }
}

struct QcShortcutPicker: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var selection: String
    var title: String = ""
    let options: [QcChipOption]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !title.isEmpty {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Brand.text(colorScheme))
            }
            ForEach(options) { opt in
                let active = selectedSet.contains(opt.id)
                Button {
                    toggle(opt.id)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: active ? "checkmark.circle.fill" : "plus.circle")
                            .foregroundStyle(active ? Brand.action : Brand.muted(colorScheme))
                        Text(opt.title)
                            .font(.body.weight(.medium))
                            .foregroundStyle(Brand.text(colorScheme))
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .background(
                        Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var selectedSet: Set<String> {
        Set(selection.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty })
    }

    private func toggle(_ id: String) {
        var parts = selectedSet
        if parts.contains(id) { parts.remove(id) } else { parts.insert(id) }
        selection = parts.sorted().joined(separator: ",")
    }
}

struct QcEmptyState: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    var subtitle: String = ""
    var icon: String = "tray"
    var actionTitle: String = ""
    var disabled: Bool = false
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(Brand.muted(colorScheme))
            Text(title.isEmpty ? "No results" : title)
                .font(.headline)
                .foregroundStyle(Brand.text(colorScheme))
                .multilineTextAlignment(.center)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Brand.muted(colorScheme))
                    .multilineTextAlignment(.center)
            }
            if let action, !actionTitle.isEmpty {
                Button(actionTitle, action: action)
                    .font(.subheadline.weight(.semibold))
                    .disabled(disabled)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(
            Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.03),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
    }
}

struct QcShiftHeader: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    var subtitle: String = ""
    var value: String = ""
    var badge: String = ""
    var accent: String = "primary"
    var actionTitle: String = ""
    var disabled: Bool = false
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title.isEmpty ? "Shift" : title)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(Brand.text(colorScheme))
                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(Brand.muted(colorScheme))
                    }
                }
                Spacer(minLength: 8)
                if !badge.isEmpty {
                    QcStatusBadge(text: badge, accent: accent)
                }
            }
            if !value.isEmpty {
                Text(value)
                    .font(.title2.weight(.bold).monospacedDigit())
                    .foregroundStyle(QcAccentTone.color(for: accent, colorScheme: colorScheme))
            }
            if let action, !actionTitle.isEmpty {
                Button(action: action) {
                    Label(actionTitle, systemImage: "qrcode.viewfinder")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.borderedProminent)
                .tint(Brand.action)
                .disabled(disabled)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .qcCardBackground(QcAccentTone.fill(for: accent, colorScheme: colorScheme))
    }
}

struct QcReservationMap: View {
    @Environment(\.colorScheme) private var colorScheme
    var title: String = ""
    var rows: [GatewayRow]
    @Binding var selectedIds: String
    var format: String = "auditorium"
    var multiple: Bool = true

    private var selected: Set<String> {
        Set(selectedIds.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !title.isEmpty {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Brand.text(colorScheme))
            }
            if rows.isEmpty {
                Text("No units available")
                    .font(.subheadline)
                    .foregroundStyle(Brand.muted(colorScheme))
            } else {
                if let coordinates = positionedRows {
                    ScrollView(.horizontal) {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(coordinates.keys.sorted(by: { $0.localizedStandardCompare($1) == .orderedAscending }), id: \.self) { key in
                                HStack(spacing: 6) {
                                    Text(key).font(.caption.bold()).frame(minWidth: 22)
                                    let line = coordinates[key] ?? [:]
                                    ForEach(0...maxColumn, id: \.self) { column in
                                        if let unit = line[column] {
                                            cell(unit).frame(width: 44)
                                        } else {
                                            Color.clear.frame(width: 44, height: 44)
                                        }
                                    }
                                }
                            }
                        }
                    }
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 6)], spacing: 6) {
                        ForEach(rows) { unit in cell(unit) }
                    }
                }
                HStack {
                    Label("Available", systemImage: "circle")
                    Label("Selected", systemImage: "checkmark.circle.fill")
                    Label("Unavailable", systemImage: "xmark.circle")
                }
                .font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .qcCardBackground(Color.primary.opacity(0.06))
        .onChange(of: rows, initial: true) { _, updated in
            let available = Set(updated.filter(isAvailable).map(\.id))
            let valid = selected.intersection(available)
            if valid != selected { selectedIds = valid.sorted().joined(separator: ",") }
        }
    }

    private func field(_ unit: GatewayRow, _ keys: [String]) -> String {
        for key in keys {
            let text = QcRowProjector.string(unit, key: key).trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty { return text }
        }
        return ""
    }

    private func column(_ unit: GatewayRow) -> Int? {
        Int(field(unit, ["column", "columnNumber", "columnIndex", "seatNumber", "column_number", "column_index", "seat_number"]))
    }

    private var maxColumn: Int {
        (rows.compactMap(column).max() ?? 1) - (rows.contains { column($0) == 0 } ? 0 : 1)
    }

    // Empty coordinates preserve aisles even if the server returns a different ordering.
    private var positionedRows: [String: [Int: GatewayRow]]? {
        let offset = rows.contains { column($0) == 0 } ? 0 : 1
        var result: [String: [Int: GatewayRow]] = [:]
        for unit in rows {
            let key = field(unit, ["row", "rowLabel", "rowNumber", "rowIndex", "row_label", "row_number", "row_index"])
            guard !key.isEmpty, let index = column(unit), (offset...128).contains(index),
                  result[key]?[index - offset] == nil else { return nil }
            result[key, default: [:]][index - offset] = unit
        }
        return result
    }

    private func cell(_ unit: GatewayRow) -> some View {
        let enabled = isAvailable(unit)
        let active = enabled && selected.contains(unit.id)
        return Button {
            toggle(unit.id, blocked: !enabled)
        } label: {
            VStack(spacing: 2) {
                Image(systemName: active ? "checkmark.circle.fill" : enabled ? "circle" : "xmark.circle")
                Text(unitLabel(unit)).lineLimit(1).minimumScaleFactor(0.65)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(active ? Color.white : enabled ? Brand.text(colorScheme) : Brand.muted(colorScheme))
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(active ? Brand.action : enabled ? Brand.action.opacity(0.15) : Color.primary.opacity(0.06),
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(unitLabel(unit))
        .accessibilityValue(active ? "Selected" : enabled ? "Available" : "Unavailable")
    }

    private func unitLabel(_ row: GatewayRow) -> String {
        for key in ["LABEL", "SEAT", "TABLE", "CODE", "NAME", "VEHICLE"] {
            let value = QcRowProjector.string(row, key: key)
            if !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return value
            }
        }
        return row.title.isEmpty ? row.id : row.title
    }

    private func isAvailable(_ row: GatewayRow) -> Bool {
        let status = field(row, ["status", "state", "availability", "durum"]).lowercased()
        let flag = field(row, ["isAvailable", "is_available", "available"]).lowercased()
        if !flag.isEmpty && !["true", "1", "yes"].contains(flag) { return false }
        if status.isEmpty { return !flag.isEmpty }
        return ["free", "available", "open", "müsait", "musait", "boş"].contains(status)
    }

    private func toggle(_ id: String, blocked: Bool) {
        guard !blocked else { return }
        var next = selected
        if next.contains(id) {
            next.remove(id)
        } else if multiple {
            next.insert(id)
        } else {
            next = [id]
        }
        selectedIds = next.sorted().joined(separator: ",")
    }
}

struct QcCalendarMonth: View {
    @Environment(\.colorScheme) private var colorScheme
    var title: String = ""
    @Binding var selectedDate: String
    var markedDays: [Int] = []

    private var calendar: Calendar { Calendar.current }
    private var monthDate: Date {
        parseDate(selectedDate) ?? Date()
    }

    var body: some View {
        let days = monthGrid(for: monthDate)
        let marked = Set(markedDays)
        VStack(alignment: .leading, spacing: 10) {
            Text(title.isEmpty ? monthTitle(monthDate) : title)
                .font(.headline)
                .foregroundStyle(Brand.text(colorScheme))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                ForEach(Array(["S", "M", "T", "W", "T", "F", "S"].enumerated()), id: \.offset) { _, label in
                    Text(label)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Brand.muted(colorScheme))
                        .frame(maxWidth: .infinity)
                }
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    if let day {
                        let key = isoDate(year: calendar.component(.year, from: monthDate), month: calendar.component(.month, from: monthDate), day: day)
                        let selected = selectedDate == key
                        Button {
                            selectedDate = key
                        } label: {
                            VStack(spacing: 3) {
                                Text("\(day)")
                                    .font(.caption.weight(selected ? .bold : .medium))
                                    .foregroundStyle(selected ? Color.white : Brand.text(colorScheme))
                                Circle()
                                    .fill(marked.contains(day) ? (selected ? Color.white.opacity(0.9) : Brand.action) : Color.clear)
                                    .frame(width: 5, height: 5)
                            }
                            .frame(maxWidth: .infinity, minHeight: 34)
                            .background(
                                selected ? Brand.action : Color.primary.opacity(0.04),
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear.frame(minHeight: 34)
                    }
                }
            }
        }
        .padding(14)
        .background(
            Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.03),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
    }

    static func markedDayNumbers(from rows: [GatewayRow]) -> [Int] {
        let cal = Calendar.current
        var days = Set<Int>()
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate, .withDashSeparatorInDate]
        for row in rows {
            let candidates = [row.subtitle] + row.fields.map(\.text)
            for raw in candidates {
                let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { continue }
                if let date = formatter.date(from: String(trimmed.prefix(10))) {
                    days.insert(cal.component(.day, from: date))
                    continue
                }
                if let day = Int(trimmed), (1...31).contains(day) {
                    days.insert(day)
                }
            }
        }
        return days.sorted()
    }

    private func monthGrid(for date: Date) -> [Int?] {
        let comps = calendar.dateComponents([.year, .month], from: date)
        guard let start = calendar.date(from: comps) else { return [] }
        let weekday = calendar.component(.weekday, from: start) // 1=Sun
        let range = calendar.range(of: .day, in: .month, for: start) ?? 1..<31
        var cells: [Int?] = Array(repeating: nil, count: weekday - 1)
        for day in range { cells.append(day) }
        while cells.count % 7 != 0 { cells.append(nil) }
        return cells
    }

    private func monthTitle(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }

    private func parseDate(_ raw: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate, .withDashSeparatorInDate]
        return formatter.date(from: String(raw.prefix(10)))
    }

    private func isoDate(year: Int, month: Int, day: Int) -> String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }
}

struct QcShortcutTile: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    var icon: String = "square.grid.2x2"
    var disabled: Bool = false
    var action: (() -> Void)? = nil

    var body: some View {
        Group {
            if let action {
                Button(action: action) { content }.buttonStyle(.plain).disabled(disabled)
            } else {
                content
            }
        }
    }

    private var content: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Brand.action)
                .frame(width: 40, height: 40)
                .background(Brand.action.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            Text(title.isEmpty ? "Shortcut" : title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Brand.text(colorScheme))
                .lineLimit(2)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 78)
        .padding(10)
        .background(
            Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
    }
}

struct QcShortcutGrid<Content: View>: View {
    let columns: Int
    @ViewBuilder let content: () -> Content

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: max(2, min(columns, 4))), spacing: 10) {
            content()
        }
    }
}

struct QcAccentCardList: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let rows: [GatewayRow]
    var accent: String = "neutral"

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !title.isEmpty {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Brand.text(colorScheme))
            }
            ForEach(rows) { row in
                HStack(alignment: .top, spacing: 12) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(QcAccentTone.color(for: accent, colorScheme: colorScheme))
                        .frame(width: 3, height: 36)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(row.title.isEmpty ? "Item" : row.title)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Brand.text(colorScheme))
                        if !row.subtitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(row.subtitle)
                                .font(.subheadline)
                                .foregroundStyle(Brand.muted(colorScheme))
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(
                    QcAccentTone.fill(for: accent, colorScheme: colorScheme),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
            }
        }
    }
}

enum QcDeviceGate {
    @MainActor
    static func authenticate(reason: String, allowDeviceCredential: Bool = false) async -> Bool {
        #if canImport(LocalAuthentication)
        let context = LAContext()
        let policy: LAPolicy = allowDeviceCredential ? .deviceOwnerAuthentication : .deviceOwnerAuthenticationWithBiometrics
        if !allowDeviceCredential { context.localizedFallbackTitle = "" }
        guard !Task.isCancelled, context.canEvaluatePolicy(policy, error: nil) else { return false }
        do {
            let granted = try await context.evaluatePolicy(policy, localizedReason: reason)
            return granted && !Task.isCancelled
        } catch {
            return false
        }
        #else
        return false
        #endif
    }
}

/// Projected list row produced from Screen JSON itemTemplate bindings.
struct QcTemplatedRow: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    var description: String = ""
    var badge: String = ""
    var trailing: String = ""
    var image: String = ""
    var group: String = ""
    var accent: String = "neutral"
}

enum QcRowProjector {
    static func string(_ row: GatewayRow, key: String) -> String {
        // Screen definitions use column names (LOGO_URL), the API returns camel case (logoUrl).
        func plain(_ name: String) -> String { name.replacingOccurrences(of: "_", with: "").lowercased() }
        let wanted = plain(key)
        return row.fields.first { plain($0.id) == wanted }?.text ?? ""
    }

    /// Filters loaded rows by the text the user typed. Every visible value of a row is searched.
    static func matching(_ rows: [GatewayRow], query: String) -> [GatewayRow] {
        let wanted = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !wanted.isEmpty else { return rows }
        return rows.filter { row in
            row.title.localizedStandardContains(wanted) || row.fields.contains { field in
                field.kind == .text && !field.id.lowercased().hasSuffix("id") && field.text.localizedStandardContains(wanted)
            }
        }
    }

    /// Replaces API timestamps inside a text with a short local date.
    static func readable(_ text: String) -> String {
        guard text.contains("T"),
              let pattern = try? NSRegularExpression(pattern: "(\\d{4}-\\d{2}-\\d{2})T\\d{2}:\\d{2}[0-9:.]*(Z|[+-]\\d{2}:\\d{2})?") else { return text }
        var result = text
        for match in pattern.matches(in: text, range: NSRange(text.startIndex..., in: text)).reversed() {
            guard let whole = Range(match.range, in: result), let day = Range(match.range(at: 1), in: result) else { continue }
            let date = QcFieldBinding.date(from: String(result[day]))
            result.replaceSubrange(whole, with: date.formatted(date: .abbreviated, time: .omitted))
        }
        return result
    }

    static func format(_ value: String, format: String?, currency: String?) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        let kind = (format ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch kind {
        case "date", "datetime":
            return readable(trimmed)
        case "currency":
            if let amount = Double(trimmed.replacingOccurrences(of: ",", with: "")) {
                let code = (currency ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let formatter = NumberFormatter()
                formatter.numberStyle = .currency
                if !code.isEmpty { formatter.currencyCode = code }
                return formatter.string(from: NSNumber(value: amount)) ?? trimmed
            }
            return trimmed
        case "number":
            if let amount = Double(trimmed.replacingOccurrences(of: ",", with: "")) {
                let formatter = NumberFormatter()
                formatter.numberStyle = .decimal
                return formatter.string(from: NSNumber(value: amount)) ?? trimmed
            }
            return trimmed
        case "percent":
            if let amount = Double(trimmed.replacingOccurrences(of: ",", with: "")) {
                let formatter = NumberFormatter()
                formatter.numberStyle = .percent
                formatter.maximumFractionDigits = 1
                return formatter.string(from: NSNumber(value: amount)) ?? trimmed
            }
            return trimmed
        default:
            return trimmed
        }
    }
}

struct QcItemTemplateCardList: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.qcScreenStyle) private var style
    @Environment(\.dynamicTypeSize) private var typeSize
    enum Layout { case list, gridList, groupedList, timeline }
    let title: String
    let rows: [QcTemplatedRow]
    var accent: String = "neutral"
    var layout: Layout = .list
    var columns: Int = 2
    var onSelect: ((QcTemplatedRow) -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !title.isEmpty {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Brand.text(colorScheme))
            }
            switch layout {
            case .gridList:
                let count = typeSize.isAccessibilitySize ? 1 : columns
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .top), count: count), spacing: 12) {
                    ForEach(rows) { row in entry(row) }
                }
            case .groupedList:
                let groups = Dictionary(grouping: rows, by: \.group)
                ForEach(groups.keys.sorted(), id: \.self) { key in
                    if !key.isEmpty { Text(key).font(.subheadline.bold()).foregroundStyle(.secondary) }
                    ForEach(groups[key] ?? []) { row in entry(row) }
                }
            case .timeline:
                ForEach(rows) { row in
                    HStack(alignment: .top, spacing: 10) {
                        VStack(spacing: 3) {
                            Circle().fill(Brand.action).frame(width: 11, height: 11)
                            if row.id != rows.last?.id {
                                Rectangle().fill(.secondary.opacity(0.3)).frame(width: 2)
                            }
                        }.padding(.top, 14)
                        entry(row)
                    }.fixedSize(horizontal: false, vertical: true)
                }
            case .list:
                ForEach(rows) { row in entry(row) }
            }
        }
    }

    @ViewBuilder
    private func entry(_ row: QcTemplatedRow) -> some View {
        let tone = row.accent.isEmpty ? accent : row.accent
        if let onSelect {
            Button { onSelect(row) } label: { rowContent(row, tone: tone) }.buttonStyle(.plain)
        } else {
            rowContent(row, tone: tone)
        }
    }

    @ViewBuilder
    private func rowContent(_ row: QcTemplatedRow, tone: String) -> some View {
        let layout = self.layout == .gridList
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        layout {
            if !row.image.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                QcTemplatedRowImage(url: row.image, expanded: self.layout == .gridList)
            } else if self.layout == .list {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(QcAccentTone.color(for: tone, colorScheme: colorScheme))
                    .frame(width: 3, height: 36)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(row.title.isEmpty ? "Item" : QcRowProjector.readable(row.title))
                    .font(style.titleFont.weight(.semibold))
                    .foregroundStyle(Brand.text(colorScheme))
                if !row.subtitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(QcRowProjector.readable(row.subtitle))
                        .font(.subheadline)
                        .foregroundStyle(Brand.muted(colorScheme))
                        .lineLimit(3)
                }
                if !row.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(QcRowProjector.readable(row.description))
                        .font(.caption)
                        .foregroundStyle(Brand.muted(colorScheme))
                }
            }
            Spacer(minLength: 0)
            if !row.trailing.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(row.trailing)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Brand.text(colorScheme))
            }
            if !row.badge.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(row.badge)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        QcAccentTone.fill(for: tone, colorScheme: colorScheme),
                        in: Capsule()
                    )
                    .foregroundStyle(QcAccentTone.color(for: tone, colorScheme: colorScheme))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .qcCardBackground(QcAccentTone.fill(for: tone, colorScheme: colorScheme))
    }
}

struct QcTemplatedRowImage: View {
    let url: String
    var expanded = false

    var body: some View {
        Color.clear
            .aspectRatio(3.0 / 4.0, contentMode: .fit)
            .frame(width: expanded ? nil : 56, height: expanded ? nil : 76)
            .overlay { photo }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var photo: some View {
        Group {
            if let link = remoteMediaURL(url).flatMap(URL.init(string:)) {
                AsyncImage(url: link) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }

    }

    private var placeholder: some View {
        ZStack {
            Color.primary.opacity(0.08)
            Image(systemName: "photo")
                .font(.title3)
                .foregroundStyle(.secondary)
        }
    }
}

enum QcFieldBinding {
    static func text(from value: Int) -> String { String(value) }
    static func text(from value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(value)
    }

    static func int(from text: String, fallback: Int) -> Int {
        Int(text.trimmingCharacters(in: .whitespacesAndNewlines)) ?? fallback
    }

    static func double(from text: String, fallback: Double) -> Double {
        Double(text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")) ?? fallback
    }

    static func date(from text: String) -> Date {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return Date() }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withFullDate]
        if let parsed = iso.date(from: String(trimmed.prefix(10))) { return parsed }
        let day = DateFormatter()
        day.calendar = Calendar(identifier: .gregorian)
        day.locale = Locale(identifier: "en_US_POSIX")
        day.dateFormat = "yyyy-MM-dd"
        return day.date(from: String(trimmed.prefix(10))) ?? Date()
    }

    static func isoDate(_ date: Date) -> String {
        let day = DateFormatter()
        day.calendar = Calendar(identifier: .gregorian)
        day.locale = Locale(identifier: "en_US_POSIX")
        day.dateFormat = "yyyy-MM-dd"
        return day.string(from: date)
    }
}

struct QcImageGallery: View {
    let url: String

    var body: some View {
        Group {
            if let link = URL(string: url), !url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                AsyncImage(url: link) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        ContentUnavailableView("Image unavailable", systemImage: "photo")
                    default:
                        ProgressView()
                    }
                }
            } else {
                ContentUnavailableView("Image unavailable", systemImage: "photo")
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 220)
        .clipped()
        .background(Color.primary.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct QcQrCodeView: View {
    let payload: String

    var body: some View {
        VStack(spacing: 10) {
            if let image = Self.image(from: payload) {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 188, height: 188)
                    .padding(12)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                ContentUnavailableView("QR unavailable", systemImage: "qrcode")
            }
        }
        .frame(maxWidth: .infinity)
    }

    private static func image(from payload: String) -> UIImage? {
        let text = payload.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 8, y: 8))
        let context = CIContext()
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
