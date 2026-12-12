# is-market-open — macOS Menu Bar App

A SwiftUI menu bar app that shows scheduled equity trading on NYSE Tape A, the Nasdaq Stock Market, NYSE Arca, and Cboe EDGX, plus selected options on Cboe C1. It bundles exchange calendars and computes status locally.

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

## Cboe C1 options calendar

- The bundled C1 calendar covers 2026–2027 and is maintained independently of the equity exchanges. Outside coverage the tab shows Schedule unavailable and the next-session lookup stops at the calendar boundary.
- Standard sessions in Eastern time are AAPL Global 7:30–9:25 AM, Regular 9:30 AM–4:00 PM, and Curb 4:00–4:15 PM. SPY shares the Global window and trades Regular 9:30 AM–4:15 PM. AAPL and SPY extended sessions take effect October 19, 2026.
- SPX and SPXW share the index class hours. Global spans 8:15 PM on the prior Eastern evening to 9:25 AM, Regular is 9:30 AM–4:15 PM, and Curb is 4:15–5:00 PM. Order acceptance and the 9:25–9:30 AM break are outside trading hours.
- On early-close days AAPL Regular ends at 1:00 PM and its Curb runs 1:00–1:15 PM from November 16, 2026. SPY, SPX, and SPXW class Regular ends at 1:15 PM with no Curb. All times are Eastern.
- For holidays with shortened index Global trading, the preceding evening's index session ends at 11:30 AM on the holiday. The next eligible index Global opening may be at 8:15 PM on that holiday. C1 omits the session leading into New Year's Day, Good Friday, and Christmas. AAPL and SPY are closed on full holidays.
- The optional expiration input is the date listed on the contract, interpreted in Eastern time. Validate standard AM-settled SPX on the third Friday or its prior business day when the Friday is closed. Validate AAPL on Fridays and from February 2, 2026 on eligible Mondays and Wednesdays. For AAPL, a closed Friday or Wednesday shifts back and a closed Monday shifts forward. SPY and SPXW can expire on any C1 regular trading day. The checks establish calendar eligibility. Specific contract listings depend on the exchange.
- Keep the listed date separate from the final trading day. For the retained June 19, 2026 and June 18, 2027 Juneteenth expiration dates, use June 18 and June 17, respectively, for AAPL, SPY, and SPXW. For retained AM-settled SPX use the last trading days shown on OCC's expiration calendars, June 18, 2026 and June 16, 2027. Label these cutoffs as holiday-adjusted. Other closed dates are invalid as input. Shifted dates on contracts follow the normal validation rules.
- AAPL and SPY use the end of the product's final session on the final trading day. For ordinary AM-settled SPX use the previous C1 regular business day's close. PM-settled SPXW uses 4:00 PM ET on its final trading date or 1:00 PM ET on an early-close day. Clip sessions at the cutoff and suppress later openings. At the cutoff and afterward, show Trading ended for this expiration.
- Distinguish an invalid expiration date from one outside bundled coverage. The app computes scheduled trading hours offline from the user's supplied date. It has no live listing, quote, order-entry, or broker data.
- Sources include Cboe U.S. Options Hours & Holidays, the Cboe Options Exchange 24/5 FAQ, the Equity Options Extended Trading Hours FAQ, Cboe Rule 4.5(d), the Cboe SPX product specifications, OCC memo 59161, and OCC/OIC's 2026 and 2027 expiration calendars. Update [OptionsCalendar.swift](Sources/IsMarketOpen/OptionsCalendar.swift), these coverage notes, and the regression tests when the exchanges or OCC publish changed dates or rules.

## Menu bar and popover

- The menu bar counts down to the earliest close among active regular sessions, or among active extended sessions when only extended trading is open. It shows a closure only when every covered venue is closed and then counts down to the earliest known eligible open. The countdown names the venues sharing the target session and boundary when they are a subset of the tracked venues. The spoken label lists venues with unavailable coverage. When all calendars are outside coverage, the app shows Schedule unavailable.
- Green indicates regular trading, yellow indicates extended trading, red indicates a scheduled closure, and the secondary text color indicates unavailable coverage. The menu bar also provides a spoken session and countdown label.
- The app schedules a refresh at the next session change or in 30 seconds, whichever comes first. Opening the popover or changing the session filter also refreshes the app.
- The app plays the built-in macOS Tink sound once per regular equity opening time in either filter mode, including while viewing Options. Playback requires a refresh that crosses the opening within 30 seconds of the scheduled time. Starting the app during an active session is silent.
- The popover has Equities and Options tabs. It keeps a consistent width and sizes its height to the visible content. The Equities tab shows the current local time, the countdown's target session, and the Eastern date used for the exchange tables. Each venue section shows its status, session table, and next opening. The venue list scrolls when it exceeds the popover's available height. An overnight session can appear on both Eastern dates it touches. Times outside the current date in a displayed timezone carry a weekday label. The next opening's date label and time both use the user's local timezone.
- The Options tab shows the selected C1 product, session status, the current session's closing countdown, today's Eastern schedule in Eastern and local time, and the next opening in local time. The optional cutoff is displayed in Eastern time. While visible, the Options timeline refreshes at the selected product's next session boundary or Eastern midnight, with a 30-second refresh for the countdown. Expiration cutoffs are session boundaries. The menu bar and opening chime use the separate equity model.
- The persisted **Regular only** filter applies to equity exchange statuses, displayed rows, countdowns, and next openings. A venue outside its regular session displays Regular trading closed.
- The local column appears when its offsets differ from both Eastern and Pacific across the displayed times. Date formatting uses en_US_POSIX for 12-hour times.

## File layout

```text
Sources/IsMarketOpen/
  ExchangeCalendar.swift      Offline schedules and session boundaries
  IsMarketOpenApp.swift       Menu bar entry point
  MarketStatusModel.swift     Status, countdown, and local date formatting
  OptionsCalendar.swift       Cboe C1 sessions, holidays, expiration cutoffs
  OptionsView.swift           Product picker, expiration date, and options schedule
  PopoverView.swift           Tab selection, equity status, and equity session tables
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
