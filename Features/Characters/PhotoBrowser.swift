import CoreGraphics
import Foundation
import SwiftUI
import ArnomemoCharacters
import ArnomemoPhotos

extension PhotoImportModel {
    /// Photos for the grid, newest first.
    var newestFirst: [ImportedPhoto] {
        photos.enumerated()
            .sorted { ($0.element.addedAt, $0.offset) > ($1.element.addedAt, $1.offset) }
            .map(\.element)
    }

    /// The photo for the detail screen: upright, at most 2048 px, made off
    /// the main thread. `nil` if the photo is not in the library.
    func largeImage(for id: PhotoID) async -> CGImage? {
        // Prefer decoding straight from the file (no full read into memory).
        if let url = await fileURL(for: id) {
            guard !Task.isCancelled else { return nil }
            return await Task.detached(priority: .userInitiated) {
                LargeImageBox(PhotoMetadataReader.thumbnail(at: url, maxPixelSize: 2048))
            }.value.image
        }
        guard let data = try? await libraryData(for: id), !Task.isCancelled else { return nil }
        return await Task.detached(priority: .userInitiated) {
            LargeImageBox(PhotoMetadataReader.thumbnail(from: data, maxPixelSize: 2048))
        }.value.image
    }
}

private struct LargeImageBox: @unchecked Sendable {
    let image: CGImage?
    init(_ image: CGImage?) { self.image = image }
}

/// Human-readable details of a photo for a given locale.
struct PhotoDetails {
    let dimensions: String
    let megapixels: String
    let formatName: String
    let dateAdded: String

    init(photo: ImportedPhoto, locale: Locale = .current, timeZone: TimeZone = .current) {
        dimensions = "\(photo.pixelWidth) × \(photo.pixelHeight)"
        let mp = Double(photo.pixelWidth * photo.pixelHeight) / 1_000_000
        megapixels = mp.formatted(.number.precision(.fractionLength(1)).locale(locale)) + " MP"
        formatName = Self.name(of: photo.format)
        let style = Date.FormatStyle(date: .abbreviated, time: .shortened, locale: locale,
                                     calendar: locale.calendar, timeZone: timeZone)
        dateAdded = photo.addedAt.formatted(style)
    }

    static func name(of format: PhotoFormat) -> String {
        switch format {
        case .jpeg: return "JPEG"
        case .heic: return "HEIC"
        case .heif: return "HEIF"
        case .png: return "PNG"
        }
    }
}

/// One photo large, with its details and deletion below it.
struct PhotoDetailView: View {
    let photo: ImportedPhoto
    /// Called after the photo was really deleted (the grid then closes this screen).
    let onDeleted: () -> Void

    @Environment(PhotoImportModel.self) private var model
    @Environment(\.locale) private var locale
    @State private var image: CGImage?
    @State private var loading = true
    @State private var confirmsDeletion = false
    @State private var showsEditor = false

    var body: some View {
        let details = PhotoDetails(photo: photo, locale: locale)
        ZStack {
            ArnoColor.background.color.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: ArnoSpacing.xl) {
                    PhotoFrame(tilt: 0) {
                        Group {
                            if let image {
                                Image(decorative: image, scale: 1).resizable().scaledToFit()
                            } else {
                                ArnoColor.surface.color
                                    .aspectRatio(CGFloat(photo.pixelWidth) / CGFloat(max(photo.pixelHeight, 1)), contentMode: .fit)
                                    .overlay {
                                        if loading { ProgressView { Text("Loading photo…") }.tint(ArnoColor.accent.color) }
                                    }
                            }
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("Photo"))
                    .accessibilityValue(Text("\(photo.pixelWidth) by \(photo.pixelHeight)"))

                    // Details and actions below the photo (owner rule).
                    VStack(spacing: 0) {
                        DetailLine(label: "Size", value: "\(details.dimensions) · \(details.megapixels)")
                        Divider().overlay(Color.arnoHairline)
                        DetailLine(label: "Format", value: details.formatName)
                        Divider().overlay(Color.arnoHairline)
                        DetailLine(label: "Added", value: details.dateAdded)
                        Divider().overlay(Color.arnoHairline)
                        DetailLine(label: "Location", localizedValue: "Not saved")
                    }
                    .arnoCard(padding: ArnoSpacing.l)

                    Button("Use for a character") { showsEditor = true }
                        .buttonStyle(PrimaryButtonStyle())

                    Button("Delete photo") { confirmsDeletion = true }
                        .buttonStyle(DestructiveButtonStyle())
                        .disabled(model.isBusy)

                    ForEach(model.rejectionGroups) { group in
                        InlineError(group.message, count: group.count)
                    }
                }
                .frame(maxWidth: ArnoLayout.readableWidth)
                .padding(ArnoSpacing.xl)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(Text("Photo"))
        .navigationDestination(isPresented: $showsEditor) {
            TextureEditorView(photo: photo, placement: Self.editorStartPlacement)
        }
        #if DEBUG
        .onAppear { if LaunchOptions().opensEditor { showsEditor = true } }
        #endif
        .task(id: photo.id) {
            loading = true
            image = await model.largeImage(for: photo.id)
            loading = false
        }
        .deletePhotoConfirmation(isPresented: $confirmsDeletion) {
            Task {
                if await model.remove(photo.id) { onDeleted() }
            }
        }
    }
}

extension PhotoDetailView {
    /// Where the editor starts: centred, or a sample placement for CI
    /// screenshots (`-ArnoOpenEditor`, debug builds).
    static var editorStartPlacement: PhotoPlacement {
        #if DEBUG
        if LaunchOptions().opensEditor {
            return PhotoPlacement(zoom: 1.6, rotation: 12 * Double.pi / 180, offset: EditorPoint(x: 0.08, y: -0.05))
        }
        #endif
        return .identity
    }
}

/// Label on the left, value on the right; stacks at large text sizes.
private struct DetailLine: View {
    let label: LocalizedStringKey
    var value: String? = nil
    var localizedValue: LocalizedStringKey? = nil

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                labelText
                Spacer(minLength: ArnoSpacing.l)
                valueText.multilineTextAlignment(.trailing)
            }
            VStack(alignment: .leading, spacing: ArnoLayout.tightGap) {
                labelText
                valueText
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, ArnoSpacing.m)
        .accessibilityElement(children: .combine)
    }

    private var labelText: some View {
        Text(label).font(ArnoFont.label).foregroundStyle(ArnoColor.textSecondary.color)
    }

    @ViewBuilder private var valueText: some View {
        Group {
            if let localizedValue { Text(localizedValue) } else { Text(verbatim: value ?? "") }
        }
        .font(ArnoFont.bodyEmphasis)
        .foregroundStyle(ArnoColor.textPrimary.color)
    }
}

extension View {
    /// Asks before deleting a photo: deletion cannot be undone.
    func deletePhotoConfirmation(isPresented: Binding<Bool>, delete: @escaping () -> Void) -> some View {
        confirmationDialog(Text("Delete this photo?"), isPresented: isPresented, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: delete)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("It will be removed from this device.")
        }
    }
}
