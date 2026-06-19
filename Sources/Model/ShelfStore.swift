import AppKit
import Combine

/// Источник правды для полки: список элементов + добавление/удаление/очистка.
/// Любое изменение немедленно сохраняется на диск.
@MainActor
final class ShelfStore: ObservableObject {
    @Published private(set) var items: [ShelfItem] = []

    private let persistence: PersistenceService

    init(persistence: PersistenceService = PersistenceService()) {
        self.persistence = persistence
        load()
    }

    // MARK: - Мутации

    func add(urls: [URL]) {
        var changed = false
        for url in urls where addOne(url) {
            changed = true
        }
        if changed { save() }
    }

    /// Удаление по одному (крестик у строки) и после успешного копирования наружу.
    func remove(_ item: ShelfItem) {
        items.removeAll { $0.id == item.id }
        save()
    }

    func clearAll() {
        guard !items.isEmpty else { return }
        items.removeAll()
        save()
    }

    // MARK: - Внутреннее

    @discardableResult
    private func addOne(_ url: URL) -> Bool {
        guard url.isFileURL else { return false }
        // Дедуп по пути — не добавляем один и тот же файл дважды.
        guard !items.contains(where: { $0.url == url }) else { return false }
        guard let data = try? url.bookmarkData(
            options: [],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        ) else { return false }

        let item = ShelfItem(
            id: UUID(),
            url: url,
            bookmarkData: data,
            addedAt: Date(),
            isStale: false
        )
        items.append(item)
        return true
    }

    private func load() {
        let records = persistence.load()
        items = records.compactMap { resolve($0) }
    }

    private func resolve(_ record: ShelfItemRecord) -> ShelfItem? {
        var stale = false
        guard let url = try? URL(
            resolvingBookmarkData: record.bookmarkData,
            options: [],
            relativeTo: nil,
            bookmarkDataIsStale: &stale
        ) else {
            return nil
        }
        let exists = FileManager.default.fileExists(atPath: url.path)
        return ShelfItem(
            id: record.id,
            url: url,
            bookmarkData: record.bookmarkData,
            addedAt: record.addedAt,
            isStale: stale || !exists
        )
    }

    private func save() {
        let records = items.map {
            ShelfItemRecord(id: $0.id, bookmarkData: $0.bookmarkData, addedAt: $0.addedAt)
        }
        persistence.save(records)
    }
}
