# is-market-open

A lightweight macOS menu bar app that shows scheduled equity trading on NYSE Tape A, Nasdaq, NYSE Arca, and Cboe EDGX, plus selected options on Cboe C1.

## What it does

- The menu bar counts down to the next close among active regular sessions or, outside regular hours, active extended sessions. When all covered venues are closed it counts down to the next opening. It names the venues when the countdown applies to a subset. Green indicates regular trading, yellow indicates extended trading, and red indicates a scheduled closure.
- The popover shows which session the countdown refers to, the Eastern schedule date, and your current local time. It lists each venue's status, session times in Eastern, Pacific, and local time when different, and its next opening in local time.
- **Regular only** shows regular trading in the status, countdown, and session tables. The app remembers your selection.
- A short macOS sound plays when regular equity trading opens while the app is running. Simultaneous openings across venues play once, even with the Options tab selected.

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

## Cboe C1 options

Open the popover, select **Options**, and choose **AAPL**, **SPY**, **SPX (AM-settled)**, or **SPXW (PM-settled)**. The tab shows the current session, the next scheduled opening, and the Eastern day's sessions in Eastern and local time. The popover adjusts its height as the visible content changes. The menu bar continues to track equities with the Options tab open.

| Product | Global (ET) | Regular (ET) | Curb (ET) |
|---|---|---|---|
| AAPL | 7:30–9:25 AM | 9:30 AM–4:00 PM | 4:00–4:15 PM |
| SPY | 7:30–9:25 AM | 9:30 AM–4:15 PM | — |
| SPX and SPXW | 8:15 PM the previous evening–9:25 AM | 9:30 AM–4:15 PM | 4:15–5:00 PM |

Turn on **Apply expiration cutoff** and enter the expiration date printed on the contract in Eastern time. The offline rules check standard monthly SPX dates, AAPL weekly dates and their holiday shifts, and SPY and SPXW trading-day expirations. A date that passes these rules is eligible under the schedule. Individual series listings and strikes depend on the exchange.

On standard days, SPY trades until 4:15 PM ET. AAPL trades until 4:00 PM ET before October 19, 2026 and until 4:15 PM ET after Curb launches on that date. Both end at 1:15 PM ET on the bundled early-close days. SPX usually ends at the prior C1 business day's close at 5:00 PM ET. SPXW ends at 4:00 PM ET on its final trading day, or 1:00 PM ET on an early-close day. The tab shows a **Holiday-adjusted cutoff** for the published June 19, 2026 and June 18, 2027 Juneteenth exceptions. Enter the shifted date if that is the date printed on the contract.

The bundled C1 calendar covers **2026–2027**, including shortened index Global sessions on some U.S. holidays. AAPL and SPY extended hours start October 19, 2026. The Options tab refreshes at the selected product's session boundaries while visible. The chime follows regular equities.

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
