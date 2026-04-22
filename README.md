# is-market-open

A lightweight macOS menu bar app that shows U.S. stock market status at a glance.

![is-market-open popover showing NYSE & Nasdaq closed with next session info](docs/screenshot.png)

## What it does

- **Status bar** — a colored dot and countdown: how long until the current session closes, or how long until it opens
  - 🟢 `2h 15m` — regular trading open, closes in 2h 15m
  - 🟡 `47m` — pre-market or after-hours active
  - 🔴 `opens in 3h 45m` — closed, next session countdown
- **Click** to see a full breakdown: session table with Eastern, Pacific, and your local timezone (if different), plus the next session name and time

Covers NYSE & Nasdaq hours:

| Session | Eastern |
|---|---|
| Pre-Market | 4:00 AM – 9:30 AM |
| Regular | 9:30 AM – 4:00 PM |
| After-Hours | 4:00 PM – 8:00 PM |

Weekends are always closed. Holiday support is not yet implemented.

## Requirements

- macOS 13 (Ventura) or later
- Xcode command-line tools (`xcode-select --install`)

## Build & run

```sh
make run
```

This builds a release binary, assembles `IsMarketOpen.app`, ad-hoc signs it, and launches it. The app lives in the menu bar with no Dock icon.

```sh
make clean   # remove build artifacts
```

On first launch macOS may show an unidentified developer warning — right-click the `.app` and choose **Open** to bypass it.

## Install

To install permanently and have the app start on login:

**1. Copy to Applications**
```sh
make bundle
cp -r IsMarketOpen.app /Applications/
```

**2. Add to Login Items**

Open **System Settings → General → Login Items**, click **+**, and select `/Applications/IsMarketOpen.app`.

The app will now start automatically on every login. To launch it immediately:
```sh
open /Applications/IsMarketOpen.app
```
