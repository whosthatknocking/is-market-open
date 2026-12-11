# is-market-open — macOS Menu Bar App

A SwiftUI menu bar app that shows scheduled equity trading on NYSE Tape A, the Nasdaq Stock Market, NYSE Arca, and Cboe EDGX. It bundles exchange calendars and computes status locally.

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
| NYSE Arca and Cboe EDGX Overnight | 9:00 PM the previous evening – 4:00 AM | 9:00 PM the previous evening – 4:00 AM |
| Nasdaq, NYSE Arca, and Cboe EDGX Pre-Market | 4:00 AM – 9:30 AM | 4:00 AM – 9:30 AM |
| Nasdaq, NYSE Arca, and Cboe EDGX Regular | 9:30 AM – 4:00 PM | 9:30 AM – 1:00 PM |
| Nasdaq, NYSE Arca, and Cboe EDGX After-Hours | 4:00 PM – 8:00 PM | 1:00 PM – 5:00 PM |

- Bundled coverage is 2025–2028 for NYSE Tape A and NYSE Arca, 2025–2027 for Nasdaq, and 2026–2027 for Cboe EDGX. The next-session lookup stops at each venue's coverage boundary.
- Weekends and exchange holidays have zero daytime sessions. Nasdaq, NYSE Arca, and Cboe EDGX attach each overnight session to the trading date on which it ends. Their first overnight opening was December 6, 2026 at 9:00 PM ET. Subsequent sessions start at 9:00 PM on the previous calendar evening when the next Eastern date is a trading day for that venue, including Sundays and eligible holiday evenings.
- Nasdaq stops at 3:55 AM ET and resumes at 4:00 AM ET. NYSE Arca and Cboe EDGX move directly from overnight to pre-market at 4:00 AM ET. The next opening after Friday trading is the first eligible session of the following week.
- NYSE Arca's December 23, 2027 late session ends at 5:00 PM ET ahead of the observed Christmas holiday. Its regular session follows standard hours that day.
- Offline sources include NYSE Holidays & Trading Hours and the NYSE Arca extended-hours launch notice, Nasdaq's U.S. holiday schedules and Equity Trader Alerts 2026-69 and 2026-72, and Cboe U.S. Equities Hours & Holidays and notice C2026063004.
- Update the applicable exchange's data in [ExchangeCalendar.swift](Sources/IsMarketOpen/ExchangeCalendar.swift) when an exchange publishes additional dates or changes its hours. Update the coverage documentation and regression tests with each change.

## Menu bar and popover

- The menu bar counts down to the earliest close among active regular sessions, or among active extended sessions when only extended trading is open. It shows a closure only when every covered venue is closed and then counts down to the earliest known eligible open. The countdown names the venues sharing the target session and boundary when they are a subset of the tracked venues. The spoken label lists venues with unavailable coverage. When all calendars are outside coverage, the app shows Schedule unavailable.
- Green indicates regular trading, yellow indicates extended trading, red indicates a scheduled closure, and the secondary text color indicates unavailable coverage. The menu bar also provides a spoken session and countdown label.
- The app schedules a refresh at the next session change or in 30 seconds, whichever comes first. Opening the popover or changing the session filter also refreshes the app.
- The app plays the built-in macOS Tink sound once per regular opening time in either filter mode. Playback requires a refresh that crosses the opening within 30 seconds of the scheduled time. Starting the app during an active session is silent.
- The popover shows the current local time, the countdown's target session, and the Eastern date used for the exchange tables. Each venue section shows its status, session table, and next opening. The venue list scrolls when it exceeds the popover's available height. An overnight session can appear on both Eastern dates it touches. Times outside the current date in a displayed timezone carry a weekday label. The next opening's date label and time both use the user's local timezone.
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
