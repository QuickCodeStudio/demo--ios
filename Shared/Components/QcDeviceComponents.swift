import ObjectiveC
import SwiftUI
import AVFoundation
import Contacts
import ContactsUI
import CoreBluetooth
import CoreLocation
import EventKit
import MapKit
import PDFKit
import Photos
import PhotosUI
import Speech
import UIKit
import VisionKit
#if canImport(CoreNFC)
import CoreNFC
#endif

// MARK: - Permission gate (just-in-time, rationale-first)

enum QcPermissionKind: String {
    case camera
    case microphone
    case speechRecognition
    case locationWhenInUse
    case photoLibrary
    case contacts
    case calendar
    case bluetooth
    case nfc
}

enum QcPermissionStatus: Equatable {
    case authorized
    case notDetermined
    case denied
    case restricted
}

enum QcPermissionCenter {
    static func status(for kind: QcPermissionKind) -> QcPermissionStatus {
        switch kind {
        case .camera:
            switch AVCaptureDevice.authorizationStatus(for: .video) {
            case .authorized: return .authorized
            case .notDetermined: return .notDetermined
            case .denied: return .denied
            case .restricted: return .restricted
            @unknown default: return .denied
            }
        case .microphone:
            switch AVAudioSession.sharedInstance().recordPermission {
            case .granted: return .authorized
            case .undetermined: return .notDetermined
            case .denied: return .denied
            @unknown default: return .denied
            }
        case .speechRecognition:
            switch SFSpeechRecognizer.authorizationStatus() {
            case .authorized: return .authorized
            case .notDetermined: return .notDetermined
            case .denied: return .denied
            case .restricted: return .restricted
            @unknown default: return .denied
            }
        case .locationWhenInUse:
            switch CLLocationManager().authorizationStatus {
            case .authorizedAlways, .authorizedWhenInUse: return .authorized
            case .notDetermined: return .notDetermined
            case .denied: return .denied
            case .restricted: return .restricted
            @unknown default: return .denied
            }
        case .photoLibrary:
            switch PHPhotoLibrary.authorizationStatus(for: .readWrite) {
            case .authorized, .limited: return .authorized
            case .notDetermined: return .notDetermined
            case .denied: return .denied
            case .restricted: return .restricted
            @unknown default: return .denied
            }
        case .contacts:
            switch CNContactStore.authorizationStatus(for: .contacts) {
            case .authorized, .limited: return .authorized
            case .notDetermined: return .notDetermined
            case .denied: return .denied
            case .restricted: return .restricted
            @unknown default: return .denied
            }
        case .calendar:
            switch EKEventStore.authorizationStatus(for: .event) {
            case .authorized, .fullAccess, .writeOnly: return .authorized
            case .notDetermined: return .notDetermined
            case .denied: return .denied
            case .restricted: return .restricted
            @unknown default: return .denied
            }
        case .bluetooth:
            switch CBCentralManager.authorization {
            case .allowedAlways: return .authorized
            case .notDetermined: return .notDetermined
            case .denied: return .denied
            case .restricted: return .restricted
            @unknown default: return .denied
            }
        case .nfc:
            #if canImport(CoreNFC)
            return NFCNDEFReaderSession.readingAvailable ? .authorized : .restricted
            #else
            return .restricted
            #endif
        }
    }

    static func request(_ kind: QcPermissionKind) async -> QcPermissionStatus {
        switch kind {
        case .camera:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            return granted ? .authorized : .denied
        case .microphone:
            return await withCheckedContinuation { cont in
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    cont.resume(returning: granted ? .authorized : .denied)
                }
            }
        case .speechRecognition:
            return await withCheckedContinuation { cont in
                SFSpeechRecognizer.requestAuthorization { status in
                    switch status {
                    case .authorized: cont.resume(returning: .authorized)
                    case .notDetermined: cont.resume(returning: .notDetermined)
                    case .denied: cont.resume(returning: .denied)
                    case .restricted: cont.resume(returning: .restricted)
                    @unknown default: cont.resume(returning: .denied)
                    }
                }
            }
        case .locationWhenInUse:
            return await QcLocationAuthBroker.shared.requestWhenInUse()
        case .photoLibrary:
            let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            switch status {
            case .authorized, .limited: return .authorized
            case .notDetermined: return .notDetermined
            case .denied: return .denied
            case .restricted: return .restricted
            @unknown default: return .denied
            }
        case .contacts:
            let granted = (try? await CNContactStore().requestAccess(for: .contacts)) == true
            return granted ? .authorized : .denied
        case .calendar:
            let store = EKEventStore()
            do {
                if #available(iOS 17.0, *) {
                    let granted = try await store.requestWriteOnlyAccessToEvents()
                    return granted ? .authorized : .denied
                }
                let granted = try await store.requestAccess(to: .event)
                return granted ? .authorized : .denied
            } catch {
                return .denied
            }
        case .bluetooth:
            return await QcBluetoothAuthBroker.shared.request()
        case .nfc:
            return status(for: .nfc)
        }
    }

    static func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

@MainActor
final class QcLocationAuthBroker: NSObject, CLLocationManagerDelegate {
    static let shared = QcLocationAuthBroker()
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<QcPermissionStatus, Never>?

    private override init() {
        super.init()
        manager.delegate = self
    }

    func requestWhenInUse() async -> QcPermissionStatus {
        let current = manager.authorizationStatus
        switch current {
        case .authorizedAlways, .authorizedWhenInUse:
            return .authorized
        case .denied:
            return .denied
        case .restricted:
            return .restricted
        case .notDetermined:
            break
        @unknown default:
            return .denied
        }
        return await withCheckedContinuation { cont in
            continuation = cont
            manager.requestWhenInUseAuthorization()
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            guard let continuation else { return }
            let status: QcPermissionStatus
            switch manager.authorizationStatus {
            case .authorizedAlways, .authorizedWhenInUse: status = .authorized
            case .denied: status = .denied
            case .restricted: status = .restricted
            case .notDetermined: return
            @unknown default: status = .denied
            }
            self.continuation = nil
            continuation.resume(returning: status)
        }
    }
}

