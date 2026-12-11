# is-market-open

A lightweight macOS menu bar app that shows scheduled equity trading on NYSE Tape A, Nasdaq, NYSE Arca, and Cboe EDGX.

## What it does

- The menu bar counts down to the next close among active regular sessions or, outside regular hours, active extended sessions. When all covered venues are closed it counts down to the next opening. It names the venues when the countdown applies to a subset. Green indicates regular trading, yellow indicates extended trading, and red indicates a scheduled closure.
- The popover shows which session the countdown refers to, the Eastern schedule date, and your current local time. It lists each venue's status, session times in Eastern, Pacific, and local time when different, and its next opening in local time.
- **Regular only** shows regular trading in the status, countdown, and session tables. The app remembers your selection.
- A short macOS sound plays when regular equity trading opens while the app is running. Simultaneous openings across venues play once.

## Exchange schedules

| Exchange and session | Standard day (ET) | Early-close day (ET) |
|---|---|---|
| NYSE Tape A core trading | 9:30 AM – 4:00 PM | 9:30 AM – 1:00 PM |
| Nasdaq Overnight | 9:00 PM the previous evening – 3:55 AM | 9:00 PM the previous evening – 3:55 AM |
| NYSE Arca and Cboe EDGX Overnight | 9:00 PM the previous evening – 4:00 AM | 9:00 PM the previous evening – 4:00 AM |
| Nasdaq, NYSE Arca, and Cboe EDGX Pre-Market | 4:00 AM – 9:30 AM | 4:00 AM – 9:30 AM |
| Nasdaq, NYSE Arca, and Cboe EDGX Regular | 9:30 AM – 4:00 PM | 9:30 AM – 1:00 PM |
| Nasdaq, NYSE Arca, and Cboe EDGX After-Hours | 4:00 PM – 8:00 PM | 1:00 PM – 5:00 PM |

Overnight trading at Nasdaq, NYSE Arca, and Cboe EDGX starts **Sunday, December 6, 2026 at 9:00 PM ET**. It opens Sunday through Thursday evenings when the next Eastern date is a trading day for that venue. The app still shows extended trading during Nasdaq's **3:55–4:00 AM ET** pause when Arca or EDGX is open.

The offline calendars cover **NYSE Tape A and NYSE Arca 2025–2028**, **Nasdaq 2025–2027**, and **Cboe EDGX 2026–2027**. Each venue shows **Schedule unavailable** outside its own calendar range. Calendar updates ship with the app.

## Requirements

- macOS 13 (Ventura) or later
- Xcode command-line tools with Swift 5.9 or later
- For tests, select the developer tools from a full Xcode installation.

## Build & run

```sh
make run
```

This builds a release binary, assembles and ad-hoc signs IsMarketOpen.app, and starts a new menu bar instance from this checkout. Repeating the command restarts that checkout's instance.

```sh
swift test   # run the calendar and countdown regression tests
make bundle  # build and assemble the app
make clean   # remove build artifacts
```

GitHub Actions runs the regression tests and verifies the signed app bundle on macOS for pull requests and pushes to main.

If macOS blocks a trusted build, try opening it and then look for **Open Anyway** under **System Settings → Privacy & Security**.

## Install

To install permanently and have the app start on login:

1. Build and copy the bundle to Applications.

   ```sh
   make bundle
   cp -r IsMarketOpen.app /Applications/
   ```

2. Open **System Settings → General → Login Items**, click **+**, and select IsMarketOpen.app.

To launch it immediately, run:

```sh
open /Applications/IsMarketOpen.app
```
