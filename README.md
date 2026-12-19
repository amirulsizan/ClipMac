# ClipMac

A simple, lightweight native macOS clipboard manager inspired by Windows `Win + V`.

## Features

- **`Cmd + Shift + V`** opens a floating clipboard popup near your cursor from any app.
- **Last 5 copies only** — recent history is strictly capped at 5 items (duplicates move to the top).
- **Clears when your Mac turns off** — unpinned items stay in RAM only and are never written to disk.
- **Pin items to keep them** — pinned items are saved to disk (`~/Library/Application Support/ClipMac/`) and remain until you delete or unpin them.
- **Supports text and images** — thumbnails for copied images, character counts and relative timestamps for text.
- **Fast keyboard controls**:
  - `↑` / `↓` — Move selection
  - `Return` — Paste selected item
  - `1`–`5` — Quick-paste recent items
  - `P` — Pin / unpin selected item
  - `Delete` / `Backspace` — Delete selected item
  - `Esc` — Close popup
- **Menu bar app** — stays quietly in your menu bar with a `Launch at Login` option.
- **Skips concealed/password copies** — ignores items marked concealed/transient by password managers.

## Running ClipMac

Open the built app bundle:

```bash
open build/ClipMac.app
```

To keep it permanently, drag `build/ClipMac.app` into `/Applications` and enable **Launch at Login** from the menu bar icon.

### Instant Auto-Paste (Optional)

By default, clicking an item copies it to your clipboard immediately. To let ClipMac also press `Cmd + V` into your previous app automatically:

1. Open the ClipMac popup or menu bar icon.
2. Click **Enable** / **Enable Auto-Paste…**.
3. Turn on **ClipMac** in **System Settings → Privacy & Security → Accessibility**.

## Rebuilding & Testing

```bash
./build.sh
swift test
```
