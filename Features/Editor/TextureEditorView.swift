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
    @Environment(CutoutLibraryModel.self) private var cutouts
    @State private var lastSaved: SavedCutout?
    @State private var saving = false
    @Environment(\.locale) private var locale
    @State private var editor: TextureEditorModel
    @State private var image: CGImage?
    @State private var loading = true
    /// Renewed for every gesture; resets by itself if the system cancels it.
    @GestureState private var gestureID: UUID?
    @FocusState private var canvasFocused: Bool

    init(photo: ImportedPhoto, placement: PhotoPlacement = .identity) {
        self.photo = photo
        _editor = State(initialValue: TextureEditorModel(placement: placement))
    }

    var body: some View {
        ZStack {
            ArnoColor.background.color.ignoresSafeArea()
            // The canvas stays still (never inside a scroll view, so its
            // gestures never fight scrolling); only the controls scroll.
            VStack(spacing: ArnoSpacing.l) {
                canvas
                    .frame(maxWidth: ArnoLayout.readableWidth)
                    .padding([.horizontal, .top], ArnoSpacing.xl)
                    .layoutPriority(1)
                ScrollView {
                    // Controls below the canvas they change (owner rule).
                    VStack(alignment: .leading, spacing: ArnoSpacing.xl) {
                        controls
                        saveSection
                        VStack(alignment: .leading, spacing: ArnoSpacing.s) {
                            Text(hint)
                            Text("The cut-out is saved on this device only.")
                        }
                        .font(ArnoFont.caption)
                        .foregroundStyle(ArnoColor.textSecondary.color)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: ArnoLayout.readableWidth, alignment: .leading)
                    .padding([.horizontal, .bottom], ArnoSpacing.xl)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(minHeight: 140)
            }
        }
        .navigationTitle(Text("Character editor"))
        .task(id: photo.id) {
            loading = true
            image = await library.largeImage(for: photo.id)
            loading = false
        }
        // "Cut-out saved." describes the photo as it was: hide it after a change.
        .onChange(of: editor.placement) { _, _ in lastSaved = nil }
        .onChange(of: editor.mask) { _, _ in lastSaved = nil }
        #if DEBUG
        .onChange(of: editor.isConfigured) { _, configured in
            // CI screenshots: save one cut-out automatically.
            if configured, LaunchOptions().savesCutout, lastSaved == nil { Task { await save() } }
        }
        #endif
    }

    // MARK: Save

    private var saveSection: some View {
        VStack(alignment: .leading, spacing: ArnoSpacing.m) {
            Button("Save cut-out") { Task { await save() } }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(saving || cutouts.isBusy || !editor.isConfigured)
            if cutouts.isBusy {
                ProgressView { Text("Cutting out…") }
                    .tint(ArnoColor.accent.color)
                    .foregroundStyle(ArnoColor.textSecondary.color)
            }
            // The result appears under the button that made it.
            if let lastSaved {
                HStack(alignment: .center, spacing: ArnoSpacing.l) {
                    CutoutTile(cutout: lastSaved, height: 120)
                    Label("Cut-out saved.", systemImage: "checkmark.circle.fill")
                        .font(ArnoFont.bodyEmphasis)
                        .foregroundStyle(ArnoColor.support.color)
                }
            }
            if let problem = cutouts.problem {
                InlineError(problem)
            }
        }
    }

    private func save() async {
        guard !saving else { return }       // set before any await: no double save
        saving = true
        defer { saving = false }
        guard let url = await library.fileURL(for: photo.id) else { return }
        if let saved = await cutouts.save(photoID: photo.id.rawValue, fileURL: url,
                                          placement: editor.placement, mask: editor.mask) {
            lastSaved = saved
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
                if let image, editor.isConfigured {
                    let scale = editor.displayScale
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .frame(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
                        .rotationEffect(.radians(editor.placement.rotation))
                        .offset(x: editor.offsetInPoints.x, y: editor.offsetInPoints.y)
                        .accessibilityHidden(true)
                } else if loading || image != nil {
                    ProgressView { Text("Loading photo…") }.tint(ArnoColor.accent.color)
                }
                MaskOverlay(layout: MaskLayout(shape: editor.mask, frameSize: EditorSize(width: side, height: side)),
                            side: side, showsGuides: editor.showsGuides)
                    .allowsHitTesting(false)
            }
            .frame(width: size.width, height: size.height)
            .clipShape(RoundedRectangle(cornerRadius: ArnoRadius.card))
            .contentShape(Rectangle())
            .gesture(placementGesture(canvasSize: size))
            .onChange(of: side, initial: true) { _, _ in configure(side: side) }
            .onChange(of: image.map { CGSize(width: $0.width, height: $0.height) }) { _, _ in configure(side: side) }
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(minHeight: 200)
        #if os(macOS)
        .focusable()
        .focused($canvasFocused)
        .onAppear { canvasFocused = true }
        #endif
        .onKeyPress(.leftArrow) { editor.nudge(dx: -1, dy: 0); return .handled }
        .onKeyPress(.rightArrow) { editor.nudge(dx: 1, dy: 0); return .handled }
        .onKeyPress(.upArrow) { editor.nudge(dx: 0, dy: -1); return .handled }
        .onKeyPress(.downArrow) { editor.nudge(dx: 0, dy: 1); return .handled }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Photo in the frame"))
        .accessibilityValue(Text("Zoom \(editor.zoomPercent) percent, rotation \(editor.rotationDegrees) degrees") + Text(verbatim: ", ") + Text(editor.mask.title))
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
            .updating($gestureID) { value, state, _ in
                if state == nil { state = UUID() }
                guard let id = state else { return }
                MainActor.assumeIsolated { apply(value, id: id, canvasSize: canvasSize) }
            }
            .onEnded { _ in editor.endGesture() }
    }

    private func apply(_ value: SimultaneousGesture<DragGesture, SimultaneousGesture<MagnifyGesture, RotateGesture>>.Value,
                       id: UUID, canvasSize: CGSize) {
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
        editor.updateGesture(id: id,
                             translation: value.first?.translation ?? .zero,
                             magnification: magnify.map { Double($0.magnification) },
                             rotation: rotate.map { Double($0.rotation.radians) },
                             anchor: anchor)
    }

    // MARK: Controls

    private var controls: some View {
        VStack(alignment: .leading, spacing: ArnoSpacing.m) {
            Text(verbatim: "\(editor.zoomText(locale: locale))  ·  \(editor.rotationText(locale: locale))")
                .font(ArnoFont.bodyEmphasis.monospacedDigit())
                .foregroundStyle(ArnoColor.textPrimary.color)
                .accessibilityHidden(true)
            SectionLabel("Mask")
            // One row when it fits, otherwise one chip per line (a wrapping
            // layout mis-measured its height inside the scroll view).
            ViewThatFits(in: .horizontal) {
                HStack(spacing: ArnoSpacing.s) { maskChips }
                VStack(alignment: .leading, spacing: ArnoSpacing.s) { maskChips }
            }
            Toggle("Guides", isOn: $editor.showsGuides)
                .font(ArnoFont.bodyEmphasis)
                .foregroundStyle(ArnoColor.textPrimary.color)
                .tint(ArnoColor.support.color)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: ArnoSpacing.m) {
                    zoomButtons
                    rotateButtons
                    resetButton
                }
                VStack(alignment: .leading, spacing: ArnoSpacing.m) {
                    HStack(spacing: ArnoSpacing.m) { zoomButtons }
                    HStack(spacing: ArnoSpacing.m) { rotateButtons }
                    resetButton
                }
            }
        }
    }

    @ViewBuilder private var maskChips: some View {
        ForEach(MaskShape.allCases, id: \.self) { shape in
            ArnoChip(shape.title, isSelected: editor.mask == shape) { editor.mask = shape }
        }
    }

    @ViewBuilder private var zoomButtons: some View {
        CircleIconButton(systemImage: "minus.magnifyingglass", accessibilityLabel: "Zoom out") { editor.zoomOut() }
            .keyboardShortcut("-", modifiers: .command)
        CircleIconButton(systemImage: "plus.magnifyingglass", accessibilityLabel: "Zoom in") { editor.zoomIn() }
            .keyboardShortcut("+", modifiers: .command)
            // ⌘= too: on many keyboards "+" needs Shift.
            .background {
                Button("Zoom in") { editor.zoomIn() }
                    .keyboardShortcut("=", modifiers: .command)
                    .opacity(0)
                    .frame(width: 0, height: 0)
                    .accessibilityHidden(true)
            }
    }

    @ViewBuilder private var rotateButtons: some View {
        CircleIconButton(systemImage: "rotate.left", accessibilityLabel: "Rotate left") { editor.rotateLeft() }
        CircleIconButton(systemImage: "rotate.right", accessibilityLabel: "Rotate right") { editor.rotateRight() }
    }

    private var resetButton: some View {
        Button("Reset") { editor.reset() }
            .buttonStyle(SecondaryButtonStyle())
            .keyboardShortcut("0", modifiers: .command)
            .fixedSize()
    }
}

