import Foundation
import ArnomemoDomain
import ArnomemoTemplates
public struct AnimationRequest: Hashable, Sendable { public let template: TemplateDescriptor; public let character: CharacterReference
    public init(template: TemplateDescriptor, character: CharacterReference) { self.template = template; self.character = character } }
public enum PlaybackState: Hashable, Sendable { case idle, ready, playing(frame: Int), paused(frame: Int), finished }
public enum PlaybackCommand: Hashable, Sendable { case load, play, pause, advance, stop }
public enum AnimationError: Error, Equatable, Sendable { case nothingLoaded, invalidTransition(from: PlaybackState, command: PlaybackCommand), frameOutOfRange(frame: Int, frameCount: Int) }
public struct PlaybackStateMachine: Sendable {
    public private(set) var state: PlaybackState = .idle
    public private(set) var request: AnimationRequest?
    public init() {}
    public mutating func load(_ request: AnimationRequest) throws(AnimationError) {}
    public mutating func play() throws(AnimationError) {}
    public mutating func pause() throws(AnimationError) {}
    public mutating func advance(to frame: Int) throws(AnimationError) {}
    public mutating func stop() {}
}
public enum FrameClock { public static func frame(at elapsed: TimeInterval, frameRate: Int) -> Int { -1 } }
public protocol AnimationPlayer: Sendable {
    var state: PlaybackState { get async }
    func load(_ request: AnimationRequest) async throws(AnimationError)
    func play() async throws(AnimationError)
    func pause() async throws(AnimationError)
    func stop() async
}
