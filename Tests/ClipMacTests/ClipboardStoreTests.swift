import Foundation
import XCTest
@testable import ClipMacCore

@MainActor
final class ClipboardStoreTests: XCTestCase {
    private var tempDir: URL!

    override func setUpWithError() throws {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClipMacTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let tempDir {
            try? FileManager.default.removeItem(at: tempDir)
        }
    }

    private func makeStore() -> ClipboardStore {
        let persistence = DiskPinnedPersistence(baseDirectory: tempDir)
        return ClipboardStore(persistence: persistence)
    }

    func testRecentHistoryStoresOnlyLastFiveCopies() {
        let store = makeStore()

        for i in 1...7 {
            store.addText("Item \(i)")
        }

        XCTAssertEqual(store.recentItems.count, 5)
        XCTAssertEqual(
            store.recentItems.map(\.previewText),
            ["Item 7", "Item 6", "Item 5", "Item 4", "Item 3"]
        )
    }

    func testUnpinnedItemsAreClearedAcrossRestart() {
        let store1 = makeStore()
        store1.addText("Temporary 1")
        store1.addText("Temporary 2")
        XCTAssertEqual(store1.recentItems.count, 2)

        // Simulate app quit / Mac restart by creating a new store backed by the same disk directory.
        let store2 = makeStore()
        XCTAssertTrue(store2.recentItems.isEmpty)
        XCTAssertTrue(store2.pinnedItems.isEmpty)
    }

    func testPinnedItemsPersistUntilDeleted() {
        let store1 = makeStore()
        store1.addText("Keep me")
        store1.addText("Throw me away")

        let keepItem = store1.recentItems.first { $0.previewText == "Keep me" }!
        store1.togglePin(id: keepItem.id)

        // Copy 6 more items to ensure pinned item is never evicted.
        for i in 1...6 {
            store1.addText("New \(i)")
        }
        XCTAssertEqual(store1.recentItems.count, 5)
        XCTAssertEqual(store1.pinnedItems.map(\.previewText), ["Keep me"])

        // Simulate restart.
        let store2 = makeStore()
        XCTAssertTrue(store2.recentItems.isEmpty)
        XCTAssertEqual(store2.pinnedItems.map(\.previewText), ["Keep me"])

        // Delete pinned item and verify it stays gone across restart.
        store2.delete(id: store2.pinnedItems[0].id)
        let store3 = makeStore()
        XCTAssertTrue(store3.pinnedItems.isEmpty)
    }

    func testPinnedImagePersistsAndCleansUpFileOnDelete() {
        let fakePNG = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3, 4])
        let store1 = makeStore()
        XCTAssertTrue(store1.addImage(data: fakePNG, width: 100, height: 80))

        let imageItem = store1.recentItems[0]
        store1.togglePin(id: imageItem.id)

        let imagesDir = tempDir.appendingPathComponent("pinned-images", isDirectory: true)
        let savedFiles = (try? FileManager.default.contentsOfDirectory(atPath: imagesDir.path)) ?? []
        XCTAssertEqual(savedFiles.count, 1)

        // Reload from disk.
        let store2 = makeStore()
        XCTAssertEqual(store2.pinnedItems.count, 1)
        if case .image(let data, let width, let height, _) = store2.pinnedItems[0].content {
            XCTAssertEqual(data, fakePNG)
            XCTAssertEqual(width, 100)
            XCTAssertEqual(height, 80)
        } else {
            XCTFail("Expected image content")
        }

        // Deleting pinned item should remove its persisted PNG file.
        store2.delete(id: store2.pinnedItems[0].id)
        let remainingFiles = (try? FileManager.default.contentsOfDirectory(atPath: imagesDir.path)) ?? []
        XCTAssertTrue(remainingFiles.isEmpty)
    }

    func testUnpinMovesItemBackToRecentAndRemovesFromDisk() {
        let store1 = makeStore()
        store1.addText("Pinned then unpinned")
        let id = store1.recentItems[0].id

        store1.togglePin(id: id)
        XCTAssertEqual(store1.pinnedItems.count, 1)
        XCTAssertTrue(store1.recentItems.isEmpty)

        store1.togglePin(id: id)
        XCTAssertTrue(store1.pinnedItems.isEmpty)
        XCTAssertEqual(store1.recentItems.count, 1)

        let store2 = makeStore()
        XCTAssertTrue(store2.pinnedItems.isEmpty)
    }

    func testDuplicateTextMovesToTopAndSkipsIfPinned() {
        let store = makeStore()
        store.addText("First")
        store.addText("Second")
        store.addText("First")
        XCTAssertEqual(store.recentItems.map(\.previewText), ["First", "Second"])

        store.togglePin(id: store.recentItems[0].id)
        XCTAssertEqual(store.pinnedItems.map(\.previewText), ["First"])
        XCTAssertEqual(store.recentItems.map(\.previewText), ["Second"])

        // Copying an already pinned item should not duplicate it into recent.
        XCTAssertFalse(store.addText("First"))
        XCTAssertEqual(store.recentItems.map(\.previewText), ["Second"])
    }

    func testClearRecentKeepsPinnedItems() {
        let store = makeStore()
        store.addText("Pinned")
        store.togglePin(id: store.recentItems[0].id)
        store.addText("Recent A")
        store.addText("Recent B")

        store.clearRecent()
        XCTAssertTrue(store.recentItems.isEmpty)
        XCTAssertEqual(store.pinnedItems.map(\.previewText), ["Pinned"])
    }

    func testWhitespaceOnlyCopiesAreIgnored() {
        let store = makeStore()
        XCTAssertFalse(store.addText(""))
        XCTAssertFalse(store.addText("   \n\t  "))
        XCTAssertTrue(store.recentItems.isEmpty)
    }
}
