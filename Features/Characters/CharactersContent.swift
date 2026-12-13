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
                    message: "Add photos from your library or from your files. They stay on this device."
                )
            } else {
                SectionLabel("Photos")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: ArnoSpacing.l)], spacing: ArnoSpacing.l) {
                    ForEach(model.photos) { photo in
                        PhotoThumbnail(photo: photo) { model.remove(photo.id) }
                    }
                }
                Text("Photos are not saved yet: saving arrives with the next step (M02-P02).")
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

            ForEach(model.rejections) { rejection in
                InlineError(rejection.error.message)
            }
        }
        .onChange(of: pickerItems) { _, items in
            guard !items.isEmpty else { return }
            Task { await importPicked(items) }
        }
        .fileImporter(isPresented: $showsFileImporter,
                      allowedContentTypes: [.jpeg, .heic, .png],
                      allowsMultipleSelection: true) { result in
            importFiles(result)
        }
    }

    private func importPicked(_ items: [PhotosPickerItem]) async {
        model.clearRejections()
        var loaded: [Data] = []
        var failures = 0
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self) {
                loaded.append(data)
            } else {
                failures += 1
            }
        }
        model.importPhotos(loaded)
        for _ in 0..<failures { model.recordUnreadable() }
        pickerItems = []
    }

    private func importFiles(_ result: Result<[URL], Error>) {
        model.clearRejections()
        guard case .success(let urls) = result else { return }
        var loaded: [Data] = []
        var failures = 0
        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            if let data = try? Data(contentsOf: url) { loaded.append(data) } else { failures += 1 }
        }
        model.importPhotos(loaded)
        for _ in 0..<failures { model.recordUnreadable() }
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
        case .unsupportedFormat: return LocalizedStringKey("Only JPEG, HEIC and PNG photos can be added.")
        case .fileTooLarge: return LocalizedStringKey("This photo is larger than 50 MB.")
        case .imageTooSmall: return LocalizedStringKey("This photo is too small (under 64 pixels on a side).")
        case .imageTooLarge: return LocalizedStringKey("This photo is too large (over 12,000 pixels on a side).")
        case .unreadable: return LocalizedStringKey("This file could not be read as a photo.")
        }
    }
}