struct QcPermissionGate<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let kinds: [QcPermissionKind]
    let title: String
    let message: String
    @ViewBuilder let content: () -> Content

    @State private var statuses: [QcPermissionKind: QcPermissionStatus] = [:]
    @State private var requesting = false

    private var allAuthorized: Bool {
        kinds.allSatisfy { (statuses[$0] ?? .notDetermined) == .authorized }
    }

    private var anyDenied: Bool {
        kinds.contains { let s = statuses[$0] ?? .notDetermined; return s == .denied || s == .restricted }
    }

    var body: some View {
        Group {
            if allAuthorized {
                content()
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Brand.text(colorScheme))
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(Brand.muted(colorScheme))
                        .fixedSize(horizontal: false, vertical: true)
                    if anyDenied {
                        Button("Open Settings") { QcPermissionCenter.openAppSettings() }
                            .font(.subheadline.weight(.semibold))
                        Text("Permission was denied. Enable it in Settings, then return here.")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    } else {
                        Button(requesting ? "Requesting..." : "Continue") {
                            Task { await requestAll() }
                        }
                        .font(.subheadline.weight(.semibold))
                        .disabled(requesting)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
            }
        }
        .onAppear { refresh() }
    }

    private func refresh() {
        var next: [QcPermissionKind: QcPermissionStatus] = [:]
        for kind in kinds { next[kind] = QcPermissionCenter.status(for: kind) }
        statuses = next
    }

    @MainActor
    private func requestAll() async {
        requesting = true
        defer { requesting = false }
        for kind in kinds {
            if (statuses[kind] ?? .notDetermined) == .notDetermined {
                statuses[kind] = await QcPermissionCenter.request(kind)
            }
        }
        refresh()
    }
}

// MARK: - Camera

struct QcCameraCapture: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var value: String
    var title: String = "Take Photo"

    @State private var showPicker = false
    @State private var captureError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.isEmpty ? "Camera" : title)
                .font(.headline)
                .foregroundStyle(Brand.text(colorScheme))
            if !value.isEmpty {
                Text(QcMediaStore.displayName(value))
                    .font(.caption)
                    .foregroundStyle(Brand.muted(colorScheme))
                    .lineLimit(2)
            }
            if let captureError { Text(captureError).font(.caption).foregroundStyle(.red) }
            QcPermissionGate(
                kinds: [.camera],
                title: "Camera access",
                message: "Camera is used only for this capture. Nothing is uploaded until you confirm an action on the screen."
            ) {
                Button {
                    guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
                        captureError = "Camera unavailable on this device."
                        return
                    }
                    captureError = nil
                    showPicker = true
                } label: {
                    Label("Capture Photo", systemImage: "camera.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(Brand.action)
            }
        }
        .padding(14)
        .background(
            Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.03),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .sheet(isPresented: $showPicker) {
            QcSystemCameraPicker { image in
                if let data = image.jpegData(compressionQuality: 0.85),
                   let ref = QcMediaStore.save(
                    data: data,
                    fileName: "photo-\(UUID().uuidString.prefix(8)).jpg",
                    mimeType: "image/jpeg"
                   ) {
                    value = ref
                } else {
                    captureError = "Could not save the new photo. Please try again."
                }
                showPicker = false
            } onCancel: {
                showPicker = false
            }
        }
    }
}

struct QcSystemCameraPicker: UIViewControllerRepresentable {
    let onCapture: (UIImage) -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        picker.allowsEditing = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onCapture: onCapture, onCancel: onCancel) }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let onCapture: (UIImage) -> Void
        let onCancel: () -> Void
        init(onCapture: @escaping (UIImage) -> Void, onCancel: @escaping () -> Void) {
            self.onCapture = onCapture
            self.onCancel = onCancel
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { onCancel() }
        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                onCapture(image)
            } else {
                onCancel()
            }
        }
    }
}

// MARK: - Map + Location

struct QcMapPin: Identifiable {
    let id: String
    let title: String
    let coordinate: CLLocationCoordinate2D
}

struct QcMapViewPanel: View {
    @Environment(\.colorScheme) private var colorScheme
    var title: String = "Map"
    @Binding var selectedCoordinate: String
    var pins: [QcMapPin] = []
    /// The visitor's own position, when the screen asks for it separately from the selected place.
    var userCoordinate: String = ""

    /// Automatic framing shows every pin.
    @State private var position: MapCameraPosition = .automatic

