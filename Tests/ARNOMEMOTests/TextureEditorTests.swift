import CoreGraphics
import Foundation
import Testing
import ArnomemoCharacters
@testable import ARNOMEMO

private func near(_ a: Double, _ b: Double, _ t: Double = 1e-6) -> Bool { abs(a - b) <= t }
private let degree = Double.pi / 180

@Suite("M03-P01 editor canvas & gestures")
@MainActor
struct TextureEditorTests {
    private func configured() -> TextureEditorModel {
        let model = TextureEditorModel()
        model.configure(photoSize: CGSize(width: 2000, height: 1500), frameSize: CGSize(width: 300, height: 300))
        return model
    }

    @Test("Gestures are cumulative from their start, not added twice")
    func cumulativeGestures() {
        let model = configured()
        model.beginGesture()
        model.updateGesture(translation: CGSize(width: 15, height: 0), magnification: 1, rotation: 0, anchor: .zero)
        model.updateGesture(translation: CGSize(width: 30, height: 0), magnification: 1, rotation: 0, anchor: .zero)
        model.endGesture()
        #expect(near(model.placement.offset.x, 0.1))

        model.beginGesture()
        model.updateGesture(translation: .zero, magnification: 2, rotation: 0, anchor: .zero)
        model.endGesture()
        #expect(near(model.placement.zoom, 2))
        #expect(near(model.placement.offset.x, 0.2)) // zoom around the frame centre doubles the offset
    }

    @Test("An update without a begin still works (finger lifted mid-gesture)")
    func updateWithoutBegin() {
        let model = configured()
        model.updateGesture(translation: CGSize(width: 30, height: 0), magnification: 1, rotation: 0, anchor: .zero)
        model.endGesture()
        model.endGesture()
        #expect(near(model.placement.offset.x, 0.1))
    }

    @Test("Buttons: zoom by 1.25, rotate by 15°, reset")
    func buttons() {
        let model = configured()
        model.zoomIn(); model.zoomIn()
        #expect(near(model.placement.zoom, 1.5625))
        for _ in 0..<20 { model.zoomOut() }
        #expect(near(model.placement.zoom, 0.5))
        model.reset()
        for _ in 0..<6 { model.rotateRight() }
        #expect(near(model.placement.rotation, 90 * degree))
        model.rotateLeft()
        #expect(near(model.placement.rotation, 75 * degree))
        model.reset()
        #expect(model.placement == .identity)
    }

    @Test("Arrow keys nudge the photo by 10 points")
    func nudge() {
        let model = configured()
        model.nudge(dx: 1, dy: -1)
        #expect(near(model.placement.offset.x, 10.0 / 300))
        #expect(near(model.placement.offset.y, -10.0 / 300))
    }

    @Test("A new frame size (iPad rotation, Mac window) keeps the picture")
    func resizeKeepsPlacement() {
        let model = configured()
        model.zoomIn(); model.rotateRight(); model.nudge(dx: 1, dy: 0)
        let before = model.placement
        model.configure(photoSize: CGSize(width: 2000, height: 1500), frameSize: CGSize(width: 500, height: 500))
        #expect(model.placement == before)
    }

    @Test("Placement set before the layout is known is kept")
    func placementBeforeConfigure() {
        let sample = PhotoPlacement(zoom: 1.5, rotation: 10 * degree, offset: EditorPoint(x: 0.05, y: 0))
        let model = TextureEditorModel(placement: sample)
        #expect(model.placement == sample)
        model.configure(photoSize: CGSize(width: 2000, height: 1500), frameSize: CGSize(width: 300, height: 300))
        #expect(model.placement == sample)
    }

    @Test("Readout follows the language; spoken words are translated")
    func texts() throws {
        let model = configured()
        model.zoomIn(); model.rotateRight()
        #expect(model.zoomText(locale: Locale(identifier: "it_IT")).hasPrefix("125"))
        #expect(model.rotationText == "15°")
        let italian = try #require(Bundle.main.path(forResource: "it", ofType: "lproj").flatMap(Bundle.init(path:)))
        #expect(L10n.string("Zoom %lld percent, rotation %lld degrees", bundle: italian)
                == "Zoom %lld per cento, rotazione %lld gradi")
        #expect(L10n.string("Use for a character", bundle: italian) == "Usa per un personaggio")
    }

    @Test("-ArnoOpenEditor is understood")
    func launchOption() {
        #expect(LaunchOptions(arguments: ["x", "-ArnoOpenEditor"]).opensEditor)
        #expect(!LaunchOptions(arguments: ["x"]).opensEditor)
    }
}
