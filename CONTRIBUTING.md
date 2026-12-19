# Contributing to ClipMac

Thank you for your interest in contributing to ClipMac! Every bug report,
feature suggestion, documentation improvement, and pull request helps make the
project better.

## Code of Conduct

By participating in this project, you agree to abide by the
[Code of Conduct](CODE_OF_CONDUCT.md).

## Prerequisites

- macOS 13 (Ventura) or later
- Swift 5.9+ (included with Xcode 15+ or Command Line Tools)

## Getting Started

1. Fork the repository on GitHub and clone your fork:

   ```bash
   git clone https://github.com/<your-username>/ClipMac.git
   cd ClipMac
   ```

2. Create a feature or fix branch from `main`:

   ```bash
   git checkout -b feat/your-feature-name
   ```

3. Run the unit tests:

   ```bash
   swift test
   ```

4. Build the macOS app bundle:

   ```bash
   ./build.sh
   open build/ClipMac.app
   ```

## Project Architecture

- `Sources/ClipMacCore/` — Platform-agnostic clipboard store, item models, and pinned-item disk persistence (covered by unit tests).
- `Sources/ClipMac/` — macOS app layer (menu bar item, global hotkey via Carbon, floating panel, SwiftUI popup view, pasteboard monitor).
- `Tests/ClipMacTests/` — Unit tests for `ClipMacCore`.
- `scripts/make_icon.swift` — Generates `AppIcon.icns` during `./build.sh`.

Keep core logic in `ClipMacCore` whenever possible so it stays easy to test
without launching AppKit.

## Guidelines

- **Keep it lightweight and focused.** ClipMac intentionally stays small, fast, and dependency-free.
- **Respect privacy.** Do not introduce network calls, telemetry, or disk persistence for unpinned items.
- **Follow existing style.** Match the repository's `.editorconfig` settings and Swift conventions (4-space indentation, clear naming, `@MainActor` isolation where appropriate).
- **Write tests.** Add or update tests in `Tests/ClipMacTests/` for changes to `ClipMacCore`.
- **Keep commits clean.** Never commit `.build/`, `build/`, `.DS_Store`, or other build artifacts.

## Submitting a Pull Request

1. Ensure `swift test` passes and `./build.sh` completes without errors.
2. Open a pull request against `main` using the PR template.
3. Describe what changed, why, and how you tested it. Include screenshots or a short recording for UI changes.
4. Respond to review feedback as needed.

## Reporting Issues

Before opening an issue, please search existing issues to avoid duplicates. Use
the bug report or feature request templates when filing a new issue. For
security issues, please see [SECURITY.md](SECURITY.md) instead of opening a
public issue.
