import SwiftUI
import ArnomemoCharacters

/// Draws a mask exactly as `MaskLayout.contains` defines it, centred in the
/// frame rectangle.
enum MaskPath {
    static func path(for layout: MaskLayout, in frameRect: CGRect) -> Path {
        let rect = CGRect(x: frameRect.midX - layout.size.width / 2, y: frameRect.midY - layout.size.height / 2,
                          width: layout.size.width, height: layout.size.height)
        switch layout.shape {
        case .faceOval, .circle:
            return Path(ellipseIn: rect)
        case .square:
            return Path(rect)
        case .roundedSquare:
            // .circular corners: true quarter circles, like `contains`.
            return Path(roundedRect: rect, cornerRadius: layout.cornerRadius, style: .circular)
        }
    }
}

extension MaskShape {
    /// Name shown on the mask chips.
    var title: LocalizedStringKey {
        switch self {
        case .faceOval: return "Face"
        case .circle: return "Circle"
        case .roundedSquare: return "Rounded square"
        case .square: return "Square"
        }
    }
}
