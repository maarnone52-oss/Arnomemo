import CoreGraphics
import Foundation
import Observation
import ArnomemoCharacters

/// State of the character editor's photo placement.
///
/// Gestures report values cumulative from their start, so each update
/// starts again from the placement the gesture began with. A gesture is
/// identified by an ID that the view renews for every new gesture, so a
/// gesture cancelled by the system (no end) cannot leave stale state. When
/// fingers are added or lifted mid-gesture, the current placement becomes
/// the new starting point, so nothing jumps.
@Observable
@MainActor
final class TextureEditorModel {
    static let zoomStep = 1.25
    static let rotationStep = 15 * Double.pi / 180
    static let nudgeStep = 10.0

    private var canvas: EditorCanvas?
    private var pending: PhotoPlacement
    private var gestureID: UUID?
    private var gestureBase: EditorCanvas?
    private var translationOrigin: CGSize = .zero
    private var gestureHadPinch = false

    init(placement: PhotoPlacement = .identity) { pending = placement }

    /// Shape that will be cut out; changing it never moves the photo.
    var mask: MaskShape = .default
    /// Eye, mouth and centre lines over the canvas.
    var showsGuides = true

    var placement: PhotoPlacement { canvas?.placement ?? pending }
    /// True once the photo and frame sizes are known (draw the photo only then).
    var isConfigured: Bool { canvas != nil }
    /// Points per photo pixel, for drawing.
    var displayScale: Double { canvas?.displayScale ?? 1 }
    var offsetInPoints: CGPoint {
        let o = canvas?.offsetInPoints ?? .zero
        return CGPoint(x: o.x, y: o.y)
    }

    /// Called with the decoded photo size and the frame size on screen; the
    /// placement is kept (it does not depend on the frame size), also for a
    /// gesture in progress.
    func configure(photoSize: CGSize, frameSize: CGSize) {
        let photo = EditorSize(width: photoSize.width, height: photoSize.height)
        let frame = EditorSize(width: frameSize.width, height: frameSize.height)
        guard let next = try? EditorCanvas(photoSize: photo, frameSize: frame, placement: placement) else { return }
        if next != canvas { canvas = next }
        if let base = gestureBase {
            gestureBase = try? EditorCanvas(photoSize: photo, frameSize: frame, placement: base.placement)
        }
    }

    /// One update of a combined move/pinch/rotate gesture.
    /// - Parameters:
    ///   - id: the same for every update of one gesture.
    ///   - magnification, rotation: `nil` while fewer than two fingers touch.
    ///   - anchor: where the pinch (or drag) started, relative to the frame centre.
    func updateGesture(id: UUID, translation: CGSize, magnification: Double?, rotation: Double?, anchor: CGPoint) {
        let pinching = magnification != nil || rotation != nil
        if id != gestureID {
            gestureID = id
            gestureBase = canvas
            translationOrigin = .zero
            gestureHadPinch = pinching
        } else if pinching != gestureHadPinch {
            // A finger was added or lifted: continue from where we are.
            gestureBase = canvas
            translationOrigin = translation
            gestureHadPinch = pinching
            if !pinching { return }
        }
        guard var next = gestureBase else { return }
        let move = EditorPoint(x: translation.width - translationOrigin.width,
                               y: translation.height - translationOrigin.height)
        let pivot = EditorPoint(x: anchor.x + move.x, y: anchor.y + move.y)
        next.pan(by: move)
        if let magnification { next.zoom(by: magnification, around: pivot) }
        if let rotation { next.rotate(by: rotation, around: pivot) }
        canvas = next
    }

    func endGesture() {
        gestureID = nil
        gestureBase = nil
    }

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
        endGesture()
    }

    var zoomPercent: Int { Int((placement.zoom * 100).rounded()) }
    var rotationDegrees: Int { Int((placement.rotation * 180 / Double.pi).rounded()) }

    func zoomText(locale: Locale) -> String {
        placement.zoom.formatted(.percent.precision(.fractionLength(0)).locale(locale))
    }

    func rotationText(locale: Locale) -> String {
        rotationDegrees.formatted(.number.locale(locale)) + "°"
    }
}
