import AppKit

/// Элемент полки. Хранится как ссылка на файл (bookmark), оригинал не копируется.
/// `url` и производные (имя, иконка) резолвятся в рантайме и не сохраняются.
struct ShelfItem: Identifiable, Equatable {
    let id: UUID
    let url: URL
    let bookmarkData: Data
    let addedAt: Date
    /// Файл недоступен (перемещён/удалён) — bookmark протух или пути нет.
    var isStale: Bool

    var displayName: String { url.lastPathComponent }

    var icon: NSImage {
        NSWorkspace.shared.icon(forFile: url.path)
    }

    static func == (lhs: ShelfItem, rhs: ShelfItem) -> Bool {
        lhs.id == rhs.id
    }
}
