import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
import ArnomemoPhotos

/// Characters section: for now, the first step of making a character —
/// adding photos. Imported photos come first, the buttons that add more sit
/// below them (owner rule), and any problems appear under the buttons.
struct CharactersContent: View {
    @Environment(PhotoImportModel.self) private var model
    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var showsFileImporter = false

    var body: some View {
        VStack(alignment: .leading, spacing: ArnoSpacing.xl) {
            if model.photos.isEmpty {
                EmptyState(
                    systemImage: AppSection.characters.systemImage,
                    title: "No photos yet",
                    message: "Add photos from your library or from your files. They are saved on this device only, without location."
                )
            } else {
                SectionLabel("Photos")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: ArnoSpacing.l)], spacing: ArnoSpacing.l) {
                    ForEach(model.photos) { photo in
                        PhotoThumbnail(photo: photo) { Task { await model.remove(photo.id) } }
                    }
                }
                Text("Saved on this device only, without location.")
                    .font(ArnoFont.caption)
                    .foregroundStyle(ArnoColor.textSecondary.color)
            }

            VStack(spacing: ArnoSpacing.s) {
                PhotosPicker(selection: $pickerItems, maxSelectionCount: 20, matching: .images) {
                    Text("Add photos")
                }
                .buttonStyle(PrimaryButtonStyle())

                Button("Choose from files") { showsFileImporter = true }
                    .buttonStyle(SecondaryButtonStyle())
            }
            .disabled(model.isImporting)

            if model.isImporting {
                ProgressView { Text("Adding photos…") }
                    .tint(ArnoColor.accent.color)
                    .foregroundStyle(ArnoColor.textSecondary.color)
                    .frame(maxWidth: .infinity)
            }

            ForEach(model.rejections) { rejection in
                InlineError(rejection.message)
            }
        }
        .onChange(of: pickerItems) { _, items in
            guard !items.isEmpty, !model.isImporting else { return }
            Task { await importPicked(items) }
        }
        .fileImporter(isPresented: $showsFileImporter,
                      allowedContentTypes: [.jpeg, .heic, .heif, .png],
                      allowsMultipleSelection: true) { result in
            importFiles(result)
        }
    }

    private func importPicked(_ items: [PhotosPickerItem]) async {
        var loaded: [Data] = []
        var failures = 0
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self) {
                loaded.append(data)
            } else {
                failures += 1
            }
        }
        pickerItems = []
        await model.importPhotos(loaded, unreadableCount: failures)
    }

    private func importFiles(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result else {
            Task { await model.importPhotos([], unreadableCount: 1) }
            return
        }
        let maximumBytes = model.policy.maximumBytes
        Task {
            // Read the files off the main thread; refuse oversized files
            // before reading them.
            let (loaded, failures, tooLarge) = await Task.detached(priority: .userInitiated) { () -> ([Data], Int, Int) in
                var loaded: [Data] = []
                var failures = 0
                var tooLarge = 0
                for url in urls {
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > maximumBytes {
                        tooLarge += 1
                        continue
                    }
                    if let data = try? Data(contentsOf: url) { loaded.append(data) } else { failures += 1 }
                }
                return (loaded, failures, tooLarge)
            }.value
            await model.importPhotos(loaded, unreadableCount: failures, tooLargeCount: tooLarge)
        }
    }
}

/// One imported photo in a paper frame, with a way to remove it.
private struct PhotoThumbnail: View {
    let photo: ImportedPhoto
    let remove: () -> Void

    var body: some View {
        PhotoFrame {
            Group {
                if let thumbnail = photo.thumbnail {
                    Image(decorative: thumbnail, scale: 1)
                        .resizable()
                        .scaledToFill()
                } else {
                    ArnoColor.sky.color
                }
            }
            .frame(minWidth: 80, maxWidth: .infinity, minHeight: 80)
            .aspectRatio(1, contentMode: .fit)
            .clipped()
        }
        .overlay(alignment: .topTrailing) {
            // Visible remove button (44 pt target), not only a long press.
            Button(action: remove) {
                Image(systemName: "xmark.circle.fill")
                    .font(ArnoFont.headline)
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(ArnoColor.inkOnLight.color, ArnoColor.paper.color)
                    .frame(width: ArnoAccessibility.minimumTapTarget, height: ArnoAccessibility.minimumTapTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .offset(x: ArnoSpacing.m, y: -ArnoSpacing.m)
            .accessibilityHidden(true) // the photo exposes "Remove photo" as an action
        }
        .contextMenu {
            Button("Remove photo", role: .destructive, action: remove)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Photo"))
        .accessibilityValue(Text(verbatim: "\(photo.pixelWidth) × \(photo.pixelHeight)"))
        .accessibilityAction(named: Text("Remove photo"), remove)
    }
}

extension PhotoImportError {
    /// What the person reads under the buttons.
    var message: LocalizedStringKey {
        switch self {
        case .unsupportedFormat: return LocalizedStringKey("Only JPEG, HEIC, HEIF and PNG photos can be added.")
        case .fileTooLarge: return LocalizedStringKey("This photo is larger than 50 MB.")
        case .imageTooSmall: return LocalizedStringKey("This photo is too small (under 64 pixels on a side).")
        case .imageTooLarge: return LocalizedStringKey("This photo is too large (over 12,000 pixels on a side).")
        case .unreadable: return LocalizedStringKey("This file could not be read as a photo.")
        }
    }
}
