import SwiftUI

/// Paper frame with a slight tilt, like an instant photo. Holds photos and
/// character pictures; an optional caption sits in the wide bottom border.
struct PhotoFrame<Content: View>: View {
    let caption: LocalizedStringKey?
    let tilt: Double
    let content: Content

    init(caption: LocalizedStringKey? = nil, tilt: Double = PhotoFrameMetrics.tilt, @ViewBuilder content: () -> Content) {
        self.caption = caption
        self.tilt = tilt
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            content
                .clipShape(RoundedRectangle(cornerRadius: ArnoRadius.photo, style: .continuous))
            if let caption {
                Text(caption)
                    .font(ArnoFont.headline)
                    .foregroundStyle(ArnoColor.inkOnLight.color)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .padding(.vertical, ArnoSpacing.m)
            }
        }
        .padding([.horizontal, .top], ArnoSpacing.m)
        .padding(.bottom, caption == nil ? ArnoSpacing.m : 0)
        .background(ArnoColor.paper.color, in: RoundedRectangle(cornerRadius: ArnoRadius.print, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 12, x: 0, y: 8)
        .rotationEffect(.degrees(tilt))
    }
}

enum PhotoFrameMetrics {
    /// Degrees; small so the frame never looks broken.
    static let tilt: Double = -2.5
}

extension PhotoFrame where Content == EmptyView {
    static var defaultTilt: Double { PhotoFrameMetrics.tilt }
}
