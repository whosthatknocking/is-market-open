# is-market-open — macOS Menu Bar App

A SwiftUI menu bar app that shows scheduled equity trading for NYSE Tape A and the Nasdaq Stock Market. It bundles exchange calendars and computes status locally.

## Tech stack

- Swift 5.9 or later
- SwiftUI MenuBarExtra with window style
- Swift Package Manager and Makefile for app bundle assembly
- Minimum macOS 13 (Ventura)

## Exchange calendar

All session boundaries and trade dates use the Gregorian calendar in America/New_York. Session starts are inclusive and ends are exclusive.

| Exchange and session | Standard day (ET) | Early-close day (ET) |
|---|---|---|
| NYSE Tape A core trading | 9:30 AM – 4:00 PM | 9:30 AM – 1:00 PM |
| Nasdaq Overnight | 9:00 PM the previous evening – 3:55 AM | 9:00 PM the previous evening – 3:55 AM |
| Nasdaq Pre-Market | 4:00 AM – 9:30 AM | 4:00 AM – 9:30 AM |
| Nasdaq Regular | 9:30 AM – 4:00 PM | 9:30 AM – 1:00 PM |
| Nasdaq After-Hours | 4:00 PM – 8:00 PM | 1:00 PM – 5:00 PM |

- NYSE and Nasdaq have separate schedules. Bundled coverage runs through 2028 for NYSE and through 2027 for Nasdaq, starting in 2025 for both. The next-session lookup stops at each exchange's coverage boundary.
- Weekends and exchange holidays have zero daytime sessions. Nasdaq attaches each overnight session to the trading date on which it ends. From December 6, 2026, it opens at 9:00 PM ET on the previous calendar evening when the next Eastern date is a Nasdaq trading day. This includes Sundays and Monday–Thursday holiday evenings when trading resumes the following day.
- The scheduled Nasdaq overnight cutoff is 3:55 AM ET. The 4:00 AM pre-market open leaves a five-minute closure. The next opening after Friday trading is the first eligible session of the following week.
- Sources for the offline data are NYSE Holidays & Trading Hours, NYSE Group's equity holiday calendars, Nasdaq's U.S. holiday schedules and 2027 Trading Calendar, and Nasdaq Equity Trader Alerts 2026-69 and 2026-72. Both calendars include the January 9, 2025 national day of mourning.
- Update the applicable exchange's data in [ExchangeCalendar.swift](Sources/IsMarketOpen/ExchangeCalendar.swift) when an exchange publishes additional dates or changes its hours. Update the coverage documentation and regression tests with each change.

## Menu bar and popover

- The menu bar counts down to the earliest close among active regular sessions, or among active extended sessions when only extended trading is open. During a closure it counts down to the earliest known eligible open. If no upcoming session is available, it shows the current closure. It names the covered exchange whenever only one calendar covers the date. The spoken label also names the exchange with unavailable coverage. If both exchanges are outside coverage, it shows Schedule unavailable.
- Green indicates regular trading, yellow indicates extended trading, red indicates a scheduled closure, and the secondary text color indicates unavailable coverage. The menu bar also provides a spoken session and countdown label.
- The app schedules a refresh at the next session change or in 30 seconds, whichever comes first. Opening the popover or changing the session filter also refreshes the app.
- The app plays the built-in macOS Tink sound once per regular opening time in either filter mode. Playback requires a refresh that crosses the opening within 30 seconds of the scheduled time. Starting the app during an active session is silent.
- The popover shows the current local time and labels the Eastern date used for the exchange tables. Each exchange section shows its status, session table, and next opening. An overnight session can appear on both Eastern dates it touches. Times outside the current date in a displayed timezone carry a weekday label. The next opening's date label and time both use the user's local timezone.
- The persisted **Regular only** filter applies to exchange statuses, displayed rows, countdowns, and next openings. A venue outside its regular session displays Regular trading closed.
- The local column appears when its offsets differ from both Eastern and Pacific across the displayed times. Date formatting uses en_US_POSIX for 12-hour times.

## File layout

```text
Sources/IsMarketOpen/
  ExchangeCalendar.swift      Offline schedules and session boundaries
  IsMarketOpenApp.swift       Menu bar entry point
  MarketStatusModel.swift     Status, countdown, and local date formatting
  PopoverView.swift           Exchange status and session tables
Tests/IsMarketOpenTests/      Fixed-time regression tests
.github/workflows/macos.yml   Build, XCTest, and signature verification
```

## Build, run, and test

Use the developer tools from a full Xcode installation for swift test.

The run target matches the executable's full path when replacing a running checkout instance.

```sh
make run       # build, assemble, sign, and launch
make bundle    # build, assemble, and sign
swift test     # run regression tests
make clean     # remove build artifacts
```

The macOS GitHub Actions workflow runs on pull requests and pushes to main.
