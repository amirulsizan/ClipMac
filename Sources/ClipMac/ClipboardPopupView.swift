import AppKit
import ClipMacCore
import Combine
import SwiftUI

struct ClipboardPopupView: View {
    @ObservedObject var store: ClipboardStore
    @ObservedObject var viewModel: PopupViewModel

    let onSelect: (ClipItem) -> Void
    let onTogglePin: (ClipItem) -> Void
    let onDelete: (ClipItem) -> Void
    let onClearRecent: () -> Void
    let onEnableAccessibility: () -> Void

    private var allItems: [ClipItem] {
        store.allItems
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            Divider()
                .opacity(0.45)

            if store.isEmpty {
                emptyState
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 10) {
                            if !store.pinnedItems.isEmpty {
                                sectionView(
                                    title: "Pinned",
                                    subtitle: "Kept until deleted",
                                    systemImage: "pin.fill",
                                    items: store.pinnedItems,
                                    isPinnedSection: true
                                )
                            }

                            if !store.recentItems.isEmpty {
                                sectionView(
                                    title: "Recent",
                                    subtitle: "\(store.recentItems.count)/\(ClipboardStore.maxRecentItems) · Clears on restart",
                                    systemImage: "clock",
                                    items: store.recentItems,
                                    isPinnedSection: false
                                )
                            }
                        }
                        .padding(12)
                    }
                    .onReceive(viewModel.$selectedID) { newID in
                        if let newID {
                            withAnimation(.easeOut(duration: 0.12)) {
                                proxy.scrollTo(newID)
                            }
                        }
                    }
                }
            }

            Divider()
                .opacity(0.45)

            footer
        }
        .frame(width: 360)
        .frame(minHeight: 160, maxHeight: 540)
        .background(VisualEffectBackground(material: .popover, blendingMode: .behindWindow))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.primary.opacity(0.14), lineWidth: 1)
        )
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.accentColor)

            Text("ClipMac")
                .font(.system(size: 13, weight: .semibold))

            Text("⌘⇧V")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                )

            Spacer()

            if !store.recentItems.isEmpty {
                Button(action: onClearRecent) {
                    Text("Clear")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.primary.opacity(0.06))
                        )
                }
                .buttonStyle(.plain)
                .help("Clear recent items (pinned items are kept)")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "clipboard")
                .font(.system(size: 26, weight: .light))
                .foregroundColor(.secondary.opacity(0.75))

            Text("Nothing copied yet")
                .font(.system(size: 13, weight: .medium))

            Text("Your last \(ClipboardStore.maxRecentItems) copies appear here and clear when your Mac turns off. Pin items to keep them.")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 260)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .padding(.horizontal, 20)
    }

    private func sectionView(
        title: String,
        subtitle: String,
        systemImage: String,
        items: [ClipItem],
        isPinnedSection: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundColor(isPinnedSection ? .orange : .secondary)

                Text(title.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.secondary)

                Spacer()

                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary.opacity(0.8))
            }
            .padding(.horizontal, 4)

            VStack(spacing: 5) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    ClipItemRow(
                        item: item,
                        shortcutDigit: isPinnedSection ? nil : (index < 5 ? index + 1 : nil),
                        isSelected: viewModel.selectedID == item.id,
                        isHovered: viewModel.hoveredID == item.id,
                        onHover: { hovering in
                            if hovering {
                                viewModel.hoveredID = item.id
                                viewModel.selectedID = item.id
                            } else if viewModel.hoveredID == item.id {
                                viewModel.hoveredID = nil
                            }
                        },
                        onSelect: { onSelect(item) },
                        onTogglePin: { onTogglePin(item) },
                        onDelete: { onDelete(item) }
                    )
                    .id(item.id)
                }
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 6) {
            if !viewModel.isAccessibilityTrusted {
                HStack(spacing: 6) {
                    Image(systemName: "hand.tap")
                        .font(.system(size: 10))
                        .foregroundColor(.orange)

                    Text("Click copies item. Allow Accessibility for instant paste.")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .lineLimit(1)

                    Spacer()

                    Button("Enable", action: onEnableAccessibility)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.accentColor)
                        .buttonStyle(.plain)
                }
            }

            HStack(spacing: 10) {
                hintLabel("↑↓", "Select")
                hintLabel("↵", "Paste")
                hintLabel("1-5", "Quick")
                hintLabel("P", "Pin")
                hintLabel("⌫", "Delete")
                Spacer()
                hintLabel("Esc", "Close")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    private func hintLabel(_ key: String, _ label: String) -> some View {
        HStack(spacing: 3) {
            Text(key)
                .font(.system(size: 9.5, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
            Text(label)
                .font(.system(size: 9.5))
                .foregroundColor(.secondary.opacity(0.75))
        }
    }
}

private struct ClipItemRow: View {
    let item: ClipItem
    let shortcutDigit: Int?
    let isSelected: Bool
    let isHovered: Bool
    let onHover: (Bool) -> Void
    let onSelect: () -> Void
    let onTogglePin: () -> Void
    let onDelete: () -> Void

    private var thumbnailImage: NSImage? {
        guard case .image(let data, _, _, _) = item.content else { return nil }
        return NSImage(data: data)
    }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            leadingBadge

            VStack(alignment: .leading, spacing: 3) {
                if let image = thumbnailImage {
                    HStack(spacing: 8) {
                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxWidth: 110, maxHeight: 42)
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .stroke(Color.primary.opacity(0.1), lineWidth: 0.5)
                            )

                        Text(item.previewText)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundColor(.primary)
                            .lineLimit(1)
                    }
                } else {
                    Text(item.previewText)
                        .font(.system(size: 12))
                        .foregroundColor(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(spacing: 6) {
                    Text(item.metadataText)
                    Text("·")
                    Text(Self.relativeTime(from: item.createdAt))
                }
                .font(.system(size: 10))
                .foregroundColor(.secondary.opacity(0.85))
            }

            Spacer(minLength: 4)

            HStack(spacing: 4) {
                Button(action: onTogglePin) {
                    Image(systemName: item.isPinned ? "pin.fill" : "pin")
                        .font(.system(size: 11))
                        .foregroundColor(item.isPinned ? .orange : .secondary)
                        .frame(width: 24, height: 24)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(item.isPinned ? Color.orange.opacity(0.14) : Color.primary.opacity(isHovered || isSelected ? 0.06 : 0))
                        )
                }
                .buttonStyle(.plain)
                .help(item.isPinned ? "Unpin item" : "Pin item (kept until deleted)")

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .frame(width: 24, height: 24)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.primary.opacity(isHovered || isSelected ? 0.06 : 0))
                        )
                }
                .buttonStyle(.plain)
                .help("Delete item")
            }
            .opacity(isHovered || isSelected || item.isPinned ? 1 : 0.35)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(backgroundFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(isSelected ? Color.accentColor.opacity(0.55) : Color.primary.opacity(item.isPinned ? 0.1 : 0.05), lineWidth: isSelected ? 1 : 0.5)
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
        .onHover { hovering in
            onHover(hovering)
        }
    }

    private var backgroundFill: Color {
        if isSelected {
            return Color.accentColor.opacity(0.14)
        }
        if item.isPinned {
            return Color.orange.opacity(0.06)
        }
        return Color.primary.opacity(0.035)
    }

    @ViewBuilder
    private var leadingBadge: some View {
        if let digit = shortcutDigit {
            Text("\(digit)")
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundColor(isSelected ? .accentColor : .secondary)
                .frame(width: 20, height: 20)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(isSelected ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.07))
                )
        } else {
            Image(systemName: "pin.fill")
                .font(.system(size: 9.5))
                .foregroundColor(.orange)
                .frame(width: 20, height: 20)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(Color.orange.opacity(0.14))
                )
        }
    }

    private static func relativeTime(from date: Date) -> String {
        let elapsed = max(0, Int(Date().timeIntervalSince(date)))
        if elapsed < 5 {
            return "just now"
        }
        if elapsed < 60 {
            return "\(elapsed)s ago"
        }
        let minutes = elapsed / 60
        if minutes < 60 {
            return "\(minutes)m ago"
        }
        let hours = minutes / 60
        if hours < 24 {
            return "\(hours)h ago"
        }
        let days = hours / 24
        return "\(days)d ago"
    }
}
