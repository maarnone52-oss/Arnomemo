import CoreGraphics
import SwiftUI
import ArnomemoCharacters

/// A light/dark checkerboard, the usual sign of transparency behind a cut-out.
struct Checkerboard: View {
    var square: CGFloat = 8

    var body: some View {
        Canvas { context, size in
            let columns = Int((size.width / square).rounded(.up)), rows = Int((size.height / square).rounded(.up))
            for row in 0..<rows {
                for column in 0..<columns where (row + column).isMultiple(of: 2) {
                    let rect = CGRect(x: CGFloat(column) * square, y: CGFloat(row) * square, width: square, height: square)
                    context.fill(Path(rect), with: .color(ArnoColor.surfaceRaised.color))
                }
            }
        }
        .background(ArnoColor.surface.color)
        .accessibilityHidden(true)
    }
}

/// One saved cut-out on a checkerboard.
struct CutoutTile: View {
    let cutout: SavedCutout
    var height: CGFloat = 96

    var body: some View {
        Group {
            if let image = cutout.image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .padding(ArnoSpacing.xs)
            } else {
                Image(systemName: "photo").foregroundStyle(ArnoColor.textSecondary.color)
            }
        }
        .frame(height: height)
        .frame(minWidth: height * 0.7)
        .background(Checkerboard())
        .clipShape(RoundedRectangle(cornerRadius: ArnoRadius.row))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Cut-out"))
        .accessibilityValue(Text(cutout.recipe.mask.title)
            + Text(verbatim: ", " + cutout.recipe.createdAt.formatted(date: .abbreviated, time: .shortened)))
    }
}