    private var selectedPin: QcMapPin? {
        guard let selected = Self.parseCoordinate(selectedCoordinate) else { return nil }
        return pins.first { abs($0.coordinate.latitude - selected.latitude) < 0.000_01 && abs($0.coordinate.longitude - selected.longitude) < 0.000_01 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.isEmpty ? "Map" : title)
                .font(.headline)
                .foregroundStyle(Brand.text(colorScheme))
            MapReader { proxy in
                Map(position: $position) {
                    ForEach(pins) { pin in
                        Marker(pin.title, coordinate: pin.coordinate)
                            .tint(pin.id == selectedPin?.id ? Brand.action : Color.red)
                    }
                    if let user = Self.parseCoordinate(userCoordinate) {
                        Marker("You", systemImage: "person.fill", coordinate: user)
                            .tint(.green)
                    }
                    if selectedPin == nil, let selected = Self.parseCoordinate(selectedCoordinate) {
                        Marker("Selected", coordinate: selected)
                            .tint(Brand.action)
                    }
                }
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .onTapGesture { location in
                    if pins.count > 1 {
                        // Several places: a tap picks the place under the finger, never an empty spot.
                        let near = pins.compactMap { pin -> (QcMapPin, CGFloat)? in
                            guard let point = proxy.convert(pin.coordinate, to: .local) else { return nil }
                            return (pin, hypot(point.x - location.x, point.y - location.y))
                        }.min { $0.1 < $1.1 }
                        if let near, near.1 < 44 { selectedCoordinate = Self.text(near.0.coordinate) }
                    } else if let coord = proxy.convert(location, from: .local) {
                        selectedCoordinate = Self.text(coord)
                    }
                }
            }
            if !selectedCoordinate.isEmpty {
                Text("Selected: \(selectedPin?.title ?? selectedCoordinate)")
                    .font(.caption)
                    .foregroundStyle(Brand.muted(colorScheme))
            }
        }
        .padding(14)
        .background(
            Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.03),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .onAppear { center(on: selectedCoordinate) }
        .onChange(of: selectedCoordinate) { _, next in withAnimation { center(on: next) } }
        .onChange(of: userCoordinate) { _, next in withAnimation { center(on: next) } }
    }

    private func center(on raw: String) {
        guard let coordinate = Self.parseCoordinate(raw) else { return }
        position = .region(MKCoordinateRegion(center: coordinate, span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)))
    }

    static func text(_ coordinate: CLLocationCoordinate2D) -> String {
        String(format: "%.6f,%.6f", locale: Locale(identifier: "en_US_POSIX"), coordinate.latitude, coordinate.longitude)
    }

    /// Reads "latitude,longitude" and the WKT form "POINT(longitude latitude)".
    static func parseCoordinate(_ raw: String) -> CLLocationCoordinate2D? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let isPoint = text.uppercased().hasPrefix("POINT")
        let body = isPoint
            ? text.dropFirst(5).trimmingCharacters(in: CharacterSet(charactersIn: "() "))
            : text
        let parts = body.split(separator: isPoint ? " " : ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard parts.count == 2, let first = Double(parts[0]), let second = Double(parts[1]) else { return nil }
        let coordinate = CLLocationCoordinate2D(latitude: isPoint ? second : first, longitude: isPoint ? first : second)
        return CLLocationCoordinate2DIsValid(coordinate) ? coordinate : nil
    }

    /// Each field is read on its own. A coordinate never spans two fields, except latitude + longitude columns.
    static func coordinate(of row: GatewayRow) -> CLLocationCoordinate2D? {
        for field in row.fields {
            if let found = parseCoordinate(field.text) { return found }
        }
        func number(_ names: [String]) -> Double? {
            row.fields.first { names.contains($0.id.lowercased()) }.flatMap { Double($0.text) }
        }
        guard let latitude = number(["latitude", "lat"]), let longitude = number(["longitude", "lng", "lon"]) else { return nil }
        let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        return CLLocationCoordinate2DIsValid(coordinate) ? coordinate : nil
    }

    static func coordinateText(of row: GatewayRow) -> String { coordinate(of: row).map(text) ?? "" }

    /// Distance label for a list row. Empty until both positions are known.
    static func distance(from origin: String, to row: GatewayRow) -> String {
        guard let origin = parseCoordinate(origin), let target = coordinate(of: row) else { return "" }
        let meters = CLLocation(latitude: origin.latitude, longitude: origin.longitude)
            .distance(from: CLLocation(latitude: target.latitude, longitude: target.longitude))
        return Measurement(value: meters, unit: UnitLength.meters).formatted(.measurement(width: .abbreviated, usage: .road))
    }

    static func pins(from rows: [GatewayRow]) -> [QcMapPin] {
        rows.enumerated().compactMap { index, row in
            guard let coord = coordinate(of: row) else { return nil }
            return QcMapPin(id: row.id.isEmpty ? "pin-\(index)" : row.id, title: row.title.isEmpty ? "Pin" : row.title, coordinate: coord)
        }
    }
}

@MainActor
final class QcLocationFixer: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var coordinateText: String = ""
    @Published var errorText: String? = nil
    @Published var isLocating = false
    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestFix() {
        guard !isLocating else { return }
        errorText = nil
        isLocating = true
        manager.requestLocation()
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        Task { @MainActor in
            isLocating = false
            coordinateText = QcMapViewPanel.text(loc.coordinate)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        let code = (error as? CLError)?.code
        Task { @MainActor in
            isLocating = false
            errorText = switch code {
            case .denied: "Location access is off. Turn it on in Settings to use your location."
            case .network: "Your location could not be found. Check your connection and try again."
            default: "Your location could not be found right now. Try again in a moment."
            }
        }
    }
}

struct QcLocationPicker: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var value: String
    var title: String = "Location"

    @StateObject private var fixer = QcLocationFixer()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.isEmpty ? "Location" : title)
                .font(.headline)
                .foregroundStyle(Brand.text(colorScheme))
            Text(value.isEmpty ? "No location selected" : value)
                .font(.subheadline)
                .foregroundStyle(Brand.muted(colorScheme))
            QcPermissionGate(
                kinds: [.locationWhenInUse],
                title: "Location access",
                message: "Location is requested only when you tap Use Current Location. QuickCode uses when-in-use access, not background tracking."
            ) {
                Button {
                    fixer.requestFix()
                } label: {
                    HStack(spacing: 8) {
                        if fixer.isLocating { ProgressView() } else { Image(systemName: "location.fill") }
                        Text(fixer.isLocating ? "Finding your location" : fixer.errorText == nil ? "Use Current Location" : "Try Again")
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .disabled(fixer.isLocating)
                .buttonStyle(.borderedProminent)
                .tint(Brand.action)
            }
            if let err = fixer.errorText {
                Text(err).font(.caption).foregroundStyle(.red)
            }
        }
        .padding(14)
        .background(
            Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.03),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .onChange(of: fixer.coordinateText) { _, next in
            if !next.isEmpty { value = next }
        }
    }
}

// MARK: - Signature

