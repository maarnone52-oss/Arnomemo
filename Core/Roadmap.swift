import Foundation

/// One of the 12 development milestones (M00–M11). Each milestone has 4 prompts.
struct Milestone: Identifiable, Equatable, Hashable, Sendable {
    let number: Int
    let title: String

    var id: Int { number }

    /// Code such as "M00" or "M08".
    var code: String { String(format: "M%02d", number) }

    /// Prompt codes such as "M00-P01" … "M00-P04".
    var promptCodes: [String] {
        (1...Roadmap.promptsPerMilestone).map { String(format: "%@-P%02d", code, $0) }
    }
}

/// The ARNOMEMO development roadmap. Mirrors `Documentation/ROADMAP.md`.
enum Roadmap {
    static let promptsPerMilestone = 4

    static let milestones: [Milestone] = [
        Milestone(number: 0, title: "Project Foundation"),
        Milestone(number: 1, title: "Design System & App Shell"),
        Milestone(number: 2, title: "Local Photo Import & Library"),
        Milestone(number: 3, title: "Manual Texture Mapping Editor"),
        Milestone(number: 4, title: "SpriteKit Scene Engine"),
        Milestone(number: 5, title: "Deterministic Animation Templates"),
        Milestone(number: 6, title: "Textured Characters in Scenes"),
        Milestone(number: 7, title: "Reminders & Local Notifications"),
        Milestone(number: 8, title: "MVP Integration: Animated Reminders"),
        Milestone(number: 9, title: "Template Library Expansion"),
        Milestone(number: 10, title: "Accessibility, Localization & Polish"),
        Milestone(number: 11, title: "Release Readiness"),
    ]

    /// Milestone at which the app becomes a usable MVP.
    static let mvp: Milestone = milestones[8]

    /// Milestone currently in progress.
    static let current: Milestone = milestones[0]

    static var totalPrompts: Int { milestones.count * promptsPerMilestone }
}
