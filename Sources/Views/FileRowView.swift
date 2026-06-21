import SwiftUI
import AppKit

/// Строка файла. Вся плашка целиком — перетаскиваемая область (drag-out),
/// кроме кнопки-крестика, которая удаляет элемент.
///
/// Drag-out делает AppKit (NSDraggingSource): операция всегда `.copy`, а
/// удаление из полки — в колбэке завершения, только при успешном дропе.
struct FileRowView: View {
    let item: ShelfItem
    let onRemove: () -> Void
    let onDragSucceeded: () -> Void

    @State private var hovering = false

    private var backgroundOpacity: Double {
        if item.isStale { return 0.02 }
        return hovering ? 0.11 : 0.05
    }

    var body: some View {
        DraggableFileItem(
            item: item,
            onRemove: onRemove,
            onDragSucceeded: onDragSucceeded,
            onHoverChange: { hovering = $0 }
        )
        .frame(maxWidth: .infinity)
        .frame(height: 36)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(backgroundOpacity))
        )
        .opacity(item.isStale ? 0.5 : 1)
        .animation(.easeOut(duration: 0.09), value: hovering)
    }
}

/// AppKit-обёртка: иконка + имя файла + крестик. Источник перетаскивания.
struct DraggableFileItem: NSViewRepresentable {
    let item: ShelfItem
    let onRemove: () -> Void
    let onDragSucceeded: () -> Void
    let onHoverChange: (Bool) -> Void

    func makeNSView(context: Context) -> DraggableItemNSView {
        DraggableItemNSView(
            item: item,
            onRemove: onRemove,
            onDragSucceeded: onDragSucceeded,
            onHoverChange: onHoverChange
        )
    }

    func updateNSView(_ nsView: DraggableItemNSView, context: Context) {
        nsView.update(
            item: item,
            onRemove: onRemove,
            onDragSucceeded: onDragSucceeded,
            onHoverChange: onHoverChange
        )
    }
}

final class DraggableItemNSView: NSView, NSDraggingSource {
    private var item: ShelfItem
    private var onRemove: () -> Void
    private var onDragSucceeded: () -> Void
    private var onHoverChange: (Bool) -> Void

    private let iconView = NSImageView()
    private let label = NSTextField(labelWithString: "")
    private let removeButton = NSButton()
    private var mouseDownEvent: NSEvent?

    private var tileTracking: NSTrackingArea?
    private var buttonTracking: NSTrackingArea?

    init(item: ShelfItem,
         onRemove: @escaping () -> Void,
         onDragSucceeded: @escaping () -> Void,
         onHoverChange: @escaping (Bool) -> Void) {
        self.item = item
        self.onRemove = onRemove
        self.onDragSucceeded = onDragSucceeded
        self.onHoverChange = onHoverChange
        super.init(frame: .zero)
        setupContent()
        applyItem()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func update(item: ShelfItem,
                onRemove: @escaping () -> Void,
                onDragSucceeded: @escaping () -> Void,
                onHoverChange: @escaping (Bool) -> Void) {
        self.item = item
        self.onRemove = onRemove
        self.onDragSucceeded = onDragSucceeded
        self.onHoverChange = onHoverChange
        applyItem()
    }

    private func setupContent() {
        // Иконка — фиксированного размера, не сжимается.
        iconView.imageScaling = .scaleProportionallyUpOrDown
        iconView.setContentHuggingPriority(.required, for: .horizontal)
        iconView.setContentCompressionResistancePriority(.required, for: .horizontal)

        // Имя в одну строку с обрезкой посередине; не распирает строку.
        label.lineBreakMode = .byTruncatingMiddle
        label.maximumNumberOfLines = 1
        label.cell?.truncatesLastVisibleLine = true
        label.font = .systemFont(ofSize: 12)
        label.allowsExpansionToolTips = true
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        // Кнопка удаления — крестик, фиксированного размера.
        removeButton.image = NSImage(systemSymbolName: "xmark.circle.fill",
                                     accessibilityDescription: "Убрать из полки")
        removeButton.imagePosition = .imageOnly
        removeButton.isBordered = false
        removeButton.bezelStyle = .regularSquare
        removeButton.setButtonType(.momentaryChange)
        removeButton.contentTintColor = .secondaryLabelColor
        removeButton.target = self
        removeButton.action = #selector(removeTapped)
        removeButton.toolTip = "Убрать из полки"
        removeButton.setContentHuggingPriority(.required, for: .horizontal)
        removeButton.setContentCompressionResistancePriority(.required, for: .horizontal)

        // Вью не навязывает SwiftUI собственную ширину под содержимое.
        setContentHuggingPriority(.defaultLow, for: .horizontal)
        setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let stack = NSStackView(views: [iconView, label, removeButton])
        stack.orientation = .horizontal
        stack.spacing = 8
        stack.alignment = .centerY
        stack.distribution = .fill
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            iconView.widthAnchor.constraint(equalToConstant: 18),
            iconView.heightAnchor.constraint(equalToConstant: 18),
            removeButton.widthAnchor.constraint(equalToConstant: 16),
            removeButton.heightAnchor.constraint(equalToConstant: 16),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    private func applyItem() {
        iconView.image = item.icon
        label.stringValue = item.displayName
        toolTip = item.isStale ? "Файл недоступен (перемещён или удалён)" : item.url.path
    }

    @objc private func removeTapped() {
        onRemove()
    }

    // MARK: Hover

    override func updateTrackingAreas() {
        super.updateTrackingAreas()

        if let t = tileTracking { removeTrackingArea(t) }
        let tile = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: ["zone": "tile"]
        )
        addTrackingArea(tile)
        tileTracking = tile

        if let b = buttonTracking { removeButton.removeTrackingArea(b) }
        let button = NSTrackingArea(
            rect: removeButton.bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: ["zone": "button"]
        )
        removeButton.addTrackingArea(button)
        buttonTracking = button
    }

    private func zone(of event: NSEvent) -> String {
        (event.trackingArea?.userInfo?["zone"] as? String) ?? "tile"
    }

    override func mouseEntered(with event: NSEvent) {
        if zone(of: event) == "button" {
            removeButton.contentTintColor = .labelColor
        } else {
            onHoverChange(true)
        }
    }

    override func mouseExited(with event: NSEvent) {
        if zone(of: event) == "button" {
            removeButton.contentTintColor = .secondaryLabelColor
        } else {
            onHoverChange(false)
        }
    }

    // Клики по крестику — кнопке (удаление); всё остальное — нам (перетаскивание).
    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        guard bounds.contains(local) else { return nil }
        let buttonRect = removeButton.convert(removeButton.bounds, to: self)
        if !removeButton.isHidden, buttonRect.insetBy(dx: -4, dy: -4).contains(local) {
            return removeButton
        }
        return self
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
        // Отпустили над своей же полкой — это «передумал», возвращаем как было.
        if let window, window.frame.contains(screenPoint) { return }
        // Дроп принят (непустая операция, не "удаление в корзину") → убираем из полки.
        guard !operation.isEmpty, operation != .delete else { return }
        onDragSucceeded()
    }
}