struct QcSignaturePad: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var value: String
    var title: String = "Signature"

    @State private var strokes: [[CGPoint]] = []
    @State private var current: [CGPoint] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title.isEmpty ? "Signature" : title)
                    .font(.headline)
                    .foregroundStyle(Brand.text(colorScheme))
                Spacer()
                Button("Clear") {
                    strokes = []
                    current = []
                    value = ""
                }
                .font(.caption.weight(.semibold))
            }
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.15), lineWidth: 1)
                .background(
                    Color.primary.opacity(colorScheme == .dark ? 0.05 : 0.02),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
                .frame(height: 160)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { drag in
                            current.append(drag.location)
                        }
                        .onEnded { _ in
                            if !current.isEmpty {
                                strokes.append(current)
                                current = []
                                value = Self.persist(strokes: strokes)
                            }
                        }
                )
                .overlay {
                    Canvas { ctx, _ in
                        for stroke in strokes + (current.isEmpty ? [] : [current]) {
                            guard let first = stroke.first else { continue }
                            var path = Path()
                            path.move(to: first)
                            for point in stroke.dropFirst() { path.addLine(to: point) }
                            ctx.stroke(path, with: .color(Brand.text(colorScheme)), lineWidth: 2)
                        }
                    }
                    .allowsHitTesting(false)
                }
            Text(value.isEmpty ? "Sign above" : "Signature captured")
                .font(.caption)
                .foregroundStyle(Brand.muted(colorScheme))
        }
        .onChange(of: strokes.count) { _, _ in
            if strokes.isEmpty { value = "" }
        }
        .padding(14)
        .background(
            Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.03),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
    }

    private static func persist(strokes: [[CGPoint]]) -> String {
        guard !strokes.isEmpty else { return "" }
        let size = CGSize(width: 600, height: 240)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            UIColor.black.setStroke()
            ctx.cgContext.setLineWidth(3)
            ctx.cgContext.setLineCap(.round)
            ctx.cgContext.setLineJoin(.round)
            let maxX = max(strokes.flatMap { $0 }.map(\.x).max() ?? 1, 1)
            let maxY = max(strokes.flatMap { $0 }.map(\.y).max() ?? 1, 1)
            let scaleX = (size.width - 24) / maxX
            let scaleY = (size.height - 24) / maxY
            for stroke in strokes {
                guard let first = stroke.first else { continue }
                ctx.cgContext.beginPath()
                ctx.cgContext.move(to: CGPoint(x: 12 + first.x * scaleX, y: 12 + first.y * scaleY))
                for point in stroke.dropFirst() {
                    ctx.cgContext.addLine(to: CGPoint(x: 12 + point.x * scaleX, y: 12 + point.y * scaleY))
                }
                ctx.cgContext.strokePath()
            }
        }
        guard let data = image.pngData() else { return "" }
        return QcMediaStore.save(data: data, fileName: "signature.png", mimeType: "image/png") ?? ""
    }
}

// MARK: - Voice

@MainActor
final class QcSpeechSession: NSObject, ObservableObject {
    @Published var transcript: String = ""
    @Published var isListening = false
    @Published var errorText: String? = nil

    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))

    func start() {
        errorText = nil
        guard let recognizer, recognizer.isAvailable else {
            errorText = "Speech recognition is not available on this device."
            return
        }
        stop()
        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        request = req

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [.duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            errorText = error.localizedDescription
            return
        }

        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            req.append(buffer)
        }
        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            errorText = error.localizedDescription
            return
        }
        isListening = true
        task = recognizer.recognitionTask(with: req) { [weak self] result, error in
            Task { @MainActor in
                if let result {
                    self?.transcript = result.bestTranscription.formattedString
                    if result.isFinal { self?.stop() }
                }
                if let error {
                    self?.errorText = error.localizedDescription
                    self?.stop()
                }
            }
        }
    }

    func stop() {
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        request?.endAudio()
        task?.cancel()
        task = nil
        request = nil
        isListening = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

struct QcVoiceAction: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var value: String
    var title: String = "Voice"
    var onFinal: ((String) -> Void)? = nil

    @StateObject private var session = QcSpeechSession()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.isEmpty ? "Voice" : title)
                .font(.headline)
                .foregroundStyle(Brand.text(colorScheme))
            Text(value.isEmpty ? "Tap Start, then speak a short command." : value)
                .font(.subheadline)
                .foregroundStyle(Brand.muted(colorScheme))
                .fixedSize(horizontal: false, vertical: true)
            QcPermissionGate(
                kinds: [.microphone, .speechRecognition],
                title: "Microphone & speech",
                message: "Mic and speech recognition are requested only when you start listening. Audio is processed for this screen action and is not kept after you stop."
            ) {
                HStack(spacing: 10) {
                    Button {
                        if session.isListening {
                            session.stop()
                            if !session.transcript.isEmpty {
                                value = session.transcript
                                onFinal?(session.transcript)
                            }
                        } else {
                            session.start()
                        }
                    } label: {
                        Label(session.isListening ? "Stop" : "Start Listening", systemImage: session.isListening ? "stop.fill" : "waveform")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(session.isListening ? .red : Brand.action)
                }
            }
            if let err = session.errorText {
                Text(err).font(.caption).foregroundStyle(.red)
            }
        }
        .padding(14)
        .background(
            Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.03),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .onChange(of: session.transcript) { _, next in
            if !next.isEmpty { value = next }
        }
        .onDisappear { session.stop() }
    }
}

// MARK: - Shared capture chrome

private struct QcDeviceCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let value: String
    let emptyHint: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Brand.text(colorScheme))
            Text(value.isEmpty ? emptyHint : QcMediaStore.displayName(value))
                .font(.subheadline)
                .foregroundStyle(Brand.muted(colorScheme))
                .fixedSize(horizontal: false, vertical: true)
            content()
        }
        .padding(14)
        .background(
            Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.03),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
    }
}

enum QcTopController {
    @MainActor
    static func current() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.first?.windows.first
        var controller = window?.rootViewController
        while let presented = controller?.presentedViewController {
            controller = presented
        }
        return controller
    }

    @MainActor
    static func present(_ controller: UIViewController) -> Bool {
        guard let host = current() else { return false }
        host.present(controller, animated: true)
        return true
    }
}

// MARK: - Document scanner

enum QcDocumentScan {
    @MainActor
    static func present() async -> String? {
        guard VNDocumentCameraViewController.isSupported else { return nil }
        let status = await QcPermissionCenter.request(.camera)
        guard status == .authorized else { return nil }
        return await withCheckedContinuation { continuation in
            let picker = VNDocumentCameraViewController()
            let coordinator = QcDocumentScanCoordinator { payload in
                continuation.resume(returning: payload)
            }
            picker.delegate = coordinator
            objc_setAssociatedObject(picker, &QcDocumentScanCoordinator.assocKey, coordinator, .OBJC_ASSOCIATION_RETAIN)
            if !QcTopController.present(picker) {
                continuation.resume(returning: nil)
            }
        }
    }

    static func pdfReference(from scan: VNDocumentCameraScan) -> String? {
        let document = PDFDocument()
        for index in 0..<scan.pageCount {
            if let page = PDFPage(image: scan.imageOfPage(at: index)) {
                document.insert(page, at: document.pageCount)
            }
        }
        guard document.pageCount > 0, let data = document.dataRepresentation() else { return nil }
        let name = "scan-\(UUID().uuidString.prefix(8)).pdf"
        return QcMediaStore.save(data: data, fileName: name, mimeType: "application/pdf")
    }
}

