import CoreGraphics
import Foundation
import Observation
import ArnomemoCharacters

// RED skeleton: API only, behaviour intentionally wrong.
@Observable
@MainActor
final class TextureEditorModel {
    private(set) var placement: PhotoPlacement
    init(placement: PhotoPlacement = .identity) { self.placement = placement }
    func configure(photoSize: CGSize, frameSize: CGSize) {}
    func beginGesture() {}
    func updateGesture(translation: CGSize, magnification: Double, rotation: Double, anchor: CGPoint) {}
    func endGesture() {}
    func zoomIn() {}
    func zoomOut() {}
    func rotateLeft() {}
    func rotateRight() {}
    func nudge(dx: Double, dy: Double) {}
    func reset() {}
    func zoomText(locale: Locale) -> String { "" }
    var rotationText: String { "" }
}

extension LaunchOptions {
    var opensEditor: Bool { false }
}
