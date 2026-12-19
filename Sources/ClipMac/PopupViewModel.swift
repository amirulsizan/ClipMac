import AppKit
import ClipMacCore
import Foundation

@MainActor
final class PopupViewModel: ObservableObject {
    @Published var selectedID: UUID?
    @Published var hoveredID: UUID?
    @Published var isAccessibilityTrusted: Bool = ClipboardMonitor.isAccessibilityTrusted
    @Published var statusBanner: String?

    func refreshAccessibility() {
        isAccessibilityTrusted = ClipboardMonitor.isAccessibilityTrusted
    }

    func syncSelection(with items: [ClipItem]) {
        if let selectedID, items.contains(where: { $0.id == selectedID }) {
            return
        }
        selectedID = items.first?.id
    }

    func moveSelection(delta: Int, in items: [ClipItem]) {
        guard !items.isEmpty else {
            selectedID = nil
            return
        }
        guard let selectedID,
              let index = items.firstIndex(where: { $0.id == selectedID }) else {
            self.selectedID = items.first?.id
            return
        }
        let nextIndex = (index + delta + items.count) % items.count
        self.selectedID = items[nextIndex].id
    }
}