private final class QcDocumentScanCoordinator: NSObject, VNDocumentCameraViewControllerDelegate {
    static var assocKey: UInt8 = 0
    let onFinish: (String?) -> Void
    private var finished = false

    init(onFinish: @escaping (String?) -> Void) {
        self.onFinish = onFinish
    }

    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
        finish(controller, payload: QcDocumentScan.pdfReference(from: scan))
    }

    func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
        finish(controller, payload: nil)
    }

    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
        finish(controller, payload: nil, failed: true)
    }

    private func finish(_ controller: VNDocumentCameraViewController, payload: String?, failed: Bool = false) {
        guard !finished else { return }
        finished = true
        controller.dismiss(animated: true) {
            self.onFinish(failed ? nil : payload)
        }
    }
}

struct QcDocumentScanner: View {
    @Binding var value: String
    var title: String = "Scan Document"
    @State private var busy = false
    @State private var errorText: String?

    var body: some View {
        QcDeviceCard(title: title.isEmpty ? "Scan Document" : title, value: value, emptyHint: "Scan one or more pages. The PDF stays on this device until a save action uploads it.") {
            QcPermissionGate(
                kinds: [.camera],
                title: "Camera access",
                message: "The camera is used only to scan documents on this screen."
            ) {
                Button {
                    Task { await scan() }
                } label: {
                    Label(busy ? "Scanning..." : "Scan Document", systemImage: "doc.viewfinder")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(Brand.action)
                .disabled(busy || !VNDocumentCameraViewController.isSupported)
            }
            if !VNDocumentCameraViewController.isSupported {
                Text("Document scanning needs a physical camera.")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            if let errorText {
                Text(errorText).font(.caption).foregroundStyle(.red)
            }
        }
    }

    @MainActor
    private func scan() async {
        busy = true
        errorText = nil
        defer { busy = false }
        if let payload = await QcDocumentScan.present() {
            value = payload
        } else if VNDocumentCameraViewController.isSupported {
            errorText = "Document scan was cancelled or the camera could not finish the scan."
        } else {
            errorText = "Document scanning needs a physical camera."
        }
    }
}

// MARK: - Contact picker

enum QcContactPick {
    @MainActor
    static func present() async -> String? {
        let contact: CNContact? = await withCheckedContinuation { continuation in
            let picker = CNContactPickerViewController()
            let coordinator = QcContactPickerCoordinator { contact in
                continuation.resume(returning: contact)
            }
            picker.delegate = coordinator
            picker.predicateForEnablingContact = NSPredicate(value: true)
            picker.displayedPropertyKeys = [
                CNContactGivenNameKey,
                CNContactFamilyNameKey,
                CNContactPhoneNumbersKey,
                CNContactEmailAddressesKey
            ]
            objc_setAssociatedObject(picker, &QcContactPickerCoordinator.assocKey, coordinator, .OBJC_ASSOCIATION_RETAIN)
            if !QcTopController.present(picker) {
                continuation.resume(returning: nil)
            }
        }
        guard let contact else { return nil }
        return await payload(from: contact)
    }

    static func payload(from contact: CNContact) async -> String {
        var resolved = contact
        let missingPhone = !contact.isKeyAvailable(CNContactPhoneNumbersKey) || contact.phoneNumbers.isEmpty
        let missingEmail = !contact.isKeyAvailable(CNContactEmailAddressesKey) || contact.emailAddresses.isEmpty
        if missingPhone || missingEmail {
            let status = await QcPermissionCenter.request(.contacts)
            if status == .authorized {
                let keys: [CNKeyDescriptor] = [
                    CNContactFormatter.descriptorForRequiredKeys(for: .fullName),
                    CNContactPhoneNumbersKey as CNKeyDescriptor,
                    CNContactEmailAddressesKey as CNKeyDescriptor
                ]
                if let fetched = try? CNContactStore().unifiedContact(withIdentifier: contact.identifier, keysToFetch: keys) {
                    resolved = fetched
                }
            }
        }
        let name = CNContactFormatter.string(from: resolved, style: .fullName) ?? ""
        let phone = resolved.isKeyAvailable(CNContactPhoneNumbersKey)
            ? (resolved.phoneNumbers.first?.value.stringValue ?? "")
            : ""
        let email = resolved.isKeyAvailable(CNContactEmailAddressesKey)
            ? ((resolved.emailAddresses.first?.value as String?) ?? "")
            : ""
        return [name, phone, email].map(escape).joined(separator: "|")
    }

    private static func escape(_ value: String) -> String {
        value.replacingOccurrences(of: "|", with: "%7C")
    }
}

private final class QcContactPickerCoordinator: NSObject, CNContactPickerDelegate {
    static var assocKey: UInt8 = 0
    let onFinish: (CNContact?) -> Void
    private var finished = false

    init(onFinish: @escaping (CNContact?) -> Void) {
        self.onFinish = onFinish
    }

    func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
        finish(picker, contact: contact)
    }

    func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
        finish(picker, contact: nil)
    }

    private func finish(_ picker: CNContactPickerViewController, contact: CNContact?) {
        guard !finished else { return }
        finished = true
        picker.dismiss(animated: true) {
            self.onFinish(contact)
        }
    }
}

struct QcContactPicker: View {
    @Binding var value: String
    var title: String = "Pick Contact"
    @State private var busy = false

    var body: some View {
        QcDeviceCard(title: title.isEmpty ? "Pick Contact" : title, value: value, emptyHint: "Choose a person. Name, phone, and email stay on this screen until you save.") {
            Button {
                Task { await pick() }
            } label: {
                Label(busy ? "Opening..." : "Choose Contact", systemImage: "person.crop.circle")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .tint(Brand.action)
            .disabled(busy)
        }
    }

    @MainActor
    private func pick() async {
        busy = true
        defer { busy = false }
        if let payload = await QcContactPick.present() {
            value = payload
        }
    }
}

// MARK: - NFC

enum QcNfcRead {
    @MainActor
    static func present(identifierOnly: Bool = false) async -> String? {
        #if canImport(CoreNFC)
        guard NFCNDEFReaderSession.readingAvailable else { return nil }
        return await QcNfcBroker.shared.scan(identifierOnly: identifierOnly)
        #else
        return nil
        #endif
    }
}

#if canImport(CoreNFC)
@MainActor
final class QcNfcBroker: NSObject, NFCNDEFReaderSessionDelegate, NFCTagReaderSessionDelegate {
    static let shared = QcNfcBroker()
    private var continuation: CheckedContinuation<String?, Never>?
    private var active: NFCReaderSession?
    private var requestID: UUID?

