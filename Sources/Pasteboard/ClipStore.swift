import AppKit
import CryptoKit

enum ClipKind: String, Codable { case text, image }

struct ClipItem: Codable, Identifiable, Equatable {
    var id = UUID()
    var kind: ClipKind
    var text: String?
    var imageFile: String?
    var hash: String
    var date: Date
    var pinned = false
    var sourceApp: String?
}

/// History storage, persistence and cleanup rules.
final class ClipStore: ObservableObject {
    @Published private(set) var items: [ClipItem] = []

    private let dir: URL
    private let imagesDir: URL
    private let file: URL
    private let thumbs = NSCache<NSString, NSImage>()

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Pasteboard", isDirectory: true)
        dir = base
        imagesDir = base.appendingPathComponent("images", isDirectory: true)
        file = base.appendingPathComponent("history.json")
        try? FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true,
                                                 attributes: [.posixPermissions: 0o700])
        wipeFiles()   // history only lives while the app runs
    }

    // MARK: Adding

    func addText(_ text: String, app: String?) {
        insert(ClipItem(kind: .text, text: text, imageFile: nil, hash: Self.hash(Data(text.utf8)),
                        date: Date(), sourceApp: app), imageData: nil)
    }

    func addImage(_ png: Data, app: String?) {
        insert(ClipItem(kind: .image, text: nil, imageFile: nil, hash: Self.hash(png),
                        date: Date(), sourceApp: app), imageData: png)
    }

    private func insert(_ new: ClipItem, imageData: Data?) {
        if let i = items.firstIndex(where: { $0.hash == new.hash }) {
            var existing = items.remove(at: i)
            existing.date = Date()
            items.insert(existing, at: 0)
        } else {
            var item = new
            if let imageData {
                let name = "\(item.id.uuidString).png"
                let url = imagesDir.appendingPathComponent(name)
                guard (try? imageData.write(to: url, options: .atomic)) != nil else { return }
                try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
                item.imageFile = name
            }
            items.insert(item, at: 0)
        }
    }

    /// Moves an item to the top (after it's used).
    func markUsed(_ id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        var it = items.remove(at: i)
        it.date = Date()
        items.insert(it, at: 0)
    }

    // MARK: Editing

    func togglePin(_ id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        items[i].pinned.toggle()
    }

    // MARK: Cleanup

    func remove(_ id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        deleteImage(items.remove(at: i))
    }

    /// Deletes the whole history, pinned items included.
    func clearAll() {
        items.removeAll()
        wipeFiles()
        thumbs.removeAllObjects()
    }

    // MARK: Images

    func imageURL(_ item: ClipItem) -> URL? {
        item.imageFile.map { imagesDir.appendingPathComponent($0) }
    }

    func image(for item: ClipItem) -> NSImage? {
        guard let name = item.imageFile else { return nil }
        if let c = thumbs.object(forKey: name as NSString) { return c }
        guard let url = imageURL(item), let img = NSImage(contentsOf: url) else { return nil }
        thumbs.setObject(img, forKey: name as NSString)
        return img
    }

    private func deleteImage(_ item: ClipItem) {
        guard let url = imageURL(item) else { return }
        thumbs.removeObject(forKey: item.imageFile! as NSString)
        try? FileManager.default.removeItem(at: url)
    }

    /// Removes anything on disk (images, and history left over from older versions).
    func wipeFiles() {
        let fm = FileManager.default
        try? fm.removeItem(at: file)
        try? fm.removeItem(at: imagesDir)
        try? fm.createDirectory(at: imagesDir, withIntermediateDirectories: true,
                                attributes: [.posixPermissions: 0o700])
    }

    private static func hash(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
