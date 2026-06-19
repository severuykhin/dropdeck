import AppKit
import SwiftUI

/// Иконка в строке меню + показ/скрытие панели-полки рядом с ней.
@MainActor
final class StatusItemController: NSObject {
    private let statusItem: NSStatusItem
    private let panel: ShelfPanel
    private let store: ShelfStore
    private let loginItem: LoginItemService

    override init() {
        store = ShelfStore()
        loginItem = LoginItemService()
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        panel = ShelfPanel()
        super.init()

        let rootView = ShelfView(
            store: store,
            loginItem: loginItem,
            onClose: { [weak self] in self?.hidePanel() }
        )
        panel.setRootView(rootView)
        configureButton()
    }

    private func configureButton() {
        guard let button = statusItem.button else { return }
        button.image = NSImage(
            systemSymbolName: "tray.and.arrow.down.fill",
            accessibilityDescription: "Dropoff"
        )
        button.image?.isTemplate = true
        button.target = self
        button.action = #selector(togglePanel)
    }

    @objc private func togglePanel() {
        if panel.isVisible {
            hidePanel()
        } else {
            positionPanel()
            panel.makeKeyAndOrderFront(nil)
        }
    }

    private func hidePanel() {
        panel.orderOut(nil)
    }

    /// Привязываем окно под иконкой трея на ТЕКУЩЕМ активном экране.
    /// В macOS строка меню (и иконка трея) переезжает на активный дисплей,
    /// поэтому ориентируемся на фактические координаты иконки и обрезаем
    /// по границам того экрана, где она сейчас находится.
    private func positionPanel() {
        guard let button = statusItem.button, let buttonWindow = button.window else { return }
        let buttonRect = button.convert(button.bounds, to: nil)
        let screenRect = buttonWindow.convertToScreen(buttonRect)

        let screen = activeScreen(forButtonRect: screenRect, buttonWindow: buttonWindow)

        var origin = NSPoint(
            x: screenRect.midX - panel.frame.width / 2,
            y: screenRect.minY - panel.frame.height - 6
        )

        let visible = screen.visibleFrame
        origin.x = min(max(origin.x, visible.minX + 8), visible.maxX - panel.frame.width - 8)
        origin.y = max(origin.y, visible.minY + 8)

        panel.setFrameOrigin(origin)
    }

    /// Экран, на котором сейчас находится иконка трея = активный экран.
    /// Несколько запасных вариантов на случай, если что-то вернёт nil.
    private func activeScreen(forButtonRect rect: NSRect, buttonWindow: NSWindow) -> NSScreen {
        let anchor = NSPoint(x: rect.midX, y: rect.midY)
        if let s = NSScreen.screens.first(where: { $0.frame.contains(anchor) }) { return s }
        if let s = buttonWindow.screen { return s }
        let mouse = NSEvent.mouseLocation
        if let s = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) { return s }
        return NSScreen.main ?? NSScreen.screens.first ?? buttonWindow.screen!
    }
}
