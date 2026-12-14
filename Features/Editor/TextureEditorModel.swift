import CoreGraphics
import Foundation
import Observation
import ArnomemoCharacters

/// State of the character editor's photo placement. Gestures report values
/// cumulative from their start, so each update starts again from the
/// placement the gesture began with.
@Observable
@MainActor
final class TextureEditorModel {
    static let zoomStep = 1.25
    static let rotationStep = 15 * Double.pi / 180
    static let nudgeStep = 10.0

    private var canvas: EditorCanvas?
    private var pending: PhotoPlacement
    private var gestureBase: EditorCanvas?

    init(placement: PhotoPlacement = .identity) { pending = placement }

    var placement: PhotoPlacement { canvas?.placement ?? pending }
    /// Points per photo pixel, for drawing (1 before the layout is known).
    var displayScale: Double { canvas?.displayScale ?? 1 }
    var offsetInPoints: CGPoint {
        let o = canvas?.offsetInPoints ?? .zero
        return CGPoint(x: o.x, y: o.y)
    }

    /// Called with the decoded photo size and the frame size on screen; the
    /// placement is kept (it does not depend on the frame size).
    func configure(photoSize: CGSize, frameSize: CGSize) {
        guard let next = try? EditorCanvas(
            photoSize: EditorSize(width: photoSize.width, height: photoSize.height),
            frameSize: EditorSize(width: frameSize.width, height: frameSize.height),
            placement: placement) else { return }
        if next != canvas { canvas = next }
        gestureBase = nil
    }

    func beginGesture() { gestureBase = canvas }

    /// `anchor`: where the gesture started, relative to the frame centre.
    func updateGesture(translation: CGSize, magnification: Double, rotation: Double, anchor: CGPoint) {
        if gestureBase == nil { gestureBase = canvas }
        guard var next = gestureBase else { return }
        let move = EditorPoint(x: translation.width, y: translation.height)
        let pivot = EditorPoint(x: anchor.x + move.x, y: anchor.y + move.y)
        next.pan(by: move)
        next.zoom(by: magnification, around: pivot)
        next.rotate(by: rotation, around: pivot)
        canvas = next
    }

    func endGesture() { gestureBase = nil }

    // RED skeleton for review fixes
    var isConfigured: Bool { false }
    func updateGesture(id: UUID, translation: CGSize, magnification: Double?, rotation: Double?, anchor: CGPoint) {
        updateGesture(translation: translation, magnification: magnification ?? 1, rotation: rotation ?? 0, anchor: anchor)
    }
    func rotationText(locale: Locale) -> String { rotationText }

    func zoomIn() { edit { $0.zoom(by: Self.zoomStep, around: .zero) } }
    func zoomOut() { edit { $0.zoom(by: 1 / Self.zoomStep, around: .zero) } }
    func rotateLeft() { edit { $0.rotate(by: -Self.rotationStep, around: .zero) } }
    func rotateRight() { edit { $0.rotate(by: Self.rotationStep, around: .zero) } }
    func nudge(dx: Double, dy: Double) {
        edit { $0.pan(by: EditorPoint(x: dx * Self.nudgeStep, y: dy * Self.nudgeStep)) }
    }
    func reset() {
        pending = .identity
        edit { $0.reset() }
    }

    private func edit(_ change: (inout EditorCanvas) -> Void) {
        guard var next = canvas else { return }
        change(&next)
        canvas = next
        gestureBase = nil
    }

    var zoomPercent: Int { Int((placement.zoom * 100).rounded()) }
    var rotationDegrees: Int { Int((placement.rotation * 180 / Double.pi).rounded()) }

    func zoomText(locale: Locale) -> String {
        placement.zoom.formatted(.percent.precision(.fractionLength(0)).locale(locale))
    }

    var rotationText: String { "\(rotationDegrees)°" }
}