    func scan(identifierOnly: Bool) async -> String? {
        // Core NFC owns one foreground session. Never redirect a pending read to another caller.
        guard active == nil, !Task.isCancelled else { return nil }
        let id = UUID()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                let reader: NFCReaderSession
                if identifierOnly {
                    let config = NFCTagReaderSession.Configuration(pollingOption: [.iso14443, .iso15693])
                    reader = NFCTagReaderSession(configuration: config, delegate: self, queue: .main)
                } else {
                    reader = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
                }
                self.continuation = continuation
                self.requestID = id
                self.active = reader
                reader.alertMessage = "Hold the iPhone near one tag."
                reader.begin()
            }
        } onCancel: {
            Task { @MainActor in
                if self.requestID == id, let active = self.active { self.finish(active, nil) }
            }
        }
    }

    nonisolated func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        let payload = messages.flatMap(\.records).compactMap { Self.decode($0) }.joined(separator: " ")
        Task { @MainActor in self.finish(session, payload.isEmpty ? nil : payload) }
    }

    nonisolated func tagReaderSessionDidBecomeActive(_ session: NFCTagReaderSession) {}

    nonisolated func tagReaderSession(_ session: NFCTagReaderSession, didDetect tags: [NFCTag]) {
        guard tags.count == 1, let tag = tags.first else {
            Task { @MainActor in self.finish(session, nil) }
            return
        }
        let bytes: Data
        switch tag {
        case .miFare(let tag): bytes = tag.identifier
        case .iso15693(let tag): bytes = tag.identifier
        case .iso7816(let tag): bytes = tag.identifier
        default: bytes = Data()
        }
        let uid = bytes.map { String(format: "%02X", $0) }.joined()
        Task { @MainActor in self.finish(session, uid.isEmpty ? nil : uid) }
    }

    nonisolated func tagReaderSession(_ session: NFCTagReaderSession, didInvalidateWithError error: Error) {
        Task { @MainActor in self.finish(session, nil, invalidate: false) }
    }

    nonisolated private static func decode(_ record: NFCNDEFPayload) -> String? {
        let type = String(data: record.type, encoding: .utf8) ?? ""
        if record.typeNameFormat == .nfcWellKnown && type == "T" {
            return decodeText(record.payload)
        }
        if record.typeNameFormat == .nfcWellKnown && type == "U" {
            return decodeURI(record.payload)
        }
        if let text = String(data: record.payload, encoding: .utf8), !text.isEmpty {
            return text
        }
        let hex = record.payload.map { String(format: "%02x", $0) }.joined()
        return hex.isEmpty ? nil : hex
    }

    nonisolated private static func decodeText(_ payload: Data) -> String? {
        guard let status = payload.first else { return nil }
        let languageLength = Int(status & 0x3F)
        let start = 1 + languageLength
        guard payload.count >= start else { return nil }
        let textData = payload.dropFirst(start)
        let utf16 = (status & 0x80) != 0
        let text = String(data: Data(textData), encoding: utf16 ? .utf16 : .utf8)
        return text?.isEmpty == false ? text : nil
    }

    nonisolated private static func decodeURI(_ payload: Data) -> String? {
        guard let code = payload.first else { return nil }
        let prefixes = [
            "", "http://www.", "https://www.", "http://", "https://", "tel:", "mailto:",
            "ftp://anonymous:anonymous@", "ftp://ftp.", "ftps://", "sftp://", "smb://",
            "nfs://", "ftp://", "dav://", "news:", "telnet://", "imap:", "rtsp://",
            "urn:", "pop:", "sip:", "sips:", "tftp:", "btspp://", "btl2cap://",
            "btgoep://", "tcpobex://", "irdaobex://", "file://", "urn:epc:id:",
            "urn:epc:tag:", "urn:epc:pat:", "urn:epc:raw:", "urn:epc:", "urn:nfc:"
        ]
        let prefix = Int(code) < prefixes.count ? prefixes[Int(code)] : ""
        let rest = String(data: payload.dropFirst(), encoding: .utf8) ?? ""
        let value = prefix + rest
        return value.isEmpty ? nil : value
    }

    nonisolated func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        Task { @MainActor in self.finish(session, nil, invalidate: false) }
    }

    private func finish(_ session: NFCReaderSession, _ payload: String?, invalidate: Bool = true) {
        guard active === session, let pending = continuation else { return }
        active = nil
        continuation = nil
        requestID = nil
        if invalidate { session.invalidate() }
        pending.resume(returning: payload)
    }
}
#endif

struct QcNfcReader: View {
    @Binding var value: String
    var title: String = "Read NFC Tag"
    var identifierOnly = false
    @State private var busy = false
    @State private var errorText: String?

    var body: some View {
        QcDeviceCard(title: title.isEmpty ? "Read NFC Tag" : title, value: value, emptyHint: "Hold the phone near the tag. The payload stays on this screen until you save.") {
            Button {
                Task { await scan() }
            } label: {
                Label(busy ? "Waiting for tag..." : "Scan Tag", systemImage: "wave.3.right")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .tint(Brand.action)
            .disabled(busy)
            if let errorText {
                Text(errorText).font(.caption).foregroundStyle(.red)
            }
        }
    }

    @MainActor
    private func scan() async {
        busy = true
        errorText = nil
        defer { busy = false }
        if let payload = await QcNfcRead.present(identifierOnly: identifierOnly) {
            value = payload
        } else {
            errorText = "NFC is unavailable, cancelled, or the tag had no readable payload."
        }
    }
}

// MARK: - Bluetooth scan

@MainActor
final class QcBluetoothAuthBroker: NSObject, CBCentralManagerDelegate {
    static let shared = QcBluetoothAuthBroker()
    private var manager: CBCentralManager?
    private var continuation: CheckedContinuation<QcPermissionStatus, Never>?

