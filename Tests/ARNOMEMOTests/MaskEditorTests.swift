import CoreGraphics
import Foundation
import SwiftUI
import Testing
import ArnomemoCharacters
@testable import ARNOMEMO

@Suite("M03-P02 masks & guides in the editor")
@MainActor
struct MaskEditorTests {
    @Test("Face oval and guides by default; changing the mask keeps the placement")
    func defaults() {
        let model = TextureEditorModel()
        model.configure(photoSize: CGSize(width: 2000, height: 1500), frameSize: CGSize(width: 300, height: 300))
        #expect(model.mask == .faceOval)
        #expect(model.showsGuides)
        model.zoomIn(); model.rotateRight()
        let placement = model.placement
        model.mask = .circle
        model.showsGuides = false
        #expect(model.placement == placement)
    }

    @Test("The drawn mask matches what will be cut out")
    func drawnMatchesContains() {
        let rect = CGRect(x: 20, y: 40, width: 300, height: 300)
        let frame = EditorSize(width: 300, height: 300)
        let samples: [CGPoint] = [
            CGPoint(x: 0, y: 0), CGPoint(x: 0, y: -135), CGPoint(x: 0, y: -146), CGPoint(x: 100, y: 0),
            CGPoint(x: 115, y: 0), CGPoint(x: 95, y: 95), CGPoint(x: 103, y: 103), CGPoint(x: 135, y: 135),
            CGPoint(x: 145, y: 145), CGPoint(x: -120, y: 60), CGPoint(x: 148, y: -10), CGPoint(x: 160, y: 0),
        ]
        for shape in MaskShape.allCases {
            let layout = MaskLayout(shape: shape, frameSize: frame)
            let path = MaskPath.path(for: layout, in: rect)
            for s in samples {
                let drawn = path.contains(CGPoint(x: rect.midX + s.x, y: rect.midY + s.y))
                #expect(drawn == layout.contains(EditorPoint(x: s.x, y: s.y)), "\(shape) at \(s)")
            }
        }
    }

    @Test("Mask names and guide labels are translated")
    func strings() throws {
        let italian = try #require(Bundle.main.path(forResource: "it", ofType: "lproj").flatMap(Bundle.init(path:)))
        #expect(L10n.string("Face", bundle: italian) == "Volto")
        #expect(L10n.string("Rounded square", bundle: italian) == "Quadrato arrotondato")
        #expect(L10n.string("Guides", bundle: italian) == "Guide")
        #expect(L10n.string("Eyes", bundle: italian) == "Occhi")
        #expect(L10n.string("Mouth", bundle: italian) == "Bocca")
    }
}
