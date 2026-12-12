import SwiftUI

/// Farben & Typo aus dem Design-Entwurf (dunkel, Lime = Kraft, Orange = Cardio).
enum Theme {
    static let background = Color(hex: 0x0F1214)
    static let surface = Color(hex: 0x1A1F23)
    static let surfaceRaised = Color(hex: 0x242A2F)
    static let tabBar = Color(hex: 0x151A1D)
    static let text = Color(hex: 0xF2F4F5)
    static let textSecondary = Color(hex: 0x9AA4AB)
    static let textTertiary = Color(hex: 0xC9D0D4)

    static let strength = Color(hex: 0xC8F04A)
    static let strengthSoft = Color(hex: 0x2A3318)
    static let cardio = Color(hex: 0xFF9F5A)
    static let cardioSoft = Color(hex: 0x3A2618)

    /// Herzfrequenz-Zonen 1–5
    static let zoneColors: [Color] = [
        Color(hex: 0x4A5359), Color(hex: 0x7FA3C8), Color(hex: 0xFFC48F), Color(hex: 0xFF9F5A), Color(hex: 0xE2603A),
    ]
    /// Abstufungen für die Volumen-Verteilung einer Einheit
    static let volumeShades: [Color] = [Color(hex: 0xC8F04A), Color(hex: 0x8FB33A), Color(hex: 0x5C7526), Color(hex: 0x3F5119)]

    /// Space Grotesk Bold für Überschriften und Kennzahlen
    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom("SpaceGrotesk-Bold", size: size, relativeTo: style)
    }
}

extension ActivityType {
    var isCardio: Bool { self != .strength && self != .other }
    var accent: Color { isCardio ? Theme.cardio : Theme.strength }
    var accentSoft: Color { isCardio ? Theme.cardioSoft : Theme.strengthSoft }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

struct CardStyle: ViewModifier {
    var padding: CGFloat = 16
    var radius: CGFloat = 18
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

extension View {
    func card(padding: CGFloat = 16, radius: CGFloat = 18) -> some View {
        modifier(CardStyle(padding: padding, radius: radius))
    }
}

/// Kleine Abschnitts-Überschrift in Versalien
struct SectionLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased())
            .font(.footnote.weight(.semibold))
            .tracking(0.8)
            .foregroundStyle(Theme.textSecondary)
    }
}

/// Icon-Kachel für Aktivitäten (Lime oder Orange hinterlegt)
struct ActivityIcon: View {
    let activity: ActivityType
    var size: CGFloat = 44
    var body: some View {
        Image(systemName: activity.symbol)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(activity.accent)
            .frame(width: size, height: size)
            .background(activity.accentSoft, in: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
    }
}

/// Kennzahl-Kachel (Label klein, Wert groß)
struct StatTile: View {
    let label: String
    let value: String
    var color: Color = Theme.text
    var background: Color = Theme.surface
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(Theme.textSecondary).lineLimit(1)
            Text(value).font(Theme.display(20)).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// Horizontaler Balken mit Hintergrundspur
struct ProgressBar: View {
    let fraction: Double
    var color: Color = Theme.strength
    var height: CGFloat = 14
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.surfaceRaised)
                Capsule().fill(color).frame(width: geo.size.width * min(max(fraction, 0), 1))
            }
        }
        .frame(height: height)
    }
}

enum Format {
    static func kg(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0)).grouping(.automatic)) + " kg"
    }
    static func tonnes(_ value: Double) -> String {
        value >= 1000 ? (value / 1000).formatted(.number.precision(.fractionLength(1))) + " t" : kg(value)
    }
    static func km(_ meters: Double, digits: Int = 1) -> String {
        (meters / 1000).formatted(.number.precision(.fractionLength(digits))) + " km"
    }
    static func clock(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60)
                         : String(format: "%d:%02d", s / 60, s % 60)
    }
    static func minutes(_ seconds: Double) -> String { "\(Int((seconds / 60).rounded())) min" }
    /// Pace in min/km
    static func pace(secondsPerKm: Double) -> String { clock(secondsPerKm) + " /km" }
    static func speed(secondsPerKm: Double) -> String {
        guard secondsPerKm > 0 else { return "–" }
        return (3600 / secondsPerKm).formatted(.number.precision(.fractionLength(1))) + " km/h"
    }
}
