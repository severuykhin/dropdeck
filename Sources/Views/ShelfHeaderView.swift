import SwiftUI

struct ShelfHeaderView: View {
    let count: Int
    let isLoginEnabled: Bool
    let onClearAll: () -> Void
    let onToggleLogin: () -> Void
    let onQuit: () -> Void
    let onClose: () -> Void

    @State private var gearHover = false

    var body: some View {
        HStack(spacing: 8) {
            Text("Dropdeck").font(.headline)

            if count > 0 {
                Text("\(count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(Capsule().fill(Color.primary.opacity(0.1)))
            }

            Spacer()

            if count > 0 {
                Button(action: onClearAll) {
                    Image(systemName: "trash")
                }
                .buttonStyle(HoverIconButtonStyle())
                .help("Очистить всё")
            }

            Menu {
                Toggle("Запускать при входе", isOn: Binding(
                    get: { isLoginEnabled },
                    set: { _ in onToggleLogin() }
                ))
                Divider()
                Button("Выйти из Dropdeck", action: onQuit)
            } label: {
                Image(systemName: "gearshape")
                    .padding(4)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.primary.opacity(gearHover ? 0.12 : 0))
                    )
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .onHover { gearHover = $0 }
            .animation(.easeOut(duration: 0.09), value: gearHover)
            .help("Настройки")

            Button(action: onClose) {
                Image(systemName: "xmark")
            }
            .buttonStyle(HoverIconButtonStyle())
            .help("Закрыть")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}
