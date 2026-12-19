import CryptoKit
import Foundation

public enum ClipContent: Equatable {
    case text(String)
    case image(data: Data, width: Int, height: Int, contentHash: String)

    public var contentKey: String {
        switch self {
        case .text(let string):
            return "text:\(string)"
        case .image(_, _, _, let hash):
            return "image:\(hash)"
        }
    }

    public static func hash(for data: Data) -> String {
        let digest = SHA256.hash(data: data)
        return digest.compactMap { String(format: "%02x", $0) }.joined()
    }
}

public struct ClipItem: Identifiable, Equatable {
    public let id: UUID
    public let content: ClipContent
    public var createdAt: Date
    public var isPinned: Bool

    public init(
        id: UUID = UUID(),
        content: ClipContent,
        createdAt: Date = Date(),
        isPinned: Bool = false
    ) {
        self.id = id
        self.content = content
        self.createdAt = createdAt
        self.isPinned = isPinned
    }

    public var isText: Bool {
        if case .text = content { return true }
        return false
    }

    public var previewText: String {
        switch content {
        case .text(let string):
            let collapsed = string
                .replacingOccurrences(of: "\r\n", with: "\n")
                .replacingOccurrences(of: "\r", with: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if collapsed.isEmpty {
                return string
            }
            return collapsed
        case .image(_, let width, let height, _):
            return "Image (\(width) × \(height))"
        }
    }

    public var metadataText: String {
        switch content {
        case .text(let string):
            let count = string.count
            return count == 1 ? "1 char" : "\(count) chars"
        case .image(let data, let width, let height, _):
            let kb = max(1, data.count / 1024)
            let sizeStr = kb >= 1024
                ? String(format: "%.1f MB", Double(kb) / 1024.0)
                : "\(kb) KB"
            return "\(width)×\(height) · \(sizeStr)"
        }
    }

    public var contentKey: String {
        content.contentKey
    }
}
