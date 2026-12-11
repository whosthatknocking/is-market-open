import Foundation

enum Exchange: String, CaseIterable, Identifiable {
    case nyse = "NYSE"
    case nasdaq = "Nasdaq"
    case nyseArca = "NYSE Arca"
    case cboeEDGX = "Cboe EDGX"

    var id: Self { self }

    var countdownName: String {
        switch self {
        case .nyseArca: return "Arca"
        case .cboeEDGX: return "EDGX"
        case .nyse, .nasdaq: return rawValue
        }
    }
}

enum SessionKind: String {
    case overnight = "Overnight"
    case preMarket = "Pre-Market"
    case regular = "Regular"
    case afterHours = "After-Hours"
}

enum ExchangeCalendar {
    struct Session {
        let kind: SessionKind
        let start: Date
        let end: Date

        func isActive(at date: Date) -> Bool {
            date >= start && date < end
        }
    }

    private struct YearSchedule {
        let holidays: Set<String>
        let earlyCloses: Set<String>
    }

    private enum TradingDay {
        case closed, standard, earlyClose
    }

    // The published NYSE and Nasdaq equity calendars agree on these dates,
    // including the January 9, 2025 national day of mourning.
    private static let sharedYears: [Int: YearSchedule] = [
        2025: YearSchedule(
            holidays: ["01-01", "01-09", "01-20", "02-17", "04-18", "05-26", "06-19", "07-04", "09-01", "11-27", "12-25"],
            earlyCloses: ["07-03", "11-28", "12-24"]
        ),
        2026: YearSchedule(
            holidays: ["01-01", "01-19", "02-16", "04-03", "05-25", "06-19", "07-03", "09-07", "11-26", "12-25"],
            earlyCloses: ["11-27", "12-24"]
        ),
        2027: YearSchedule(
            holidays: ["01-01", "01-18", "02-15", "03-26", "05-31", "06-18", "07-05", "09-06", "11-25", "12-24"],
            earlyCloses: ["11-26"]
        ),
    ]

    private static let nyseYears = sharedYears.merging([
        2028: YearSchedule(
            holidays: ["01-17", "02-21", "04-14", "05-29", "06-19", "07-04", "09-04", "11-23", "12-25"],
            earlyCloses: ["07-03", "11-24"]
        ),
    ]) { _, nyseSchedule in nyseSchedule }

    private static let nasdaqYears = sharedYears
    private static let edgxYears = sharedYears.filter { $0.key >= 2026 }

    static let eastern: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }()

    private static let firstOvernightOpen = eastern.date(from: DateComponents(
        year: 2026, month: 12, day: 6, hour: 21
    ))!

    /// Sessions intersecting the Eastern calendar date, in opening order.
    /// A nil result means the exchange's calendar does not cover the date.
    static func sessions(for exchange: Exchange, on date: Date) -> [Session]? {
        guard let day = tradingDay(for: exchange, on: date) else { return nil }
        var sessions: [Session] = []
        let hasExtendedHours = exchange != .nyse

        if day != .closed {
            let earlyClose = day == .earlyClose
            let regularOpen = time(9, 30, on: date)
            let regularClose = time(earlyClose ? 13 : 16, on: date)

            if hasExtendedHours {
                if let overnight = overnight(for: exchange, endingOn: date) { sessions.append(overnight) }
                sessions.append(Session(kind: .preMarket, start: time(4, on: date), end: regularOpen))
            }
            sessions.append(Session(kind: .regular, start: regularOpen, end: regularClose))
            if hasExtendedHours {
                let shortArcaSession = exchange == .nyseArca && eastern.isDate(date, inSameDayAs: arcaLateClose2027)
                let afterHoursEnd = time(earlyClose || shortArcaSession ? 17 : 20, on: date)
                sessions.append(Session(kind: .afterHours, start: regularClose, end: afterHoursEnd))
            }
        }

        if hasExtendedHours,
           let tomorrow = eastern.date(byAdding: .day, value: 1, to: eastern.startOfDay(for: date)),
           let nextDay = tradingDay(for: exchange, on: tomorrow), nextDay != .closed,
           let overnight = overnight(for: exchange, endingOn: tomorrow) {
            sessions.append(overnight)
        }
        return sessions
    }

    private static func tradingDay(for exchange: Exchange, on date: Date) -> TradingDay? {
        let day = eastern.dateComponents([.year, .month, .day, .weekday], from: date)
        let years: [Int: YearSchedule]
        switch exchange {
        case .nyse, .nyseArca: years = nyseYears
        case .nasdaq: years = nasdaqYears
        case .cboeEDGX: years = edgxYears
        }
        guard let schedule = years[day.year!] else { return nil }
        let monthDay = String(format: "%02d-%02d", day.month!, day.day!)
        if day.weekday == 1 || day.weekday == 7 || schedule.holidays.contains(monthDay) { return .closed }
        return schedule.earlyCloses.contains(monthDay) ? .earlyClose : .standard
    }

    // NYSE lists a 5 p.m. late cutoff before its observed 2027 Christmas closure.
    private static let arcaLateClose2027 = eastern.date(from: DateComponents(
        year: 2027, month: 12, day: 23
    ))!

    // The overnight session belongs to the trading day on which it ends.
    private static func overnight(for exchange: Exchange, endingOn tradeDate: Date) -> Session? {
        let previousDay = eastern.date(byAdding: .day, value: -1, to: eastern.startOfDay(for: tradeDate))!
        let start = time(21, on: previousDay)
        guard start >= firstOvernightOpen else { return nil }
        let end = exchange == .nasdaq ? time(3, 55, on: tradeDate) : time(4, on: tradeDate)
        return Session(kind: .overnight, start: start, end: end)
    }

    private static func time(_ hour: Int, _ minute: Int = 0, on date: Date) -> Date {
        eastern.date(bySettingHour: hour, minute: minute, second: 0, of: date)!
    }
}