    func request() async -> QcPermissionStatus {
        let current = CBCentralManager.authorization
        switch current {
        case .allowedAlways: return .authorized
        case .denied: return .denied
        case .restricted: return .restricted
        case .notDetermined: break
        @unknown default: return .denied
        }
        return await withCheckedContinuation { continuation in
            self.continuation = continuation
            manager = CBCentralManager(delegate: self, queue: nil)
        }
    }

    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        Task { @MainActor in
            guard let continuation else { return }
            let status: QcPermissionStatus
            switch central.state {
            case .poweredOn, .unauthorized:
                status = CBCentralManager.authorization == .allowedAlways ? .authorized : .denied
            case .unsupported, .poweredOff:
                status = .restricted
            case .unknown, .resetting:
                return
            @unknown default:
                status = .denied
            }
            if CBCentralManager.authorization == .notDetermined { return }
            self.continuation = nil
            continuation.resume(returning: status)
        }
    }
}

struct QcBluetoothDevice: Identifiable, Hashable {
    let id: String
    let name: String
}

@MainActor
final class QcBluetoothScanner: NSObject, ObservableObject, CBCentralManagerDelegate {
    @Published var devices: [QcBluetoothDevice] = []
    @Published var errorText: String?
    @Published var scanning = false
    private var manager: CBCentralManager?
    private var serviceUuid: CBUUID?

    func start(serviceUuid raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorText = "A Bluetooth service UUID is required before scanning."
            return
        }
        guard Self.isValidServiceUuid(trimmed) else {
            errorText = "The Bluetooth service UUID is not valid."
            return
        }
        serviceUuid = CBUUID(string: trimmed)
        devices = []
        errorText = nil
        scanning = true
        manager = CBCentralManager(delegate: self, queue: nil)
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 15_000_000_000)
            if scanning {
                stop()
                if devices.isEmpty {
                    errorText = "No matching Bluetooth device found."
                }
            }
        }
    }

    static func isValidServiceUuid(_ raw: String) -> Bool {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let compact = value.replacingOccurrences(of: "-", with: "")
        if compact.count == 4 || compact.count == 8 {
            return compact.unicodeScalars.allSatisfy { CharacterSet(charactersIn: "0123456789abcdefABCDEF").contains($0) }
        }
        return UUID(uuidString: value) != nil
    }

    func stop() {
        manager?.stopScan()
        scanning = false
    }

    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        Task { @MainActor in
            guard scanning else { return }
            switch central.state {
            case .poweredOn:
                let filter = serviceUuid.map { [$0] }
                central.scanForPeripherals(withServices: filter, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
            case .poweredOff:
                errorText = "Turn on Bluetooth to scan nearby devices."
                scanning = false
            case .unauthorized:
                errorText = "Bluetooth permission was denied."
                scanning = false
            case .unsupported:
                errorText = "Bluetooth is not available on this device."
                scanning = false
            default:
                break
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let id = peripheral.identifier.uuidString
        let name = peripheral.name
            ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String)
            ?? "Unnamed device"
        Task { @MainActor in
            if !devices.contains(where: { $0.id == id }) {
                devices.append(QcBluetoothDevice(id: id, name: name))
            }
        }
    }
}

enum QcBluetoothScan {
    @MainActor
    static func pickDevice(serviceUuid: String) async -> String? {
        guard QcBluetoothScanner.isValidServiceUuid(serviceUuid) else { return nil }
        let permission = await QcPermissionCenter.request(.bluetooth)
        guard permission == .authorized else { return nil }
        return await withCheckedContinuation { continuation in
            let sheet = UIHostingController(rootView: QcBluetoothPickerSheet(serviceUuid: serviceUuid) { payload in
                continuation.resume(returning: payload)
            })
            sheet.modalPresentationStyle = .pageSheet
            if !QcTopController.present(sheet) {
                continuation.resume(returning: nil)
            }
        }
    }
}

struct QcBluetoothPickerSheet: View {
    let serviceUuid: String
    let onPick: (String?) -> Void
    @StateObject private var scanner = QcBluetoothScanner()
    @Environment(\.dismiss) private var dismiss
    @State private var finished = false

    var body: some View {
        NavigationStack {
            List {
                if scanner.devices.isEmpty {
                    Text(scanner.scanning ? "Looking for nearby devices..." : (scanner.errorText ?? "No devices yet."))
                        .foregroundStyle(.secondary)
                }
                ForEach(scanner.devices) { device in
                    Button {
                        finish("\(device.id)|\(device.name)")
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(device.name)
                            Text(device.id).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Nearby Devices")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { finish(nil) }
                }
            }
            .onAppear { scanner.start(serviceUuid: serviceUuid) }
            .onDisappear { scanner.stop() }
        }
    }

    private func finish(_ payload: String?) {
        guard !finished else { return }
        finished = true
        scanner.stop()
        dismiss()
        onPick(payload)
    }
}

struct QcBluetoothScanPanel: View {
    @Binding var value: String
    var title: String = "Nearby Devices"
    var serviceUuid: String
    @StateObject private var scanner = QcBluetoothScanner()

