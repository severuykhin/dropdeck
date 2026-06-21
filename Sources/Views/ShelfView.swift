import SwiftUI
import UniformTypeIdentifiers

/// Содержимое панели: шапка + список файлов (или пустое состояние).
/// Принимает drag IN файлов (.fileURL).
struct ShelfView: View {
    @ObservedObject var store: ShelfStore
    @ObservedObject var loginItem: LoginItemService
    @ObservedObject var panelState: PanelState
    let onClose: () -> Void

    @State private var isTargeted = false

    var body: some View {
        VStack(spacing: 0) {
            ShelfHeaderView(
                count: store.items.count,
                isLoginEnabled: loginItem.isEnabled,
                onClearAll: { store.clearAll() },
                onToggleLogin: { loginItem.toggle() },
                onQuit: { NSApp.terminate(nil) },
                onClose: onClose
            )
            Divider()
            content
        }
        .frame(width: 224, height: 294)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isTargeted ? Color.accentColor : Color.primary.opacity(0.08),
                              lineWidth: isTargeted ? 2 : 1)
        )
        .scaleEffect(panelState.isOpen ? 1 : 0.96, anchor: .top)
        .animation(.easeOut(duration: 0.15), value: panelState.isOpen)
        .onDrop(of: [.fileURL], isTargeted: $isTargeted) { providers in
            handleDrop(providers)
        }
    }

    @ViewBuilder
    private var content: some View {
        if store.items.isEmpty {
            EmptyShelfView()
        } else {
            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(store.items) { item in
                        FileRowView(
                            item: item,
                            onRemove: { store.remove(item) },
                            onDragSucceeded: { store.remove(item) }
                        )
                    }
                }
                .padding(8)
            }
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        var handled = false
        let fileURLType = UTType.fileURL.identifier
        for provider in providers where provider.hasItemConformingToTypeIdentifier(fileURLType) {
            handled = true
            provider.loadItem(forTypeIdentifier: fileURLType, options: nil) { item, _ in
                let url: URL?
                switch item {
                case let data as Data:
                    url = URL(dataRepresentation: data, relativeTo: nil)
                case let u as URL:
                    url = u
                default:
                    url = nil
                }
                guard let url, url.isFileURL else { return }
                Task { @MainActor in
                    store.add(urls: [url])
                }
            }
        }
        return handled
    }
}
