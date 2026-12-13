import Foundation
import ArnomemoDiagnostics
import ArnomemoDomain
import ArnomemoTemplates

public enum AnimationModule {
    public static let descriptor = ModuleDescriptor(name: "Animation", dependencies: ["Diagnostics", "Domain", "Templates"])
}

/// What to play: one template performed by one character.
public struct AnimationRequest: Hashable, Sendable {
    public let template: TemplateDescriptor
    public let character: CharacterReference

    public init(template: TemplateDescriptor, character: CharacterReference) {
        self.template = template
        self.character = character
    }
}

public enum PlaybackState: Hashable, Sendable {
    case idle
    case ready
    case playing(frame: Int)
    case paused(frame: Int)
    case finished
}

public enum PlaybackCommand: Hashable, Sendable {
    case load, play, pause, advance, stop
}

public enum AnimationError: Error, Equatable, Sendable {
    case nothingLoaded
    case invalidTransition(from: PlaybackState, command: PlaybackCommand)
    case frameOutOfRange(frame: Int, frameCount: Int)
}

/// Pure, deterministic playback rules shared by every `AnimationPlayer`
/// (the SpriteKit player in M04+ and the test double).
public struct PlaybackStateMachine: Sendable {
    public private(set) var state: PlaybackState = .idle
    public private(set) var request: AnimationRequest?

    public init() {}

    public mutating func load(_ request: AnimationRequest) throws(AnimationError) {
        switch state {
        case .idle, .ready, .finished:
            self.request = request
            state = .ready
        case .playing, .paused:
            throw .invalidTransition(from: state, command: .load)
        }
    }

    public mutating func play() throws(AnimationError) {
        guard request != nil else { throw .nothingLoaded }
        switch state {
        case .ready, .finished: state = .playing(frame: 0)
        case .paused(let frame): state = .playing(frame: frame)
        case .playing: break
        case .idle: throw .nothingLoaded
        }
    }

    public mutating func pause() throws(AnimationError) {
        guard case .playing(let frame) = state else { throw .invalidTransition(from: state, command: .pause) }
        state = .paused(frame: frame)
    }

    /// Moves playback to `frame`; reaching the last frame finishes playback.
    public mutating func advance(to frame: Int) throws(AnimationError) {
        guard let request else { throw .nothingLoaded }
        guard case .playing = state else { throw .invalidTransition(from: state, command: .advance) }
        let count = request.template.frameCount
        guard (0..<count).contains(frame) else { throw .frameOutOfRange(frame: frame, frameCount: count) }
        state = frame == count - 1 ? .finished : .playing(frame: frame)
    }

    /// Stops and rewinds; the loaded request is kept.
    public mutating func stop() {
        state = request == nil ? .idle : .ready
    }
}

/// Maps elapsed time to a frame index. Deterministic: same input, same frame.
public enum FrameClock {
    /// Tolerance that absorbs floating-point error at exact frame boundaries.
    static let epsilon = 1e-9

    /// Never traps: NaN and non-positive input give 0, values beyond `Int`
    /// range (including +infinity) are clamped to `Int.max`.
    public static func frame(at elapsed: TimeInterval, frameRate: Int) -> Int {
        guard frameRate > 0, !elapsed.isNaN, elapsed > 0 else { return 0 }
        let value = (elapsed * Double(frameRate) + epsilon).rounded(.down)
        return value >= Double(Int.max) ? Int.max : Int(value)
    }
}

/// Plays an `AnimationRequest`. Rendering (SpriteKit) is an implementation
/// detail of the app's Platform Integration layer; this contract stays
/// free of UI frameworks.
public protocol AnimationPlayer: Sendable {
    var state: PlaybackState { get async }
    func load(_ request: AnimationRequest) async throws(AnimationError)
    func play() async throws(AnimationError)
    func pause() async throws(AnimationError)
    func stop() async
}

extension AnimationError: CodedError {
    public var code: ErrorCode {
        switch self {
        case .nothingLoaded: return ErrorCode(domain: "ANI", number: 1)
        case .invalidTransition: return ErrorCode(domain: "ANI", number: 2)
        case .frameOutOfRange: return ErrorCode(domain: "ANI", number: 3)
        }
    }
}