    var body: some View {
        QcDeviceCard(title: title.isEmpty ? "Nearby Devices" : title, value: value, emptyHint: "Scan starts only after Bluetooth permission. Pick one device.") {
            QcPermissionGate(
                kinds: [.bluetooth],
                title: "Bluetooth access",
                message: "Bluetooth is used only to list nearby devices that match this screen's service filter."
            ) {
                Button {
                    if scanner.scanning {
                        scanner.stop()
                    } else {
                        scanner.start(serviceUuid: serviceUuid)
                    }
                } label: {
                    Label(scanner.scanning ? "Stop Scan" : "Scan Nearby", systemImage: "dot.radiowaves.left.and.right")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(scanner.scanning ? .red : Brand.action)
                if serviceUuid.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("This screen must declare a Bluetooth service UUID in format.")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                ForEach(scanner.devices) { device in
                    Button {
                        value = "\(device.id)|\(device.name)"
                        scanner.stop()
                    } label: {
                        HStack {
                            Text(device.name)
                            Spacer()
                            Text(device.id).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            if let errorText = scanner.errorText {
                Text(errorText).font(.caption).foregroundStyle(.red)
            }
        }
        .onDisappear { scanner.stop() }
    }
}

// MARK: - Device calendar

enum QcCalendarWrite {
    @MainActor
    static func add(title: String, start: Date, end: Date, notes: String, allDay: Bool = false) async -> String? {
        let status = await QcPermissionCenter.request(.calendar)
        guard status == .authorized else { return nil }
        let store = EKEventStore()
        let event = EKEvent(eventStore: store)
        event.title = title.isEmpty ? "QuickCode event" : title
        event.isAllDay = allDay
        event.startDate = start
        event.endDate = allDay ? start : (end > start ? end : start.addingTimeInterval(3600))
        event.notes = notes
        event.calendar = writableCalendar(in: store)
        guard event.calendar != nil else { return nil }
        do {
            try store.save(event, span: .thisEvent, commit: true)
            return event.eventIdentifier
        } catch {
            return nil
        }
    }

    static func writableCalendar(in store: EKEventStore) -> EKCalendar? {
        if let calendar = store.defaultCalendarForNewEvents, calendar.allowsContentModifications {
            return calendar
        }
        return store.calendars(for: .event).first(where: \.allowsContentModifications)
    }

    static func parseDate(_ raw: String) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: trimmed) { return date }
        iso.formatOptions = [.withInternetDateTime]
        if let date = iso.date(from: trimmed) { return date }
        let day = DateFormatter()
        day.locale = Locale(identifier: "en_US_POSIX")
        day.timeZone = .current
        day.dateFormat = "yyyy-MM-dd"
        return day.date(from: trimmed)
    }

    static func isDateOnly(_ raw: String) -> Bool {
        raw.trimmingCharacters(in: .whitespacesAndNewlines).range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil
    }
}

struct QcCalendarEventPanel: View {
    @Binding var value: String
    var title: String = "Add to Calendar"
    var eventTitle: String
    var startText: String
    var endText: String
    @State private var busy = false
    @State private var errorText: String?

    var body: some View {
        QcDeviceCard(title: title.isEmpty ? "Add to Calendar" : title, value: value, emptyHint: "Writes one event to the device calendar. This is separate from the in-app month view.") {
            QcPermissionGate(
                kinds: [.calendar],
                title: "Calendar access",
                message: "Calendar access is used only to add this event."
            ) {
                Button {
                    Task { await save() }
                } label: {
                    Label(busy ? "Saving..." : "Add Event", systemImage: "calendar.badge.plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(Brand.action)
                .disabled(busy)
            }
            if let errorText {
                Text(errorText).font(.caption).foregroundStyle(.red)
            }
        }
    }

    @MainActor
    private func save() async {
        busy = true
        errorText = nil
        defer { busy = false }
        let start = QcCalendarWrite.parseDate(startText) ?? Date()
        let end = QcCalendarWrite.parseDate(endText) ?? start.addingTimeInterval(3600)
        if let identifier = await QcCalendarWrite.add(
            title: eventTitle.isEmpty ? title : eventTitle,
            start: start,
            end: end,
            notes: "",
            allDay: QcCalendarWrite.isDateOnly(startText)
        ) {
            value = identifier
        } else {
            errorText = "The event could not be saved to the calendar."
        }
    }
}

// MARK: - Live QR scanner

struct QcLiveQrCamera: UIViewControllerRepresentable {
    let onCode: (String) -> Void

    func makeUIViewController(context: Context) -> QcLiveQrCameraController {
        let controller = QcLiveQrCameraController()
        controller.onCode = onCode
        return controller
    }

    func updateUIViewController(_ uiViewController: QcLiveQrCameraController, context: Context) {}
}

final class QcLiveQrCameraController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCode: ((String) -> Void)?
    private let session = AVCaptureSession()
    private var finished = false
    private var captureDevice: AVCaptureDevice?
    private let statusLabel = UILabel()
    private let torchButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureChrome()
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            showStatus("Camera is not available on this device. Enter the code manually.")
            return
        }
        captureDevice = device
        session.addInput(input)
        let output = AVCaptureMetadataOutput()
        guard session.canAddOutput(output) else {
            showStatus("QR scanning could not start. Enter the code manually.")
            return
        }
        session.addOutput(output)
        output.setMetadataObjectsDelegate(self, queue: .main)
        output.metadataObjectTypes = [.qr]
        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.frame = view.bounds
        preview.videoGravity = .resizeAspectFill
        view.layer.insertSublayer(preview, at: 0)
        torchButton.isHidden = !device.hasTorch
        DispatchQueue.global(qos: .userInitiated).async { [session] in
            session.startRunning()
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        (view.layer.sublayers?.first { $0 is AVCaptureVideoPreviewLayer })?.frame = view.bounds
        statusLabel.frame = view.bounds.insetBy(dx: 16, dy: 16)
        torchButton.frame = CGRect(x: view.bounds.width - 92, y: 12, width: 80, height: 32)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        setTorch(false)
        if session.isRunning { session.stopRunning() }
    }

    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard !finished,
              let code = metadataObjects.compactMap({ $0 as? AVMetadataMachineReadableCodeObject }).first?.stringValue,
              !code.isEmpty else { return }
        finished = true
        session.stopRunning()
        onCode?(code)
    }

    private func configureChrome() {
        statusLabel.textColor = .white
        statusLabel.font = .preferredFont(forTextStyle: .subheadline)
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        statusLabel.isHidden = true
        view.addSubview(statusLabel)

        torchButton.setTitle("Torch", for: .normal)
        torchButton.setTitleColor(.white, for: .normal)
        torchButton.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        torchButton.layer.cornerRadius = 8
        torchButton.isHidden = true
        torchButton.addTarget(self, action: #selector(toggleTorch), for: .touchUpInside)
        view.addSubview(torchButton)
    }

    private func showStatus(_ text: String) {
        statusLabel.text = text
        statusLabel.isHidden = false
    }

    @objc private func toggleTorch() {
        guard let device = captureDevice, device.hasTorch else { return }
        setTorch(device.torchMode != .on)
    }

    private func setTorch(_ on: Bool) {
        guard let device = captureDevice, device.hasTorch else { return }
        do {
            try device.lockForConfiguration()
            device.torchMode = on ? .on : .off
            device.unlockForConfiguration()
            torchButton.setTitle(on ? "Torch On" : "Torch", for: .normal)
        } catch {
            showStatus("Torch is unavailable.")
        }
    }
}
