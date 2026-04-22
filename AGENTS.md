# AGENTS.md

This file gives project-specific guidance to AI agents working in this repository.

## Project Context

- Project: `is-market-open`
- Purpose: lightweight macOS menu bar app that shows U.S. stock market status and a countdown to the next session open or close
- Language: Swift 5.9+, SwiftUI
- Minimum macOS: 13.0 (Ventura)
- Build: Swift Package Manager + `Makefile` for `.app` bundle assembly

## Source of Truth

When behavior or scope is unclear, use these files in this order:

1. `PROJECT_SPEC.md`
2. `README.md`

Keep those files aligned with the implementation.

## Architecture Map

- `Sources/IsMarketOpen/IsMarketOpenApp.swift` — `@main` entry point, `MenuBarExtra` scene, status bar label
- `Sources/IsMarketOpen/MarketStatusModel.swift` — session definitions, status computation, countdown formatting, next-session logic
- `Sources/IsMarketOpen/PopoverView.swift` — click popover: header, session table, quit button
- `Resources/Info.plist` — app bundle metadata; `LSUIElement` suppresses the Dock icon
- `Makefile` — `build`, `bundle`, `run`, `clean` targets
- `Package.swift` — SPM manifest

## Non-Negotiable Design Rules

- All session times are defined and computed in U.S. Eastern time (`America/New_York`).
- Always use `Locale(identifier: "en_US_POSIX")` on `DateFormatter` instances to prevent the system locale from overriding 12-hour format.
- Do not add secrets, local paths, or machine-specific identifiers to any tracked file.
- Keep the app a pure time-math tool. Do not add network calls, live quotes, or external API dependencies without explicit discussion.

## Commit Conventions

- Do not add `Co-Authored-By` trailers to commit messages.
- Do not include assistant or tool attribution in commit messages or PR bodies.
- Commit subject line: ≤72 characters, imperative mood.
- Commit body: explain what changed and the motivation. Do not describe the task or reference issue numbers.
- Keep commits small and single-purpose.

## No Personal Information in Tracked Files

Never write local machine paths, usernames, or host identifiers into any tracked file.

- Markdown links must use repo-relative paths, never absolute filesystem paths.
- Do not embed hostnames, local usernames, or machine-specific paths in docs, scripts, or config files.

Before committing any `.md` or `.swift` file that contains a path or link, verify it does not start with `/Users/`, `/home/`, or any other absolute filesystem prefix.

## Practical Workflow

1. Read the affected code first.
2. Make the smallest coherent change that keeps the app behavior and docs aligned.
3. Verify the app builds and runs with `make run` before committing.
4. If user-facing behavior changed, update `README.md` and `PROJECT_SPEC.md` in the same commit.

## Good Changes

- Correcting session time math or timezone handling
- Improving countdown formatting or status label clarity
- Fixing layout or visual consistency in the popover
- Keeping docs aligned with actual behavior

## Bad Changes

- Adding network calls or live data sources without discussion
- Hardcoding locale-sensitive date formats without `en_US_POSIX`
- Changing the session table schema without updating `PROJECT_SPEC.md`
- Adding personal paths or machine identifiers to tracked files
