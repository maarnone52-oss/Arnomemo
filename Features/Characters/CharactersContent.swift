import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
import ArnomemoPhotos

/// Characters section: for now, the first step of making a character —
/// adding photos. Imported photos come first, the buttons that add more sit
/// below them (owner rule), and any problems appear under the buttons.
struct CharactersContent: View {
    @Environment(PhotoImportModel.self) private var model
    @Environment(CutoutLibraryModel.self) private var cutouts
    @State private var pendingCutoutDeletion: UUID?
    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var showsFileImporter = false
    @State private var openedPhoto: PhotoID?
    @State private var pendingDeletion: PhotoID?
    @State private var openedFirstPhoto = false

    var body: some View {
        VStack(alignment: .leading, spacing: ArnoSpacing.xl) {
            // Cut-outs stay even if their photo is deleted (independent copies).
            if !cutouts.cutouts.isEmpty {
                SectionLabel("Cut-outs")
                ScrollView(.horizontal) {
                    HStack(spacing: ArnoSpacing.m) {
                        ForEach(cutouts.cutouts) { cutout in
                            CutoutTile(cutout: cutout)
                                .contextMenu {
                                    Button("Delete cut-out", role: .destructive) { pendingCutoutDeletion = cutout.id }
                                        .disabled(cutouts.isBusy)
                                }
                                .accessibilityAction(named: Text("Delete cut-out")) {
                                    if !cutouts.isBusy { pendingCutoutDeletion = cutout.id }
                                }
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
            // Problems with cut-outs appear under them.
            if let problem = cutouts.problem {
                InlineError(problem)
            }
            if model.photos.isEmpty {
                EmptyState(
                    systemImage: AppSection.characters.systemImage,
                    title: "No photos yet",
                    message: "Add photos from your library or from your files. They are saved on this device only, without location."
                )
            } else {
                SectionLabel("Photos")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: ArnoSpacing.l)], spacing: ArnoSpacing.l) {
                    ForEach(model.newestFirst) { photo in
                        PhotoThumbnail(photo: photo, isBusy: model.isBusy,
                                       open: { openedPhoto = photo.id },
                                       remove: { pendingDeletion = photo.id })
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
            .disabled(model.isBusy)

            if model.isBusy {
                ProgressView { Text("Adding photos…") }
                    .tint(ArnoColor.accent.color)
                    .foregroundStyle(ArnoColor.textSecondary.color)
                    .frame(maxWidth: .infinity)
            }

            ForEach(model.rejectionGroups) { group in
                InlineError(group.message, count: group.count)
            }
        }
        .navigationDestination(item: $openedPhoto) { id in
            if let photo = model.photos.first(where: { $0.id == id }) {
                PhotoDetailView(photo: photo) { openedPhoto = nil }
            } else {
                // The photo vanished while open: say so instead of a blank screen.
                EmptyState(systemImage: "photo", title: "Photo", message: "This photo is no longer available.")
            }
        }
        .onChange(of: model.photos.map(\.id)) { _, ids in
            if let opened = openedPhoto, !ids.contains(opened) { openedPhoto = nil }
        }
        .confirmationDialog("Delete this cut-out?", isPresented: Binding(
            get: { pendingCutoutDeletion != nil },
            set: { if !$0 { pendingCutoutDeletion = nil } }
        ), titleVisibility: .visible) {
            Button("Delete cut-out", role: .destructive) {
                if let id = pendingCutoutDeletion { Task { await cutouts.delete(id) } }
                pendingCutoutDeletion = nil
            }
            Button("Cancel", role: .cancel) { pendingCutoutDeletion = nil }
        } message: {
            Text("It will be removed from this device. The photo stays.")
        }
        .deletePhotoConfirmation(isPresented: Binding(
            get: { pendingDeletion != nil },
            set: { if !$0 { pendingDeletion = nil } }
        )) {
            if let id = pendingDeletion { Task { await model.remove(id) } }
            pendingDeletion = nil
        }
        #if DEBUG
        .onChange(of: model.photos.count, initial: true) { _, count in
            guard LaunchOptions().opensFirstPhoto, !openedFirstPhoto, count > 0 else { return }
            openedFirstPhoto = true
            openedPhoto = model.newestFirst.first?.id
        }
        #endif
        .onChange(of: pickerItems) { _, items in
            guard !items.isEmpty, !model.isBusy else { return }
            Task { await importPicked(items) }
        }
        .fileImporter(isPresented: $showsFileImporter,
                      allowedContentTypes: [.jpeg, .heic, .heif, .png],
                      allowsMultipleSelection: true) { result in
            importFiles(result)
        }
    }

    /// Loads and saves picked photos one at a time (low memory).
    private func importPicked(_ items: [PhotosPickerItem]) async {
        pickerItems = []
        await model.beginImport()
        var failures = 0
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self) {
                await model.importOne(data)
            } else {
                failures += 1
            }
        }
        model.endImport(unreadableCount: failures)
    }

    /// Reads and saves chosen files one at a time; oversized files are
    /// refused before they are read.
    private func importFiles(_ result: Result<[URL], Error>) {
        let maximumBytes = model.policy.maximumBytes
        Task {
            await model.beginImport()
            guard case .success(let urls) = result else {
                model.endImport(unreadableCount: 1)
                return
            }
            var failures = 0
            var tooLarge = 0
            for url in urls {
                let outcome = await Task.detached(priority: .userInitiated) { () -> FileRead in
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > maximumBytes {
                        return .tooLarge
                    }
                    guard let data = try? Data(contentsOf: url) else { return .unreadable }
                    return .data(data)
                }.value
                switch outcome {
                case .data(let data): await model.importOne(data)
                case .tooLarge: tooLarge += 1
                case .unreadable: failures += 1
                }
            }
            model.endImport(unreadableCount: failures, tooLargeCount: tooLarge)
        }
    }
}

private enum FileRead: Sendable {
    case data(Data)
    case tooLarge
    case unreadable
}

/// One imported photo in a paper frame, with a way to remove it.
private struct PhotoThumbnail: View {
    let photo: ImportedPhoto
    var isBusy = false
    let open: () -> Void
    let remove: () -> Void

    var body: some View {
        Button(action: open) {
            frame
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Photo"))
        .accessibilityValue(Text("\(photo.pixelWidth) by \(photo.pixelHeight)"))
        .accessibilityHint(Text("Opens the photo"))
        .accessibilityActions {
            if !isBusy { Button("Remove photo", action: remove) }
        }
        .overlay(alignment: .topTrailing) { removeButton }
        .contextMenu {
            Button("Remove photo", role: .destructive, action: remove).disabled(isBusy)
        }
    }

    private var frame: some View {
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
    }

    private var removeButton: some View {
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
            .disabled(isBusy)
            .offset(x: ArnoSpacing.m, y: -ArnoSpacing.m)
            .accessibilityHidden(true) // the photo exposes "Remove photo" as an action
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
        case .locationNotRemovable: return LocalizedStringKey("This photo's location could not be removed, so it was not added.")
        }
    }
}
