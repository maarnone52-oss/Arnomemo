import ArnomemoDomain
public enum CharacterLibraryError: Error, Equatable, Sendable { case notFound(CharacterID), unreadable(String) }
public protocol CharacterLibrary: Sendable {
    func allCharacters() async throws(CharacterLibraryError) -> [CharacterReference]
    func character(for id: CharacterID) async throws(CharacterLibraryError) -> CharacterReference
}
