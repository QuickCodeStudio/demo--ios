import SwiftUI
import UIKit

struct QcProgressCard: View {
    let title: String
    let subtitle: String
    let value: String

    private var progress: Double? {
        let raw = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let amount = Double(raw.trimmingCharacters(in: CharacterSet(charactersIn: "%"))),
              amount.isFinite else { return nil }
        let fraction = raw.hasSuffix("%") || amount > 1 ? amount / 100 : amount
        return min(1, max(0, fraction))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                if let progress {
                    Text(progress, format: .percent.precision(.fractionLength(0)))
                        .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            ProgressView(value: progress).progressViewStyle(.linear).tint(Brand.action)
            if !subtitle.isEmpty { Text(subtitle).font(.subheadline).foregroundStyle(.secondary) }
        }
        .padding(16)
        .qcCardBackground(Color.primary.opacity(0.05))
        .accessibilityElement(children: .combine)
    }
}

struct QcAvatar: View {
    let title: String
    let subtitle: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Brand.action.opacity(0.14))
                let initials = title.split(separator: " ").prefix(2).compactMap(\.first)
                if initials.isEmpty {
                    Image(systemName: "person.fill")
                } else {
                    Text(String(initials).uppercased()).font(.headline).minimumScaleFactor(0.6)
                }
                if let url = remoteMediaURL(value).flatMap(URL.init(string:)) {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image { image.resizable().scaledToFill() }
                    }
                }
            }
            .frame(width: 52, height: 52).clipShape(Circle()).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                if !subtitle.isEmpty { Text(subtitle).font(.subheadline).foregroundStyle(.secondary) }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct QcScreenStyle {
    var cardStyle = ""
    var cornerRadius = ""
    var typography = ""

    var radius: CGFloat {
        switch cornerRadius {
        case "none": 0
        case "sm": 8
        case "lg": 22
        default: 14
        }
    }

    var titleFont: Font {
        switch typography {
        case "title": .title3
        case "caption": .caption
        default: .body
        }
    }
}

extension EnvironmentValues {
    @Entry var qcScreenStyle = QcScreenStyle()
}

private struct QcCardBackground: ViewModifier {
    @Environment(\.qcScreenStyle) private var style
    let fill: Color
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: style.radius, style: .continuous)
        content.background {
            shape.fill(style.cardStyle == "elevated" ? Color(uiColor: .secondarySystemBackground) : fill)
                .shadow(color: .black.opacity(style.cardStyle == "elevated" ? 0.12 : 0), radius: 7, y: 3)
                .overlay {
                    if style.cardStyle == "outlined" { shape.strokeBorder(.secondary.opacity(0.4)) }
                }
        }
    }
}

extension View {
    func qcCardBackground(_ fill: Color) -> some View {
        modifier(QcCardBackground(fill: fill))
    }
}

struct QcShareSheet: UIViewControllerRepresentable {
    let text: String
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [text], applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
