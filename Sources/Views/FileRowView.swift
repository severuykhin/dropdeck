import SwiftUI
import AppKit

/// Строка файла: перетаскиваемая область (иконка + имя) + кнопка удаления.
/// Drag-out делает AppKit (NSDraggingSource) — это даёт контроль над операцией
/// (всегда .copy) и колбэк завершения (удаляем элемент только при успешном дропе).
struct FileRowView: View {
    let item: ShelfItem
    let onRemove: () -> Void
    let onDragSucceeded: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            DraggableFileItem(item: item, onDragSucceeded: onDragSucceeded)
                .frame(height: 24)
                .layoutPriority(1)

            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Убрать из полки")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(item.isStale ? 0.02 : 0.05))
        )
        .opacity(item.isStale ? 0.5 : 1)
        .help(item.isStale ? "Файл недоступен (перемещён или удалён)" : item.url.path)
    }
}

/// AppKit-обёртка: иконка + имя файла, является источником перетаскивания.
struct DraggableFileItem: NSViewRepresentable {
    let item: ShelfItem
    let onDragSucceeded: () -> Void

    func makeNSView(context: Context) -> DraggableItemNSView {
        DraggableItemNSView(item: item, onDragSucceeded: onDragSucceeded)
    }

    func updateNSView(_ nsView: DraggableItemNSView, context: Context) {
        nsView.update(item: item, onDragSucceeded: onDragSucceeded)
    }
}

final class DraggableItemNSView: NSView, NSDraggingSource {
    private var item: ShelfItem
    private var onDragSucceeded: () -> Void

    private let iconView = NSImageView()
    private let label = NSTextField(labelWithString: "")
    private var mouseDownEvent: NSEvent?

    init(item: ShelfItem, onDragSucceeded: @escaping () -> Void) {
        self.item = item
        self.onDragSucceeded = onDragSucceeded
        super.init(frame: .zero)
        setupContent()
        applyItem()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func update(item: ShelfItem, onDragSucceeded: @escaping () -> Void) {
        self.item = item
        self.onDragSucceeded = onDragSucceeded
        applyItem()
    }

    private func setupContent() {
        iconView.imageScaling = .scaleProportionallyUpOrDown
        label.lineBreakMode = .byTruncatingMiddle
        label.font = .systemFont(ofSize: 12)
        label.allowsExpansionToolTips = true

        let stack = NSStackView(views: [iconView, label])
        stack.orientation = .horizontal
        stack.spacing = 8
        stack.alignment = .centerY
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            iconView.widthAnchor.constraint(equalToConstant: 18),
            iconView.heightAnchor.constraint(equalToConstant: 18),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    private func applyItem() {
        iconView.image = item.icon
        label.stringValue = item.displayName
    }

    // Захватываем события сами, чтобы дочерние вью (иконка/текст) не перехватывали drag.
    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        return bounds.contains(local) ? self : nil
    }

    override func mouseDown(with event: NSEvent) {
        mouseDownEvent = event
    }

    override func mouseDragged(with event: NSEvent) {
        guard !item.isStale, let down = mouseDownEvent else { return }
        let dx = event.locationInWindow.x - down.locationInWindow.x
        let dy = event.locationInWindow.y - down.locationInWindow.y
        guard hypot(dx, dy) >= 4 else { return }   // порог, чтобы не путать клик с дрэгом
        beginDrag(with: down)
        mouseDownEvent = nil
    }

    private func beginDrag(with event: NSEvent) {
        let fileURL = item.url as NSURL          // NSURL умеет писаться на pasteboard как fileURL
        let dragItem = NSDraggingItem(pasteboardWriter: fileURL)

        let icon = item.icon
        let size: CGFloat = 32
        let frame = NSRect(x: 0, y: 0, width: size, height: size)
        dragItem.setDraggingFrame(frame, contents: icon)

        beginDraggingSession(with: [dragItem], event: event, source: self)
    }

    // MARK: NSDraggingSource

    func draggingSession(_ session: NSDraggingSession,
                         sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        // Всегда копия — оригинал в Downloads не трогаем.
        return .copy
    }

    func draggingSession(_ session: NSDraggingSession,
                         endedAt screenPoint: NSPoint,
                         operation: NSDragOperation) {
        // Дроп принят (непустая операция, не "удаление в корзину") → убираем из полки.
        guard !operation.isEmpty, operation != .delete else { return }
        onDragSucceeded()
    }
}
