import Foundation

public protocol PinnedPersistence {
    func load() -> [ClipItem]
    func save(_ items: [ClipItem])
}

public final class DiskPinnedPersistence: PinnedPersistence {
    private struct StoredRecord: Codable {
        enum Kind: String, Codable {
            case text
            case image
        }

        let id: UUID
        let kind: Kind
        let createdAt: Date
        let text: String?
        let imageFilename: String?
        let imageWidth: Int?
        let imageHeight: Int?
        let contentHash: String?
    }

    private let baseDirectory: URL
    private let imagesDirectory: URL
    private let indexURL: URL
    private let fileManager: FileManager

    public init(baseDirectory: URL? = nil, fileManager: FileManager = .default) {
        self.fileManager = fileManager
        if let baseDirectory {
            self.baseDirectory = baseDirectory
        } else {
            let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
            self.baseDirectory = appSupport.appendingPathComponent("ClipMac", isDirectory: true)
        }
        self.imagesDirectory = self.baseDirectory.appendingPathComponent("pinned-images", isDirectory: true)
        self.indexURL = self.baseDirectory.appendingPathComponent("pinned.json")
    }

    public func load() -> [ClipItem] {
        guard let data = try? Data(contentsOf: indexURL) else {
            return []
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let records = try? decoder.decode([StoredRecord].self, from: data) else {
            return []
        }

        return records.compactMap { record in
            switch record.kind {
            case .text:
                guard let text = record.text else { return nil }
                return ClipItem(
                    id: record.id,
                    content: .text(text),
                    createdAt: record.createdAt,
                    isPinned: true
                )
            case .image:
                guard let filename = record.imageFilename,
                      let width = record.imageWidth,
                      let height = record.imageHeight else { return nil }
                let fileURL = imagesDirectory.appendingPathComponent(filename)
                guard let imageData = try? Data(contentsOf: fileURL) else { return nil }
                let hash = record.contentHash ?? ClipContent.hash(for: imageData)
                return ClipItem(
                    id: record.id,
                    content: .image(data: imageData, width: width, height: height, contentHash: hash),
                    createdAt: record.createdAt,
                    isPinned: true
                )
            }
        }
    }

    public func save(_ items: [ClipItem]) {
        do {
            try fileManager.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
            let pinnedOnly = items.filter(\.isPinned)
            var activeImageFiles = Set<String>()
            var records: [StoredRecord] = []

            for item in pinnedOnly {
                switch item.content {
                case .text(let text):
                    records.append(
                        StoredRecord(
                            id: item.id,
                            kind: .text,
                            createdAt: item.createdAt,
                            text: text,
                            imageFilename: nil,
                            imageWidth: nil,
                            imageHeight: nil,
                            contentHash: nil
                        )
                    )
                case .image(let data, let width, let height, let contentHash):
                    try fileManager.createDirectory(at: imagesDirectory, withIntermediateDirectories: true)
                    let filename = "\(item.id.uuidString).png"
                    let fileURL = imagesDirectory.appendingPathComponent(filename)
                    if !fileManager.fileExists(atPath: fileURL.path) {
                        try data.write(to: fileURL, options: [.atomic])
                    }
                    activeImageFiles.insert(filename)
                    records.append(
                        StoredRecord(
                            id: item.id,
                            kind: .image,
                            createdAt: item.createdAt,
                            text: nil,
                            imageFilename: filename,
                            imageWidth: width,
                            imageHeight: height,
                            contentHash: contentHash
                        )
                    )
                }
            }

            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let encoded = try encoder.encode(records)
            try encoded.write(to: indexURL, options: [.atomic])

            cleanupOrphanedImages(keeping: activeImageFiles)
        } catch {
            // Silently ignore disk write errors in non-fatal persistence helper
            NSLog("ClipMac: Failed to persist pinned items: \(error.localizedDescription)")
        }
    }

    private func cleanupOrphanedImages(keeping activeFiles: Set<String>) {
        guard let existing = try? fileManager.contentsOfDirectory(atPath: imagesDirectory.path) else {
            return
        }
        for filename in existing where !activeFiles.contains(filename) {
            let fileURL = imagesDirectory.appendingPathComponent(filename)
            try? fileManager.removeItem(at: fileURL)
        }
    }
}
