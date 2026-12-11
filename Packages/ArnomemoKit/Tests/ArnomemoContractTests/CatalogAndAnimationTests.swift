import Foundation
import Testing
import ArnomemoDomain
import ArnomemoTemplates
import ArnomemoCharacters
import ArnomemoAnimation
import ArnomemoTestSupport

@Suite("Templates and characters")
struct CatalogTests {
    @Test("Template descriptors validate frame rate and frame count")
    func descriptorValidation() throws {
        let id = try TemplateID("wave")
        let wave = try TemplateDescriptor(id: id, name: "Wave", frameRate: 30, frameCount: 90)
        #expect(wave.duration == 3)
        #expect(throws: TemplateValidationError.invalidFrameRate(0)) {
            try TemplateDescriptor(id: id, name: "Wave", frameRate: 0, frameCount: 90)
        }
        #expect(throws: TemplateValidationError.invalidFrameRate(121)) {
            try TemplateDescriptor(id: id, name: "Wave", frameRate: 121, frameCount: 90)
        }
        #expect(throws: TemplateValidationError.invalidFrameCount(0)) {
            try TemplateDescriptor(id: id, name: "Wave", frameRate: 30, frameCount: 0)
        }
        #expect(throws: TemplateValidationError.emptyName) {
            try TemplateDescriptor(id: id, name: "  ", frameRate: 30, frameCount: 1)
        }
    }

    @Test("Template catalog finds templates and reports unknown IDs")
    func templateCatalog() async throws {
        let wave = try TemplateDescriptor(id: TemplateID("wave"), name: "Wave", frameRate: 30, frameCount: 90)
        let catalog = StubTemplateCatalog(templates: [wave])
        #expect(try await catalog.allTemplates() == [wave])
        #expect(try await catalog.template(for: wave.id) == wave)
        let missing = try TemplateID("missing")
        await #expect(throws: TemplateCatalogError.notFound(missing)) {
            try await catalog.template(for: missing)
        }
    }

    @Test("Character library finds characters and reports unknown IDs")
    func characterLibrary() async throws {
        let nonna = try CharacterReference(id: CharacterID(), displayName: "Nonna")
        let library = StubCharacterLibrary(characters: [nonna])
        #expect(try await library.character(for: nonna.id) == nonna)
        let missing = CharacterID()
        await #expect(throws: CharacterLibraryError.notFound(missing)) {
            try await library.character(for: missing)
        }
    }
}

@Suite("Animation playback")
struct AnimationPlaybackTests {
    private func request(frames: Int = 90) throws -> AnimationRequest {
        AnimationRequest(
            template: try TemplateDescriptor(id: TemplateID("wave"), name: "Wave", frameRate: 30, frameCount: frames),
            character: try CharacterReference(id: CharacterID(), displayName: "Nonna")
        )
    }

    @Test("Load, play, advance, pause and stop follow the state machine")
    func happyPath() throws {
        var machine = PlaybackStateMachine()
        #expect(machine.state == .idle)
        let request = try request()
        try machine.load(request)
        #expect(machine.state == .ready)
        try machine.play()
        #expect(machine.state == .playing(frame: 0))
        try machine.advance(to: 45)
        #expect(machine.state == .playing(frame: 45))
        try machine.pause()
        #expect(machine.state == .paused(frame: 45))
        try machine.play()
        #expect(machine.state == .playing(frame: 45))
        try machine.advance(to: 89)
        #expect(machine.state == .finished)
        machine.stop()
        #expect(machine.state == .ready)
        #expect(machine.request == request)
    }

    @Test("Playing before loading is an explicit error")
    func playBeforeLoad() {
        var machine = PlaybackStateMachine()
        #expect(throws: AnimationError.nothingLoaded) { try machine.play() }
    }

    @Test("Pausing when not playing is an invalid transition")
    func pauseWhenReady() throws {
        var machine = PlaybackStateMachine()
        try machine.load(try request())
        #expect(throws: AnimationError.invalidTransition(from: .ready, command: .pause)) { try machine.pause() }
    }

    @Test("Advancing beyond the template is rejected")
    func frameOutOfRange() throws {
        var machine = PlaybackStateMachine()
        try machine.load(try request(frames: 10))
        try machine.play()
        #expect(throws: AnimationError.frameOutOfRange(frame: 10, frameCount: 10)) { try machine.advance(to: 10) }
        #expect(throws: AnimationError.frameOutOfRange(frame: -1, frameCount: 10)) { try machine.advance(to: -1) }
    }

    @Test("Frame clock is deterministic", arguments: [
        (0.0, 0), (0.0333, 0), (1.0 / 30.0, 1), (1.0, 30), (2.999, 89), (-1.0, 0),
    ])
    func frameClock(elapsed: Double, expected: Int) {
        #expect(FrameClock.frame(at: elapsed, frameRate: 30) == expected)
    }

    @Test("A one-frame template finishes on its only frame")
    func oneFrameTemplate() throws {
        var machine = PlaybackStateMachine()
        try machine.load(try request(frames: 1))
        try machine.play()
        try machine.advance(to: 0)
        #expect(machine.state == .finished)
    }

    @Test("Frame clock never traps on extreme input", arguments: [Double.infinity, .nan, 1e300, -.infinity])
    func frameClockExtremes(elapsed: Double) {
        let frame = FrameClock.frame(at: elapsed, frameRate: 30)
        #expect(frame >= 0)
    }

    @Test("FakeAnimationPlayer exposes the contract through the state machine")
    func fakePlayer() async throws {
        let player = FakeAnimationPlayer()
        await #expect(throws: AnimationError.nothingLoaded) { try await player.play() }
        try await player.load(try request())
        try await player.play()
        #expect(await player.state == .playing(frame: 0))
        await player.stop()
        #expect(await player.state == .ready)
    }
}
