import SwiftUI

@main
struct DropdeckApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // Меню-бар приложение без основного окна. Сцена нужна формально;
        // всё управление окном-полкой делает AppDelegate / StatusItemController.
        Settings {
            EmptyView()
        }
    }
}
