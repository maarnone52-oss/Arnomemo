import Foundation
import Testing
import ArnomemoCharacters

private func near(_ a: Double, _ b: Double, _ t: Double = 1e-6) -> Bool { abs(a - b) <= t }
private let degree = Double.pi / 180

@Suite("Cut-out plan (M03-P03)")
struct CutoutTests {
    private let photo = EditorSize(width: 1000, height: 1000)

    @Test("Output is the mask's bounding box in a 512 px frame")
    func outputSize() throws {
        let oval = try CutoutPlan(photoSize: photo, placement: .identity, mask: .faceOval)
        #expect(oval.outputWidth == 369 && oval.outputHeight == 482)
        let square = try CutoutPlan(photoSize: photo, placement: .identity, mask: .square)
        #expect(square.outputWidth == 512 && square.outputHeight == 512)
        #expect(CutoutPlan.defaultTextureSide == 512)
    }

    @Test("Output pixels map to photo pixels like the editor canvas")
    func mapping() throws {
        let square = try CutoutPlan(photoSize: photo, placement: .identity, mask: .square)
        let centre = square.photoPoint(outputX: 256, outputY: 256)
        #expect(near(centre.x, 500) && near(centre.y, 500))
        let corner = square.photoPoint(outputX: 0, outputY: 0)
        #expect(near(corner.x, 0) && near(corner.y, 0))

        let placement = PhotoPlacement(zoom: 1.7, rotation: 25 * degree, offset: EditorPoint(x: 0.1, y: -0.05))
        let plan = try CutoutPlan(photoSize: EditorSize(width: 4000, height: 3000), placement: placement, mask: .faceOval)
        let canvas = try EditorCanvas(photoSize: EditorSize(width: 4000, height: 3000),
                                      frameSize: EditorSize(width: 512, height: 512), placement: placement)
        for (x, y) in [(0.0, 0.0), (100.5, 37.25), (Double(plan.outputWidth), Double(plan.outputHeight))] {
            let frame = EditorPoint(x: x - Double(plan.outputWidth) / 2, y: y - Double(plan.outputHeight) / 2)
            let expected = canvas.photoPoint(forFramePoint: frame)
            let got = plan.photoPoint(outputX: x, outputY: y)
            #expect(near(got.x, expected.x, 1e-6) && near(got.y, expected.y, 1e-6))
        }
    }

    @Test("Placement is resolution independent: same picture from a smaller decode")
    func resolutionIndependent() throws {
        let placement = PhotoPlacement(zoom: 2, rotation: 10 * degree, offset: EditorPoint(x: 0.05, y: 0.02))
        let full = try CutoutPlan(photoSize: EditorSize(width: 4000, height: 3000), placement: placement, mask: .circle)
        let small = try CutoutPlan(photoSize: EditorSize(width: 1000, height: 750), placement: placement, mask: .circle)
        let a = full.photoPoint(outputX: 50, outputY: 80), b = small.photoPoint(outputX: 50, outputY: 80)
        #expect(near(a.x / 4, b.x, 1e-6) && near(a.y / 4, b.y, 1e-6))
    }

    @Test("Alpha: opaque inside, transparent outside, soft on the edge")
    func alpha() throws {
        let oval = try CutoutPlan(photoSize: photo, placement: .identity, mask: .faceOval)
        #expect(oval.alpha(x: oval.outputWidth / 2, y: oval.outputHeight / 2) == 1)
        #expect(oval.alpha(x: 0, y: 0) == 0)
        let edge = oval.alpha(x: 0, y: oval.outputHeight / 2)
        #expect(edge > 0 && edge < 1)
        let bytes = oval.alphaMask()
        #expect(bytes.count == oval.outputWidth * oval.outputHeight)
        #expect(bytes[(oval.outputHeight / 2) * oval.outputWidth + oval.outputWidth / 2] == 255)
        #expect(bytes[0] == 0)
    }

    @Test("Invalid input is refused")
    func invalid() {
        #expect(throws: EditorGeometryError.invalidPhotoSize) {
            try CutoutPlan(photoSize: EditorSize(width: 0, height: 10), placement: .identity, mask: .circle)
        }
        #expect(throws: EditorGeometryError.invalidFrameSize) {
            try CutoutPlan(photoSize: photo, placement: .identity, mask: .circle, textureSide: 8)
        }
    }

    @Test("Recipe survives encoding; store errors have permanent codes")
    func recipeAndCodes() throws {
        let recipe = CutoutRecipe(photoID: UUID(), placement: PhotoPlacement(zoom: 1.2, rotation: 0.1, offset: .zero),
                                  mask: .circle, textureSide: 512, createdAt: Date(timeIntervalSince1970: 1_800_000_000))
        #expect(try JSONDecoder().decode(CutoutRecipe.self, from: JSONEncoder().encode(recipe)) == recipe)
        #expect(CutoutStoreError.storageUnavailable.code.description == "CHR-201")
        #expect(CutoutStoreError.notFound.code.description == "CHR-202")
    }
}
