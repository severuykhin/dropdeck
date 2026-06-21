import Foundation
import ServiceManagement

/// Автозапуск при входе в систему через SMAppService (macOS 13+).
@MainActor
final class LoginItemService: ObservableObject {
    @Published private(set) var isEnabled: Bool = false

    init() {
        refresh()
    }

    func refresh() {
        isEnabled = SMAppService.mainApp.status == .enabled
    }

    func toggle() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSLog("Dropdeck: не удалось переключить автозапуск: \(error)")
        }
        refresh()
    }
}
