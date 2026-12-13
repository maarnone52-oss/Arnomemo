#if DEBUG
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Development aid for CI screenshots (`-ArnoSamplePhotos`): drawn squares,
/// not real photos, plus one too small to be accepted (shows the error UI).
enum SamplePhotos {
    static func make() -> [Data] {
        let colors: [(CGFloat, CGFloat, CGFloat)] = [(1, 0.79, 0.29), (0.25, 0.76, 0.79), (0.42, 0.36, 0.78), (0.95, 0.55, 0.66)]
        return colors.compactMap { png(side: 400, rgb: $0) } + [png(side: 20, rgb: (1, 1, 1))].compactMap { $0 }
    }

    private static func png(side: Int, rgb: (CGFloat, CGFloat, CGFloat)) -> Data? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.setFillColor(CGColor(red: rgb.0, green: rgb.1, blue: rgb.2, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: side, height: side))
        context.setFillColor(CGColor(red: 0.96, green: 0.97, blue: 0.98, alpha: 1))
        let s = CGFloat(side)
        context.fillEllipse(in: CGRect(x: s * 0.3, y: s * 0.3, width: s * 0.4, height: s * 0.4))
        guard let image = context.makeImage() else { return nil }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, nil)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }
}
#endif
