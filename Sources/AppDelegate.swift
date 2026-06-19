import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItemController: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Нет иконки в Dock — приложение живёт только в строке меню.
        NSApp.setActivationPolicy(.accessory)
        statusItemController = StatusItemController()
    }
}
