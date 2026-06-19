import SwiftUI

struct ShelfHeaderView: View {
    let count: Int
    let isLoginEnabled: Bool
    let onClearAll: () -> Void
    let onToggleLogin: () -> Void
    let onQuit: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Text("Dropoff").font(.headline)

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
                .buttonStyle(.plain)
                .help("Очистить всё")
            }

            Menu {
                Toggle("Запускать при входе", isOn: Binding(
                    get: { isLoginEnabled },
                    set: { _ in onToggleLogin() }
                ))
                Divider()
                Button("Выйти из Dropoff", action: onQuit)
            } label: {
                Image(systemName: "gearshape")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Настройки")

            Button(action: onClose) {
                Image(systemName: "xmark")
            }
            .buttonStyle(.plain)
            .help("Закрыть")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}
