import SwiftUI
import ImageIO

struct Item: Codable, Identifiable {
    var id = UUID()
    var name = ""
    var location = ""
    var notes = ""
    var quantity = 1
    var photo: UUID?
    var created = Date()

    func matches(_ query: String, in folder: String) -> Bool {
        let inside = folder.isEmpty || location == folder || location.hasPrefix(folder + " / ")
        return inside && (query.isEmpty || [name, location, notes].contains {
            $0.localizedStandardContains(query)
        })
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var pathParts: [String] {
        split(separator: "/").map { String($0).trimmed }.filter { !$0.isEmpty }
    }
}

struct Library: Codable {
    var items: [Item] = []
    var lastLocation = ""
    var folders: [String] {
        var paths = Set<String>()
        for item in items {
            let parts = item.location.pathParts
            for index in parts.indices {
                paths.insert(parts[...index].joined(separator: " / "))
            }
        }
        return paths.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}

final class Inventory: ObservableObject {
    @Published private(set) var library = Library()
    @Published var error: String?
    private let root: URL
    private var file: URL { root.appendingPathComponent("inventory.json") }
    private var ready = false
    private let cache = NSCache<NSString, NSImage>()
    private var lock: FileHandle?

    init(root: URL = URL.applicationSupportDirectory.appendingPathComponent("mefings")) {
        self.root = root
        cache.countLimit = 150
        do {
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            let descriptor = open(root.appendingPathComponent("library.lock").path, O_RDWR | O_CREAT, 0o600)
            guard descriptor >= 0 else { throw CocoaError(.fileWriteNoPermission) }
            lock = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
            guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else {
                error = "This library is already open. Quit the other copy and reopen mefings."
                return
            }
            if FileManager.default.fileExists(atPath: file.path) {
                library = try JSONDecoder().decode(Library.self, from: Data(contentsOf: file))
            }
            ready = true
        } catch { self.error = "Couldn’t open your library. " + error.localizedDescription }
    }

    private func url(_ id: UUID) -> URL { root.appendingPathComponent(id.uuidString + ".jpg") }

    static func scaled(_ source: CGImageSource, size: Int) -> CGImage? {
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                       kCGImageSourceCreateThumbnailWithTransform: true,
                                       kCGImageSourceThumbnailMaxPixelSize: size]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    func image(_ id: UUID?, large: Bool = false) -> NSImage? {
        guard let id else { return nil }
        let key = "\(id)-\(large)" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        guard let source = CGImageSourceCreateWithURL(url(id) as CFURL, nil),
              let cg = Self.scaled(source, size: large ? 1600 : 400) else { return nil }
        let result = NSImage(cgImage: cg, size: .zero)
        cache.setObject(result, forKey: key)
        return result
    }

    func save(_ item: Item, jpeg: Data? = nil, deleting: Bool = false) throws {
        guard ready else { throw CocoaError(.fileWriteNoPermission) }
        var updated = library
        let old = updated.items.first { $0.id == item.id }
        updated.items.removeAll { $0.id == item.id }
        if !deleting {
            updated.items.append(item)
            updated.items.sort { $0.created > $1.created }
            updated.lastLocation = item.location
        }
        if let jpeg, let photo = item.photo {
            try jpeg.write(to: url(photo), options: [.atomic])
        }
        do {
            try JSONEncoder().encode(updated).write(to: file, options: .atomic)
        } catch {
            if jpeg != nil, let photo = item.photo { try? FileManager.default.removeItem(at: url(photo)) }
            throw error
        }
        library = updated
        if let photo = old?.photo, deleting || item.photo != photo {
            try? FileManager.default.removeItem(at: url(photo))
        }
    }
}