/// Dims everything outside the mask, outlines it and draws the guides.
private struct MaskOverlay: View {
    let layout: MaskLayout
    /// The frame side the canvas uses (one source, so the drawn mask always
    /// matches the layout that will be cut out).
    let side: CGFloat
    let showsGuides: Bool

    var body: some View {
        GeometryReader { proxy in
            let full = CGRect(origin: .zero, size: proxy.size)
            let frame = CGRect(x: full.midX - side / 2, y: full.midY - side / 2, width: side, height: side)
            let mask = MaskPath.path(for: layout, in: frame)
            ZStack {
                Path { path in
                    path.addRect(full)
                    path.addPath(mask)
                }
                .fill(Color.black.opacity(0.55), style: FillStyle(eoFill: true))
                mask.stroke(ArnoColor.accent.color, lineWidth: 2)
                if showsGuides { guides(in: frame) }
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private func guides(in frame: CGRect) -> some View {
        let g = layout.guides
        let halfWidth = layout.size.width / 2
        let dash = StrokeStyle(lineWidth: 1.5, dash: [6, 5])
        let color = ArnoColor.support.color
        let lines = Path { path in
            path.move(to: CGPoint(x: frame.midX, y: frame.midY + g.top))
            path.addLine(to: CGPoint(x: frame.midX, y: frame.midY + g.bottom))
            for y in [g.eyeLineY, g.mouthLineY] {
                path.move(to: CGPoint(x: frame.midX - halfWidth * 0.8, y: frame.midY + y))
                path.addLine(to: CGPoint(x: frame.midX + halfWidth * 0.8, y: frame.midY + y))
            }
        }
        // Dark halo under the dashes, so they stay visible on light photos.
        lines.stroke(Color.black.opacity(0.4), lineWidth: 3.5)
        lines.stroke(color, style: dash)
        // Small labels at the left end of the lines; hidden when the frame is
        // too small for them to stay off the face.
        if layout.size.width >= 180 {
            guideLabel("Eyes", x: frame.midX - halfWidth * 0.8, y: frame.midY + g.eyeLineY, color: color)
            guideLabel("Mouth", x: frame.midX - halfWidth * 0.8, y: frame.midY + g.mouthLineY, color: color)
        }
    }

    private func guideLabel(_ text: LocalizedStringKey, x: CGFloat, y: CGFloat, color: Color) -> some View {
        // Left of the line's start, so it never covers the face; grows a
        // little with the text size, but stays capped.
        Text(text)
            .font(.system(.caption2, design: .rounded, weight: .semibold))
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .foregroundStyle(ArnoColor.inkOnLight.color)
            .padding(.horizontal, 4)
            .background(color, in: Capsule())
            .fixedSize()
            .frame(width: 120, alignment: .trailing)
            .position(x: x - 64, y: y)
    }
}
