import Combine

/// Состояние показа панели — драйвит анимацию открытия в ShelfView.
@MainActor
final class PanelState: ObservableObject {
    @Published var isOpen = false
}
