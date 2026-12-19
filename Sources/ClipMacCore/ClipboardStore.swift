import Foundation

@MainActor
public final class ClipboardStore: ObservableObject {
    public static let maxRecentItems = 5
    public static let maxImageBytes = 15 * 1024 * 1024

    /// Persisted to disk until explicitly deleted or unpinned.
    @Published public private(set) var pinnedItems: [ClipItem]

    /// Strictly in-memory only. Cleared automatically when the app quits or the Mac turns off.
    @Published public private(set) var recentItems: [ClipItem] = []

    private let persistence: PinnedPersistence

    public init(persistence: PinnedPersistence = DiskPinnedPersistence()) {
        self.persistence = persistence
        self.pinnedItems = persistence.load().map { item in
            var copy = item
            copy.isPinned = true
            return copy
        }
    }

    public var allItems: [ClipItem] {
        pinnedItems + recentItems
    }

    public var isEmpty: Bool {
        pinnedItems.isEmpty && recentItems.isEmpty
    }

    @discardableResult
    public func addText(_ text: String, now: Date = Date()) -> Bool {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return false
        }
        let item = ClipItem(content: .text(text), createdAt: now, isPinned: false)
        return insertRecent(item)
    }

    @discardableResult
    public func addImage(data: Data, width: Int, height: Int, now: Date = Date()) -> Bool {
        guard !data.isEmpty, data.count <= Self.maxImageBytes, width > 0, height > 0 else {
            return false
        }
        let hash = ClipContent.hash(for: data)
        let item = ClipItem(
            content: .image(data: data, width: width, height: height, contentHash: hash),
            createdAt: now,
            isPinned: false
        )
        return insertRecent(item)
    }

    private func insertRecent(_ item: ClipItem) -> Bool {
        // Keep pinned copy intact without duplicating it in recent history.
        if pinnedItems.contains(where: { $0.contentKey == item.contentKey }) {
            return false
        }

        // Move existing duplicate recent item to the top with updated timestamp.
        if let existingIndex = recentItems.firstIndex(where: { $0.contentKey == item.contentKey }) {
            var existing = recentItems.remove(at: existingIndex)
            existing.createdAt = item.createdAt
            recentItems.insert(existing, at: 0)
            return true
        }

        recentItems.insert(item, at: 0)
        trimRecent()
        return true
    }

    public func togglePin(id: UUID) {
        if let recentIndex = recentItems.firstIndex(where: { $0.id == id }) {
            var item = recentItems.remove(at: recentIndex)
            item.isPinned = true
            pinnedItems.insert(item, at: 0)
            persistence.save(pinnedItems)
            return
        }

        if let pinnedIndex = pinnedItems.firstIndex(where: { $0.id == id }) {
            var item = pinnedItems.remove(at: pinnedIndex)
            item.isPinned = false
            persistence.save(pinnedItems)
            recentItems.insert(item, at: 0)
            trimRecent()
        }
    }

    public func delete(id: UUID) {
        if let pinnedIndex = pinnedItems.firstIndex(where: { $0.id == id }) {
            pinnedItems.remove(at: pinnedIndex)
            persistence.save(pinnedItems)
            return
        }

        if let recentIndex = recentItems.firstIndex(where: { $0.id == id }) {
            recentItems.remove(at: recentIndex)
        }
    }

    public func clearRecent() {
        recentItems.removeAll()
    }

    public func markUsed(id: UUID, now: Date = Date()) {
        if let recentIndex = recentItems.firstIndex(where: { $0.id == id }) {
            var item = recentItems.remove(at: recentIndex)
            item.createdAt = now
            recentItems.insert(item, at: 0)
        }
    }

    public func item(for id: UUID) -> ClipItem? {
        allItems.first(where: { $0.id == id })
    }

    private func trimRecent() {
        if recentItems.count > Self.maxRecentItems {
            recentItems = Array(recentItems.prefix(Self.maxRecentItems))
        }
    }
}
