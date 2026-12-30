import SwiftUI

/// The most recent clipboard items, newest first.
///
/// Populated by `ClipboardManager`, which watches the pasteboard — so this fills up
/// from ⌘C, ⌘X, right-click ▸ Copy, or a Finder file copy, without ClipMate
/// observing keystrokes. It starts empty on a fresh install and is never seeded.
///
/// `PanelView` omits this section entirely while the history is empty, so there is
/// no lonely header and no placeholder text.
struct HistorySection: View {
    @EnvironmentObject private var clipboard: ClipboardManager
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            SectionHeader(title: "Recent", trailing: AnyView(clearButton))

            // Clips are de-duplicated by `ClipboardManager`, and `Clip.id` is a
            // stable key for both text and file entries.
            ForEach(clipboard.history) { clip in
                RowView(
                    icon: clip.icon,
                    title: clip.preview,
                    tooltip: clip.tooltip,
                    monospaced: clip.kind == .text,
                    truncation: clip.kind == .files ? .middle : .tail,
                    isUnavailable: clip.isDangling,
                    pin: pinAffordance(for: clip),
                    extra: textExtraction(for: clip)
                ) {
                    clipboard.copy(clip)
                }
                // Dragging carries the *file URL* for files and images rather than
                // their bytes, which is what makes a drop into Finder produce a
                // real file instead of an inline blob — and it costs no re-encode,
                // since the file already exists on disk.
                .onDrag { dragProvider(for: clip) }
                .contextMenu {
                    if let source = clip.textExtractionSource {
                        Button("Copy Text from Image") {
                            Task { _ = await clipboard.copyRecognizedText(fromImageAt: source) }
                        }
                    }
                    if clip.kind == .text {
                        copyAsMenu(for: clip.text)
                    }
                    if clip.kind == .files, !clip.existingURLs.isEmpty {
                        Button("Show in Finder") {
                            NSWorkspace.shared.activateFileViewerSelecting(clip.existingURLs)
                        }
                    }
                    Button("Remove from history") {
                        clipboard.remove(clip)
                    }
                }
            }
        }
        .animation(Theme.subtle, value: clipboard.history)
    }

    /// "Copy As" for text clips. The changed text is copied as a new clip, so the
    /// original stays in the history.
    @ViewBuilder
    private func copyAsMenu(for text: String) -> some View {
        let transforms = TextTransform.available(for: text)
        if !transforms.isEmpty {
            Menu("Copy As") {
                ForEach(transforms) { transform in
                    Button(transform.label) {
                        clipboard.copy(text: transform.apply(to: text))
                    }
                }
            }
        }
    }

    /// The item handed to the system when a row is dragged out of the panel.
    ///
    /// Multi-file clips offer their first item: SwiftUI's `onDrag` yields a single
    /// provider, so the alternative would be dragging nothing at all.
    private func dragProvider(for clip: Clip) -> NSItemProvider {
        switch clip.kind {
        case .text:
            return NSItemProvider(object: clip.text as NSString)
        case .files, .image:
            guard let url = clip.existingURLs.first else {
                return NSItemProvider(object: clip.preview as NSString)
            }
            return NSItemProvider(contentsOf: url) ?? NSItemProvider(object: url as NSURL)
        }
    }

    /// Image clips (and single image files) get a "copy the text in this image"
    /// button, powered by on-device Vision OCR.
    private func textExtraction(for clip: Clip) -> RowExtraAction? {
        guard let source = clip.textExtractionSource else { return nil }
        return RowExtraAction(
            icon: "text.viewfinder",
            help: "Copy the text in this image",
            perform: { await clipboard.copyRecognizedText(fromImageAt: source) }
        )
    }

    /// Only text clips are pinnable — a pin is a plain string, so a pinned file
    /// would paste as a path rather than as a file.
    private func pinAffordance(for clip: Clip) -> PinAffordance? {
        guard clip.isPinnable else { return nil }
        return PinAffordance(
            isPinned: settings.isPinned(clip.text),
            hasFreeSlot: settings.firstEmptyPinSlot != nil,
            toggle: {
                if settings.isPinned(clip.text) {
                    settings.unpin(clip.text)
                } else {
                    settings.pin(clip.text)
                }
            }
        )
    }

    private var clearButton: some View {
        Button("Clear") {
            clipboard.clearHistory()
        }
        .buttonStyle(.plain)
        .font(.system(size: 9.5, weight: .medium))
        .foregroundStyle(.tertiary)
        .help("Remove every saved clip. Pinned texts are kept.")
    }
}
