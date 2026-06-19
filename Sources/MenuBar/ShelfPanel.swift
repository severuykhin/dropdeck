import AppKit
import SwiftUI

/// Плавающее окно-полка у строки меню.
/// Ключевое отличие от MenuBarExtra: НЕ прячется при потере фокуса
/// (`hidesOnDeactivate = false`), закрывается только явно.
final class ShelfPanel: NSPanel {
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 420),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = .statusBar
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovable = false
        backgroundColor = .clear
        hasShadow = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }

    /// Borderless-панель по умолчанию не может стать key — разрешаем,
    /// чтобы работали кнопки и меню внутри.
    override var canBecomeKey: Bool { true }

    func setRootView<Content: View>(_ view: Content) {
        let hosting = NSHostingView(rootView: view)
        hosting.autoresizingMask = [.width, .height]
        hosting.frame = contentView?.bounds ?? NSRect(x: 0, y: 0, width: 320, height: 420)
        contentView = hosting
    }
}
