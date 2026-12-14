import CoreGraphics
import SwiftUI
import ArnomemoCharacters
import ArnomemoPhotos

/// Character editor, step 1: the user places a photo by hand in a square
/// frame (move, zoom, rotate). Manual only — nothing is detected
/// automatically, and nothing is saved yet (M03-P03).
struct TextureEditorView: View {
    let photo: ImportedPhoto

    @Environment(PhotoImportModel.self) private var library
    @Environment(\.locale) private var locale
    @State private var editor: TextureEditorModel
    @State private var image: CGImage?
    @State private var loading = true
    @State private var gestureActive = false

    init(photo: ImportedPhoto, placement: PhotoPlacement = .identity) {
        self.photo = photo
        _editor = State(initialValue: TextureEditorModel(placement: placement))
    }

    var body: some View {
        ZStack {
            ArnoColor.background.color.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: ArnoSpacing.xl) {
                    canvas
                    // Controls below the canvas they change (owner rule).
                    controls
                    VStack(alignment: .leading, spacing: ArnoSpacing.s) {
                        Text(hint)
                        Text("Nothing is saved yet: saving comes in M03-P03.")
                    }
                    .font(ArnoFont.caption)
                    .foregroundStyle(ArnoColor.textSecondary.color)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: ArnoLayout.readableWidth)
                .padding(ArnoSpacing.xl)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .navigationTitle(Text("Character editor"))
        .task(id: photo.id) {
            loading = true
            image = await library.largeImage(for: photo.id)
            loading = false
        }
    }

    private var hint: LocalizedStringKey {
        #if os(macOS)
        "Drag to move. Pinch or turn on the trackpad to zoom or rotate. Arrow keys move the photo; ⌘+ and ⌘− zoom, ⌘0 starts again."
        #else
        "Drag to move. Pinch to zoom, turn two fingers to rotate. Put the face inside the frame."
        #endif
    }

    // MARK: Canvas

    private var canvas: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let side = max(min(size.width, size.height) - 2 * ArnoSpacing.xl, 1)
            ZStack {
                ArnoColor.sidebar.color
                if let image {
                    let scale = editor.displayScale
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .frame(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
                        .rotationEffect(.radians(editor.placement.rotation))
                        .offset(x: editor.offsetInPoints.x, y: editor.offsetInPoints.y)
                        .accessibilityHidden(true)
                } else if loading {
                    ProgressView { Text("Loading photo…") }.tint(ArnoColor.accent.color)
                }
                FrameMask(side: side).allowsHitTesting(false)
            }
            .frame(width: size.width, height: size.height)
            .clipShape(RoundedRectangle(cornerRadius: ArnoRadius.card))
            .contentShape(Rectangle())
            .gesture(placementGesture(canvasSize: size))
            .onChange(of: side, initial: true) { _, _ in configure(side: side) }
            .onChange(of: image.map { CGSize(width: $0.width, height: $0.height) }) { _, _ in configure(side: side) }
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(minHeight: 220)
        .focusable()
        .onKeyPress(.leftArrow) { editor.nudge(dx: -1, dy: 0); return .handled }
        .onKeyPress(.rightArrow) { editor.nudge(dx: 1, dy: 0); return .handled }
        .onKeyPress(.upArrow) { editor.nudge(dx: 0, dy: -1); return .handled }
        .onKeyPress(.downArrow) { editor.nudge(dx: 0, dy: 1); return .handled }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Photo in the frame"))
        .accessibilityValue(Text("Zoom \(editor.zoomPercent) percent, rotation \(editor.rotationDegrees) degrees"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: editor.zoomIn()
            case .decrement: editor.zoomOut()
            @unknown default: break
            }
        }
        .accessibilityAction(named: Text("Rotate left")) { editor.rotateLeft() }
        .accessibilityAction(named: Text("Rotate right")) { editor.rotateRight() }
        .accessibilityAction(named: Text("Reset")) { editor.reset() }
    }

    private func configure(side: CGFloat) {
        guard let image else { return }
        editor.configure(photoSize: CGSize(width: image.width, height: image.height),
                         frameSize: CGSize(width: side, height: side))
    }

    /// Move, pinch and rotate together; values are cumulative from the start.
    private func placementGesture(canvasSize: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .simultaneously(with: MagnifyGesture().simultaneously(with: RotateGesture()))
            .onChanged { value in
                if !gestureActive {
                    gestureActive = true
                    editor.beginGesture()
                }
                let magnify = value.second?.first
                let rotate = value.second?.second
                let anchor: CGPoint
                if let unit = magnify?.startAnchor ?? rotate?.startAnchor {
                    anchor = CGPoint(x: (unit.x - 0.5) * canvasSize.width, y: (unit.y - 0.5) * canvasSize.height)
                } else if let start = value.first?.startLocation {
                    anchor = CGPoint(x: start.x - canvasSize.width / 2, y: start.y - canvasSize.height / 2)
                } else {
                    anchor = .zero
                }
                editor.updateGesture(translation: value.first?.translation ?? .zero,
                                     magnification: Double(magnify?.magnification ?? 1),
                                     rotation: Double(rotate?.rotation.radians ?? 0),
                                     anchor: anchor)
            }
            .onEnded { _ in
                gestureActive = false
                editor.endGesture()
            }
    }

    // MARK: Controls

    private var controls: some View {
        VStack(alignment: .leading, spacing: ArnoSpacing.m) {
            Text(verbatim: "\(editor.zoomText(locale: locale))  ·  \(editor.rotationText)")
                .font(ArnoFont.bodyEmphasis.monospacedDigit())
                .foregroundStyle(ArnoColor.textPrimary.color)
                .accessibilityHidden(true)
            FlowRow(spacing: ArnoSpacing.m) {
                CircleIconButton(systemImage: "minus.magnifyingglass", accessibilityLabel: "Zoom out") { editor.zoomOut() }
                    .keyboardShortcut("-", modifiers: .command)
                CircleIconButton(systemImage: "plus.magnifyingglass", accessibilityLabel: "Zoom in") { editor.zoomIn() }
                    .keyboardShortcut("+", modifiers: .command)
                CircleIconButton(systemImage: "rotate.left", accessibilityLabel: "Rotate left") { editor.rotateLeft() }
                CircleIconButton(systemImage: "rotate.right", accessibilityLabel: "Rotate right") { editor.rotateRight() }
                Button("Reset") { editor.reset() }
                    .buttonStyle(SecondaryButtonStyle())
                    .keyboardShortcut("0", modifiers: .command)
                    .fixedSize()
            }
        }
    }
}

/// Dims everything outside the square frame and outlines the frame.
private struct FrameMask: View {
    let side: CGFloat

    var body: some View {
        GeometryReader { proxy in
            let rect = CGRect(x: (proxy.size.width - side) / 2, y: (proxy.size.height - side) / 2,
                              width: side, height: side)
            ZStack {
                Path { path in
                    path.addRect(CGRect(origin: .zero, size: proxy.size))
                    path.addRoundedRect(in: rect, cornerSize: CGSize(width: ArnoRadius.card, height: ArnoRadius.card))
                }
                .fill(Color.black.opacity(0.55), style: FillStyle(eoFill: true))
                RoundedRectangle(cornerRadius: ArnoRadius.card)
                    .stroke(ArnoColor.accent.color, lineWidth: 2)
                    .frame(width: side, height: side)
                    .position(x: rect.midX, y: rect.midY)
            }
        }
        .accessibilityHidden(true)
    }
}
