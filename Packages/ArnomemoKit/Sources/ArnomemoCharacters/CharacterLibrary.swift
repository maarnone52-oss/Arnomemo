import ArnomemoDiagnostics
import ArnomemoDomain

public enum CharactersModule {
    public static let descriptor = ModuleDescriptor(name: "Characters", dependencies: ["Diagnostics", "Domain"])
}

public enum CharacterLibraryError: Error, Equatable, Sendable {
    case notFound(CharacterID)
    case unreadable(String)
}

/// Read access to the characters the user built in the Character Editor.
/// The editor itself (manual photo texture mapping, M03) and the storage of
/// texture data come later; photos never leave the device.
public protocol CharacterLibrary: Sendable {
    func allCharacters() async throws(CharacterLibraryError) -> [CharacterReference]
    func character(for id: CharacterID) async throws(CharacterLibraryError) -> CharacterReference
}

extension CharacterLibraryError: CodedError {
    public var code: ErrorCode {
        switch self {
        case .notFound: return ErrorCode(domain: "CHR", number: 1)
        case .unreadable: return ErrorCode(domain: "CHR", number: 2)
        }
    }
}
