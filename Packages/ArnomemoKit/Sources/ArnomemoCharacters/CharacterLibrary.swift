import ArnomemoDomain

public enum CharactersModule {
    public static let descriptor = ModuleDescriptor(name: "Characters", dependencies: ["Domain"])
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
