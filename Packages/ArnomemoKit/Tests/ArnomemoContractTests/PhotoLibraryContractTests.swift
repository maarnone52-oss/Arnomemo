import Foundation
import Testing
import ArnomemoPhotos
import ArnomemoTestSupport

@Suite("Photo library contract")
struct PhotoLibraryContractTests {
    @Test("InMemoryPhotoLibrary satisfies PhotoLibraryContract")
    func inMemory() async throws {
        try await PhotoLibraryContract.verify { InMemoryPhotoLibrary() }
    }

    @Test("The contract catches a library that ignores duplicates")
    func catchesDuplicates() async {
        await #expect(throws: ContractViolation.self) {
            try await PhotoLibraryContract.verify { InMemoryPhotoLibrary(allowsDuplicates: true) }
        }
    }
}
