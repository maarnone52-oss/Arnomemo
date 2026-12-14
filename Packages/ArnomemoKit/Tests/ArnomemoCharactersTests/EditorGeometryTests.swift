import Foundation
import Testing
import ArnomemoCharacters

private func near(_ a: Double, _ b: Double, _ tolerance: Double = 1e-9) -> Bool { abs(a - b) <= tolerance }
private func near(_ a: EditorPoint, _ b: EditorPoint, _ tolerance: Double = 1e-6) -> Bool {
    near(a.x, b.x, tolerance) && near(a.y, b.y, tolerance)
}
private let degree = Double.pi / 180

@Suite("Editor geometry (M03-P01)")
struct EditorGeometryTests {
    private func canvas(photo: EditorSize = EditorSize(width: 4000, height: 3000),
                        frame: EditorSize = EditorSize(width: 300, height: 300)) throws -> EditorCanvas {
        try EditorCanvas(photoSize: photo, frameSize: frame)
    }

    @Test("Zoom 1 means the photo just covers the frame (short side fills it)")
    func fillScale() throws {
        #expect(near(try canvas().fillScale, 0.1))
        let tall = try canvas(photo: EditorSize(width: 1000, height: 8000))
        #expect(near(tall.fillScale, 0.3))
        #expect(near(tall.displayScale, 0.3))
    }

