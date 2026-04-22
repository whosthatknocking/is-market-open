# is-market-open — macOS Menu Bar App

## Overview
A lightweight native Swift/SwiftUI macOS menu bar app that displays U.S. stock market
status at a glance, with a detailed breakdown popover when clicked.

## Tech Stack
- Language: Swift 5.9+
- UI: SwiftUI (`MenuBarExtra` + `.window` style)
- Build: Swift Package Manager + Makefile for `.app` bundle assembly
- Minimum macOS: 13.0 (Ventura)

## Status Bar Indicator
- A small colored circle + short text label, e.g. `● OPEN`, `● PRE`, `● AH`, `● CLOSED`
- Color mapping:
  - Green  → Regular trading is active
  - Yellow → Pre-market or after-hours active
  - Red    → Market closed entirely
- Updates every 60 seconds via a background timer; also refreshes on popover open

## Sessions (all times in U.S. Eastern)
| Session       | ET Start | ET End  |
|---------------|----------|---------|
| Pre-Market    | 4:00 AM  | 9:30 AM |
| Regular       | 9:30 AM  | 4:00 PM |
| After-Hours   | 4:00 PM  | 8:00 PM |

Weekends → all sessions closed (no special indicator).
Holidays → out of scope for v1.

## Popover (click behavior)
- Natural-language headline, e.g. _"NYSE & Nasdaq are closed."_
- Current date/time in the user's local timezone
- Session table with columns:
  - Session name + colored status dot
  - Eastern time range
  - Pacific time range
  - User's local timezone (shown only if local ≠ ET and local ≠ PT, with correct abbreviation)
- Quit button

## File Layout
```
is-market-open/
├── Package.swift
├── Makefile
├── PROJECT_SPEC.md
├── Resources/
│   └── Info.plist
└── Sources/
    └── IsMarketOpen/
        ├── IsMarketOpenApp.swift
        ├── MarketStatusModel.swift
        └── PopoverView.swift
```

## Build & Run
```
make run        # build release binary, assemble .app bundle, launch
make bundle     # build + assemble only
make clean      # remove build artifacts and .app
```
