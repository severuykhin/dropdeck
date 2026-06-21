import Foundation

/// То, что реально сохраняется на диск: ссылка (bookmark) + когда добавлено.
struct ShelfItemRecord: Codable {
    let id: UUID
    let bookmarkData: Data
    let addedAt: Date
}

/// Хранит полку в JSON: ~/Library/Application Support/Dropdeck/shelf.json
final class PersistenceService {
    private let fileURL: URL

    init() {
        let base = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("Dropdeck", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("shelf.json")
    }

    func load() -> [ShelfItemRecord] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        return (try? JSONDecoder().decode([ShelfItemRecord].self, from: data)) ?? []
    }

    func save(_ records: [ShelfItemRecord]) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        guard let data = try? encoder.encode(records) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }
}
