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
        let first = UUID()
        model.updateGesture(id: first, translation: CGSize(width: 15, height: 0), magnification: nil, rotation: nil, anchor: .zero)
        model.updateGesture(id: first, translation: CGSize(width: 30, height: 0), magnification: nil, rotation: nil, anchor: .zero)
        model.endGesture()
        #expect(near(model.placement.offset.x, 0.1))

        model.updateGesture(id: UUID(), translation: .zero, magnification: 2, rotation: 0, anchor: .zero)
        model.endGesture()
        #expect(near(model.placement.zoom, 2))
        #expect(near(model.placement.offset.x, 0.2)) // zoom around the frame centre doubles the offset
    }

    @Test("A cancelled gesture (no end) does not make the next one jump back")
    func cancelledGesture() {
        let model = configured()
        model.updateGesture(id: UUID(), translation: CGSize(width: 30, height: 0), magnification: nil, rotation: nil, anchor: .zero)
        // Cancelled by the system: no endGesture(). A new gesture starts.
        model.updateGesture(id: UUID(), translation: CGSize(width: 3, height: 0), magnification: nil, rotation: nil, anchor: .zero)
        #expect(near(model.placement.offset.x, 33.0 / 300))
        model.endGesture()
        model.endGesture()
        #expect(near(model.placement.offset.x, 33.0 / 300))
    }

    @Test("Lifting one finger mid-pinch keeps the zoom and moves on smoothly")
    func fingerLifted() {
        let model = configured()
        let id = UUID()
        model.updateGesture(id: id, translation: CGSize(width: 10, height: 0), magnification: 1, rotation: 0, anchor: .zero)
        model.updateGesture(id: id, translation: CGSize(width: 10, height: 0), magnification: 2, rotation: 0, anchor: .zero)
        let pinched = model.placement
        #expect(near(pinched.zoom, 2))
        // One finger lifted: no pinch values, the drag reports a jumped translation.
        model.updateGesture(id: id, translation: CGSize(width: 80, height: 0), magnification: nil, rotation: nil, anchor: .zero)
        #expect(model.placement == pinched)
        model.updateGesture(id: id, translation: CGSize(width: 110, height: 0), magnification: nil, rotation: nil, anchor: .zero)
        #expect(near(model.placement.zoom, 2))
        #expect(near(model.placement.offset.x, pinched.offset.x + 30.0 / 300))
    }

    @Test("A resize during a gesture is not applied twice")
    func resizeDuringGesture() {
        let model = configured()
        let id = UUID()
        model.updateGesture(id: id, translation: CGSize(width: 30, height: 0), magnification: nil, rotation: nil, anchor: .zero)
        model.configure(photoSize: CGSize(width: 2000, height: 1500), frameSize: CGSize(width: 600, height: 600))
        model.updateGesture(id: id, translation: CGSize(width: 60, height: 0), magnification: nil, rotation: nil, anchor: .zero)
        #expect(near(model.placement.offset.x, 0.1))
    }

    @Test("The photo is drawn only once the layout is known")
    func configuredFlag() {
        let model = TextureEditorModel()
        #expect(!model.isConfigured)
        model.configure(photoSize: CGSize(width: 2000, height: 1500), frameSize: CGSize(width: 300, height: 300))
        #expect(model.isConfigured)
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
        #expect(model.rotationText(locale: Locale(identifier: "en_US")) == "15°")
        let italian = try #require(Bundle.main.path(forResource: "it", ofType: "lproj").flatMap(Bundle.init(path:)))
        #expect(L10n.string("Zoom %lld percent, rotation %lld degrees", bundle: italian)
                == "Zoom %lld per cento, rotazione %lld gradi")
        #expect(L10n.string("Use for a character", bundle: italian) == "Usa per un personaggio")
        #expect(L10n.string("Nothing is saved yet: saving comes in a later step.", bundle: italian)
                == "Per ora non si salva niente: il salvataggio arriverà in un passo successivo.")
    }

    @Test("-ArnoOpenEditor is understood")
    func launchOption() {
        #expect(LaunchOptions(arguments: ["x", "-ArnoOpenEditor"]).opensEditor)
        #expect(!LaunchOptions(arguments: ["x"]).opensEditor)
    }
}
