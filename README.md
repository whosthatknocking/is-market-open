# is-market-open

A lightweight macOS menu bar app that shows the scheduled status of NYSE and Nasdaq equity trading.

## What it does

- The menu bar counts down to the active session's close or the next scheduled opening. It names the exchange when only one calendar covers the date. Green indicates regular trading, yellow indicates extended trading, and red indicates a scheduled closure.
- The popover shows the Eastern schedule date alongside your current local time. It lists each exchange's status, session times in Eastern, Pacific, and local time when different, and its next opening in local time.
- **Regular only** shows regular trading in the status, countdown, and session tables. The app remembers your selection.
- A short macOS sound plays when regular trading opens while the app is running. A shared NYSE and Nasdaq opening plays once.

## Exchange schedules

| Exchange and session | Standard day (ET) | Early-close day (ET) |
|---|---|---|
| NYSE Tape A core trading | 9:30 AM – 4:00 PM | 9:30 AM – 1:00 PM |
| Nasdaq Overnight | 9:00 PM the previous evening – 3:55 AM | 9:00 PM the previous evening – 3:55 AM |
| Nasdaq Pre-Market | 4:00 AM – 9:30 AM | 4:00 AM – 9:30 AM |
| Nasdaq Regular | 9:30 AM – 4:00 PM | 9:30 AM – 1:00 PM |
| Nasdaq After-Hours | 4:00 PM – 8:00 PM | 1:00 PM – 5:00 PM |

Nasdaq overnight begins **Sunday, December 6, 2026 at 9:00 PM ET**. It opens Sunday through Thursday evenings when the next Eastern date is a Nasdaq trading day. An overnight session can start on a holiday evening if trading resumes the following day. Nasdaq closes between the overnight and pre-market sessions from 3:55 AM to 4:00 AM ET.

The offline calendars cover **NYSE 2025–2028** and **Nasdaq 2025–2027**. Each exchange shows **Schedule unavailable** outside its own calendar range. Calendar updates ship with the app.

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
