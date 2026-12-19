# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Open-source repository setup: `.gitignore`, `.editorconfig`, `LICENSE` (MIT), `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SECURITY.md`, `CHANGELOG.md`, GitHub issue/PR templates, Dependabot config, and macOS CI workflow.

### Removed
- Stopped tracking generated build artifacts (`.build/`, `build/`, `.DS_Store`) in git.

## [1.0.0] - 2026-12-19

### Added
- Global hotkey (`Cmd + Shift + V`) to open a floating clipboard popup near the cursor.
- In-memory recent clipboard history capped at the last 5 items (duplicates move to the top).
- Pinned items persisted locally in `~/Library/Application Support/ClipMac/`.
- Support for text and image clips with thumbnails, character counts, and relative timestamps.
- Keyboard controls for navigation, quick-pasting (`1`–`5`), pinning (`P`), deleting, and closing (`Esc`).
- Optional instant auto-paste via macOS Accessibility permissions.
- Menu bar app with a `Launch at Login` toggle.
- Filtering for concealed, transient, and auto-generated pasteboard items.
