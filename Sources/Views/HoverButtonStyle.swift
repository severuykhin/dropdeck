import SwiftUI

/// Стиль для иконных кнопок: подсветка-«пилюля» при наведении и лёгкое
/// сжатие при нажатии.
struct HoverIconButtonStyle: ButtonStyle {
    @State private var hovering = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(4)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.primary.opacity(hovering ? 0.12 : 0))
            )
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .contentShape(Rectangle())
            .onHover { hovering = $0 }
            .animation(.easeOut(duration: 0.09), value: hovering)
            .animation(.easeOut(duration: 0.09), value: configuration.isPressed)
    }
}
