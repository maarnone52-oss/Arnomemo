import SwiftUI
// RED skeleton: signatures only, values intentionally wrong.
struct ArnoColor: Hashable, Sendable {
    let red: Int, green: Int, blue: Int
    init(red: Int, green: Int, blue: Int) { self.red = red; self.green = green; self.blue = blue }
    var hex: String { "" }
    func contrastRatio(with other: ArnoColor) -> Double { 0 }
    var color: Color { .clear }
    static let background = ArnoColor(red: 0, green: 0, blue: 0), surface = background, surfaceRaised = background,
        textPrimary = background, textSecondary = background, inkOnLight = background, paper = background,
        accent = background, support = background, sky = background, danger = background
}
enum ArnoSpacing { static let scale: [CGFloat] = [] }
enum ArnoRadius { static let photo: CGFloat = 0, print: CGFloat = 0, card: CGFloat = 0, sheet: CGFloat = 0 }
enum L10n { static func string(_ key: String, bundle: Bundle = .main) -> String { "" } }
