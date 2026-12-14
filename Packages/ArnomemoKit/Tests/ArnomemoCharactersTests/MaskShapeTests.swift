import Foundation
import Testing
import ArnomemoCharacters

private func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) <= 1e-9 }
private let frame = EditorSize(width: 300, height: 300)
private func p(_ x: Double, _ y: Double) -> EditorPoint { EditorPoint(x: x, y: y) }

@Suite("Mask shapes & guides (M03-P02)")
struct MaskShapeTests {
    @Test("Raw values are permanent (they will be saved); face oval is the default")
    func rawValues() throws {
        #expect(MaskShape.allCases.map(\.rawValue) == ["faceOval", "circle", "roundedSquare", "square"])
        #expect(MaskShape.default == .faceOval)
        let data = try JSONEncoder().encode(MaskShape.roundedSquare)
        #expect(try JSONDecoder().decode(MaskShape.self, from: data) == .roundedSquare)
    }

    @Test("Sizes come from the frame's shorter side")
    func sizes() {
        let oval = MaskLayout(shape: .faceOval, frameSize: frame)
        #expect(near(oval.size.width, 216) && near(oval.size.height, 282))
        let circle = MaskLayout(shape: .circle, frameSize: frame)
        #expect(near(circle.size.width, 282) && near(circle.size.height, 282))
        let rounded = MaskLayout(shape: .roundedSquare, frameSize: frame)
        #expect(near(rounded.size.width, 282) && near(rounded.cornerRadius, 0.18 * 282))
        let square = MaskLayout(shape: .square, frameSize: frame)
        #expect(near(square.size.width, 300) && near(square.cornerRadius, 0))
        let wide = MaskLayout(shape: .faceOval, frameSize: EditorSize(width: 400, height: 300))
        #expect(wide.size == oval.size)
    }

    @Test("Face oval: inside and outside")
    func ovalContains() {
        let m = MaskLayout(shape: .faceOval, frameSize: frame)
        #expect(m.contains(.zero))
        #expect(m.contains(p(0, -140)) && !m.contains(p(0, -142)))
        #expect(m.contains(p(107, 0)) && !m.contains(p(109, 0)))
        #expect(!m.contains(p(100, 120)))
    }

    @Test("Circle, rounded square and square: inside and outside")
    func otherShapes() {
        let circle = MaskLayout(shape: .circle, frameSize: frame)
        #expect(circle.contains(p(99, 99)) && !circle.contains(p(100, 100)))
        let rounded = MaskLayout(shape: .roundedSquare, frameSize: frame)
        #expect(rounded.contains(p(140, 0)) && rounded.contains(p(100, 100)))
        #expect(!rounded.contains(p(138, 138)) && !rounded.contains(p(142, 0)))
        let square = MaskLayout(shape: .square, frameSize: frame)
        #expect(square.contains(p(149, 149)) && !square.contains(p(151, 0)))
    }

    @Test("Guides: eye line above the centre, mouth line below, inside the mask")
    func guides() {
        let g = MaskLayout(shape: .faceOval, frameSize: frame).guides
        #expect(near(g.top, -141) && near(g.bottom, 141))
        #expect(near(g.eyeLineY, -0.08 * 282) && near(g.mouthLineY, 0.25 * 282))
        #expect(g.top < g.eyeLineY && g.eyeLineY < 0 && 0 < g.mouthLineY && g.mouthLineY < g.bottom)
    }

    @Test("An unusable frame gives an empty mask")
    func invalidFrame() {
        for size in [EditorSize(width: 0, height: 300), EditorSize(width: .nan, height: 300)] {
            let m = MaskLayout(shape: .circle, frameSize: size)
            #expect(!m.contains(.zero))
            #expect(m.size == EditorSize(width: 0, height: 0))
        }
    }

    @Test("Guide lines lie inside every shape")
    func guidesInside() {
        for shape in MaskShape.allCases {
            let m = MaskLayout(shape: shape, frameSize: frame)
            let g = m.guides, x = 0.8 * m.size.width / 2
            for y in [g.eyeLineY, g.mouthLineY] {
                #expect(m.contains(p(x, y)) && m.contains(p(-x, y)), "\(shape)")
            }
            #expect(m.contains(p(0, g.top + 0.5)) && m.contains(p(0, g.bottom - 0.5)), "\(shape)")
        }
    }

    @Test("Rounded square corner follows a quarter circle")
    func roundedCorner() {
        let m = MaskLayout(shape: .roundedSquare, frameSize: frame)
        #expect(m.contains(p(124, 124)))   // inside the arc
        #expect(!m.contains(p(127, 127)))  // just outside the arc
    }
}
