import SwiftUI

/// A design-system color with exact sRGB components (0–255), so values can be
/// tested (contrast, asset parity) and stay identical on every platform.
/// The app keeps its own dark look on every device (night-blue table).
struct ArnoColor: Hashable, Sendable {
    let red: Int
    let green: Int
    let blue: Int

    init(red: Int, green: Int, blue: Int) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// `RRGGBB`, uppercase.
    var hex: String { String(format: "%02X%02X%02X", red, green, blue) }

    var color: Color {
        Color(.sRGB, red: Double(red) / 255, green: Double(green) / 255, blue: Double(blue) / 255)
    }

    /// WCAG 2.x relative luminance.
    var relativeLuminance: Double {
        func channel(_ value: Int) -> Double {
            let c = Double(value) / 255
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
    }

    /// WCAG 2.x contrast ratio, 1…21. Text needs ≥ 4.5, large text and UI ≥ 3.
    func contrastRatio(with other: ArnoColor) -> Double {
        let (a, b) = (relativeLuminance, other.relativeLuminance)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    // MARK: Tokens (see ARCHITECTURE.md › Design system)

    /// Screen background: the night-blue table.
    static let background = ArnoColor(red: 0x1B, green: 0x1F, blue: 0x3B)
    /// Cards and rows.
    static let surface = ArnoColor(red: 0x27, green: 0x2C, blue: 0x4D)
    /// Inputs and chips on a surface.
    static let surfaceRaised = ArnoColor(red: 0x32, green: 0x38, blue: 0x62)
    static let textPrimary = ArnoColor(red: 0xF6, green: 0xF7, blue: 0xFB)
    static let textSecondary = ArnoColor(red: 0xBF, green: 0xC4, blue: 0xD9)
    /// Text on paper, accent or support fills.
    static let inkOnLight = ArnoColor(red: 0x1B, green: 0x1F, blue: 0x3B)
    /// Photo-print paper.
    static let paper = ArnoColor(red: 0xF6, green: 0xF7, blue: 0xFB)
    /// Camera-flash yellow: primary actions. Must equal the AccentColor asset.
    static let accent = ArnoColor(red: 0xFF, green: 0xC9, blue: 0x4A)
    /// Lagoon: "on" states and landscapes.
    static let support = ArnoColor(red: 0x3F, green: 0xC1, blue: 0xC9)
    /// Stage background for animations.
    static let sky = ArnoColor(red: 0x6B, green: 0x5B, blue: 0xC8)
    /// Destructive actions and errors.
    static let danger = ArnoColor(red: 0xFF, green: 0x8A, blue: 0x80)
    /// iPad/Mac sidebar: a shade darker than the background (approved preview).
    static let sidebar = ArnoColor(red: 0x18, green: 0x1C, blue: 0x36)
}

extension Color {
    /// Separators on dark surfaces.
    static let arnoHairline = Color.white.opacity(0.08)
}

/// Spacing scale in points (4-point grid).
enum ArnoSpacing {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 36
    static let xxxl: CGFloat = 48

    static let scale: [CGFloat] = [xs, s, m, l, xl, xxl, xxxl]
}

/// Layout sizes in points (readable columns, sidebar, windows).
enum ArnoLayout {
    /// Maximum width of a text column on iPad and Mac.
    static let readableWidth: CGFloat = 640
    /// Narrow column (development screen details).
    static let narrowWidth: CGFloat = 460
    /// Width of a photo print or preview frame.
    static let printWidth: CGFloat = 340
    static let sidebarMinWidth: CGFloat = 200
    static let sidebarIdealWidth: CGFloat = 230
    /// Gap between a label and its value in stacked rows.
    static let tightGap: CGFloat = 2
    static let macMinimumWindow = CGSize(width: 640, height: 480)
}

/// Corner radii in points.
enum ArnoRadius {
    static let photo: CGFloat = 2
    static let print: CGFloat = 6
    /// Sidebar rows.
    static let row: CGFloat = 10
    static let card: CGFloat = 14
    static let sheet: CGFloat = 20
}

/// Type scale: Dynamic Type text styles in the rounded design, so text
/// follows the user's size setting.
enum ArnoFont {
    static let wordmark = Font.system(.largeTitle, design: .rounded, weight: .heavy)
    static let title = Font.system(.largeTitle, design: .rounded, weight: .black)
    static let subtitle = Font.system(.title3, design: .rounded, weight: .medium)
    static let headline = Font.system(.headline, design: .rounded, weight: .bold)
    static let body = Font.system(.body, design: .rounded)
    static let bodyEmphasis = Font.system(.body, design: .rounded, weight: .semibold)
    static let label = Font.system(.subheadline, design: .rounded)
    static let caption = Font.system(.footnote, design: .rounded)
}
