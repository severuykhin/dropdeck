import AppKit
import SwiftUI

/// Иконка в строке меню + показ/скрытие панели-полки рядом с ней.
@MainActor
final class StatusItemController: NSObject {
    private let statusItem: NSStatusItem
    private let panel: ShelfPanel
    private let store: ShelfStore
    private let loginItem: LoginItemService
    private let panelState = PanelState()

    private var globalClickMonitor: Any?

    override init() {
        store = ShelfStore()
        loginItem = LoginItemService()
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        panel = ShelfPanel()
        super.init()

        let rootView = ShelfView(
            store: store,
            loginItem: loginItem,
            panelState: panelState,
            onClose: { [weak self] in self?.hidePanel() }
        )
        panel.setRootView(rootView)
        configureButton()
        startFollowingActiveScreen()
    }

    deinit {
        if let monitor = globalClickMonitor {
            NSEvent.removeMonitor(monitor)
        }
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    private func configureButton() {
        // Запоминаем позицию иконки между перезапусками (положение, куда
        // пользователь перетащил её ⌘-перетаскиванием, сохранится).
        statusItem.autosaveName = "DropdeckStatusItem"

        guard let button = statusItem.button else { return }
        button.image = NSImage(
            systemSymbolName: "tray.and.arrow.down.fill",
            accessibilityDescription: "Dropdeck"
        )
        button.image?.isTemplate = true
        button.target = self
        button.action = #selector(togglePanel)
    }

    @objc private func togglePanel() {
        if panel.isVisible {
            hidePanel()
        } else {
            showPanel()
        }
    }

    private func showPanel() {
        panelState.isOpen = false          // старт из «свёрнутого» состояния
        panel.alphaValue = 0
        positionPanel()
        panel.makeKeyAndOrderFront(nil)

        // Прозрачность гасим/проявляем на уровне окна — это композитится на GPU
        // и идёт плавно. Лёгкий scale отдаём SwiftUI.
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.15
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
        }
        DispatchQueue.main.async { [weak self] in
            self?.panelState.isOpen = true
        }
    }

    private func hidePanel() {
        panelState.isOpen = false
        panel.orderOut(nil)
        panel.alphaValue = 1   // вернуть на случай следующего показа без анимации
    }

    // MARK: - Живое слежение за активным экраном

    /// Пока полка открыта, переносим её на тот экран, где пользователь
    /// что-то делает: клик по чужому окну или переключение приложения.
    private func startFollowingActiveScreen() {
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            self?.followActiveScreenIfNeeded()
        }

        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(appActivated),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )
    }

    @objc private func appActivated(_ note: Notification) {
        followActiveScreenIfNeeded()
    }

    private func followActiveScreenIfNeeded() {
        guard panel.isVisible, let mouseScreen = screenUnderMouse() else { return }
        let panelScreen = NSScreen.screens.first { $0.frame.intersects(panel.frame) }
        guard mouseScreen !== panelScreen else { return }

        // Небольшая задержка: даём строке меню переехать на активный дисплей,
        // чтобы иконка трея уже была на целевом экране.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            self?.positionPanel(preferredScreen: mouseScreen)
        }
    }

    // MARK: - Позиционирование

    /// Привязываем окно к иконке трея, либо (если задан) к указанному экрану.
    /// Если иконка на целевом экране — крепим прямо под неё; если нет
    /// (общий меню-бар на двух мониторах) — к верхнему правому углу экрана.
    private func positionPanel(preferredScreen: NSScreen? = nil) {
        guard let button = statusItem.button, let buttonWindow = button.window else { return }
        let buttonRect = button.convert(button.bounds, to: nil)
        let iconRect = buttonWindow.convertToScreen(buttonRect)
        let iconScreen = NSScreen.screens.first {
            $0.frame.contains(NSPoint(x: iconRect.midX, y: iconRect.midY))
        }

        let target = preferredScreen
            ?? iconScreen
            ?? buttonWindow.screen
            ?? NSScreen.main
            ?? NSScreen.screens.first!
        let visible = target.visibleFrame

        var origin: NSPoint
        if iconScreen === target {
            origin = NSPoint(
                x: iconRect.midX - panel.frame.width / 2,
                y: iconRect.minY - panel.frame.height - 6
            )
        } else {
            origin = NSPoint(
                x: visible.maxX - panel.frame.width - 8,
                y: visible.maxY - panel.frame.height - 6
            )
        }

        origin.x = min(max(origin.x, visible.minX + 8), visible.maxX - panel.frame.width - 8)
        origin.y = min(max(origin.y, visible.minY + 8), visible.maxY - panel.frame.height - 6)

        panel.setFrameOrigin(origin)
    }

    private func screenUnderMouse() -> NSScreen? {
        let p = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(p, $0.frame, false) }
    }
}