    @Test("Invalid sizes are refused with CHR-101 / CHR-102")
    func invalidSizes() {
        #expect(throws: EditorGeometryError.invalidPhotoSize) {
            try EditorCanvas(photoSize: EditorSize(width: 0, height: 10), frameSize: EditorSize(width: 10, height: 10))
        }
        #expect(throws: EditorGeometryError.invalidFrameSize) {
            try EditorCanvas(photoSize: EditorSize(width: 10, height: 10), frameSize: EditorSize(width: .nan, height: 10))
        }
        #expect(EditorGeometryError.invalidPhotoSize.code.description == "CHR-101")
        #expect(EditorGeometryError.invalidFrameSize.code.description == "CHR-102")
    }

    @Test("Panning moves the photo; offset is stored in frame widths")
    func pan() throws {
        var c = try canvas()
        c.pan(by: EditorPoint(x: 30, y: -15))
        #expect(near(c.placement.offset, EditorPoint(x: 0.1, y: -0.05)))
        #expect(near(c.offsetInPoints, EditorPoint(x: 30, y: -15)))
    }

    @Test("The frame centre always shows a point of the photo (never empty space)")
    func panClamp() throws {
        var c = try canvas(frame: EditorSize(width: 300, height: 200))  // fill 0.075 → photo 300 × 225 pt
        c.pan(by: EditorPoint(x: 10_000, y: -10_000))
        #expect(near(c.offsetInPoints, EditorPoint(x: 150, y: -112.5)))
        #expect(near(c.photoPoint(forFramePoint: .zero), EditorPoint(x: 0, y: 3000)))
    }

    @Test("At high zoom a face near the photo's edge can still be centred")
    func centreEdgeAtHighZoom() throws {
        var c = try canvas()
        c.zoom(by: 4, around: .zero)
        c.pan(by: EditorPoint(x: 10_000, y: 10_000))
        #expect(near(c.photoPoint(forFramePoint: .zero), EditorPoint(x: 0, y: 0)))
        c.rotate(by: 30 * degree, around: .zero)
        c.pan(by: EditorPoint(x: -100_000, y: 0))
        let centre = c.photoPoint(forFramePoint: .zero)
        #expect(centre.x >= -1e-6 && centre.x <= 4000 + 1e-6 && centre.y >= -1e-6 && centre.y <= 3000 + 1e-6)
    }

    @Test("Zooming near the frame edge keeps the point under the fingers")
    func zoomAnchorAtEdge() throws {
        var c = try canvas()
        let anchor = EditorPoint(x: 140, y: -140)
        let before = c.photoPoint(forFramePoint: anchor)
        c.zoom(by: 2, around: anchor)
        #expect(near(c.photoPoint(forFramePoint: anchor), before))
    }

    @Test("Zooming keeps the point under the fingers still")
    func zoomAnchor() throws {
        var c = try canvas()
        let anchor = EditorPoint(x: 60, y: -40)
        let before = c.photoPoint(forFramePoint: anchor)
        c.zoom(by: 2, around: anchor)
        #expect(near(c.placement.zoom, 2))
        #expect(near(c.photoPoint(forFramePoint: anchor), before))
    }

    @Test("Zoom stays between 0.5 and 10")
    func zoomClamp() throws {
        var c = try canvas()
        c.zoom(by: 100, around: .zero)
        #expect(near(c.placement.zoom, 10))
        c.zoom(by: 0.0001, around: .zero)
        #expect(near(c.placement.zoom, 0.5))
    }

    @Test("Rotating keeps the anchor still and normalises to (−180°, 180°]")
    func rotate() throws {
        var c = try canvas()
        let anchor = EditorPoint(x: 50, y: 20)
        let before = c.photoPoint(forFramePoint: anchor)
        c.rotate(by: 20 * degree, around: anchor)
        #expect(near(c.placement.rotation, 20 * degree))
        #expect(near(c.photoPoint(forFramePoint: anchor), before))
        c.rotate(by: 340 * degree, around: .zero)       // 360° in total
        #expect(near(c.placement.rotation, 0))
        c.rotate(by: -190 * degree, around: .zero)
        #expect(near(c.placement.rotation, 170 * degree))
    }

    @Test("Near a quarter turn the angle snaps; a deliberate small angle stays")
    func snapping() throws {
        var c = try canvas()
        c.rotate(by: 88 * degree, around: .zero)
        #expect(near(c.placement.rotation, 90 * degree))
        c.reset()
        c.rotate(by: 2 * degree, around: .zero)
        #expect(near(c.placement.rotation, 0))
        c.reset()
        c.rotate(by: 5 * degree, around: .zero)
        #expect(near(c.placement.rotation, 5 * degree))
    }

    @Test("Non-finite input is ignored")
    func nonFinite() throws {
        var c = try canvas()
        c.pan(by: EditorPoint(x: 30, y: 0))
        let good = c.placement
        c.pan(by: EditorPoint(x: .nan, y: 1))
        c.zoom(by: .infinity, around: .zero)
        c.zoom(by: 2, around: EditorPoint(x: .nan, y: 0))
        c.rotate(by: .nan, around: .zero)
        c.zoom(by: -1, around: .zero)
        #expect(c.placement == good)
    }

    @Test("Frame centre shows the photo centre; the two mappings are exact inverses")
    func mappings() throws {
        var c = try canvas()
        #expect(near(c.photoPoint(forFramePoint: .zero), EditorPoint(x: 2000, y: 1500)))
        c.pan(by: EditorPoint(x: 25, y: 10))
        c.zoom(by: 1.7, around: EditorPoint(x: -30, y: 40))
        c.rotate(by: 33 * degree, around: EditorPoint(x: 12, y: -8))
        for p in [EditorPoint(x: 0, y: 0), EditorPoint(x: 150, y: -150), EditorPoint(x: -77, y: 31)] {
            #expect(near(c.framePoint(forPhotoPoint: c.photoPoint(forFramePoint: p)), p))
        }
    }

    @Test("Setting a placement clamps it; reset goes back to the start")
    func setAndReset() throws {
        var c = try canvas()
        c.set(PhotoPlacement(zoom: 50, rotation: 0, offset: EditorPoint(x: 30, y: -30)))
        #expect(near(c.placement.zoom, 10))
        #expect(near(c.photoPoint(forFramePoint: .zero), EditorPoint(x: 0, y: 3000)))
        c.reset()
        #expect(c.placement == .identity)
    }

    @Test("A resized frame keeps the same picture (offset in frame widths)")
    func resize() throws {
        var c = try canvas()
        c.pan(by: EditorPoint(x: 30, y: 30))
        let bigger = try EditorCanvas(photoSize: c.photoSize, frameSize: EditorSize(width: 600, height: 600),
                                      placement: c.placement)
        #expect(near(bigger.offsetInPoints, EditorPoint(x: 60, y: 60)))
        #expect(near(bigger.photoPoint(forFramePoint: .zero), c.photoPoint(forFramePoint: .zero)))
    }

    @Test("Placement survives encoding")
    func codable() throws {
        let p = PhotoPlacement(zoom: 1.5, rotation: 0.25, offset: EditorPoint(x: 0.1, y: -0.2))
        #expect(try JSONDecoder().decode(PhotoPlacement.self, from: JSONEncoder().encode(p)) == p)
    }
}
