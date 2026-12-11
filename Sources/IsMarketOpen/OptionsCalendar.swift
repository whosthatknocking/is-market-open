import Foundation

enum OptionsProduct: String, CaseIterable, Identifiable {
    case aapl = "AAPL"
    case spy = "SPY"
    case spx = "SPX"
    case spxw = "SPXW"

    var id: Self { self }

    var isIndex: Bool { self == .spx || self == .spxw }

    var title: String {
        switch self {
        case .spx: return "SPX (AM-settled)"
        case .spxw: return "SPXW (PM-settled)"
        case .aapl, .spy: return rawValue
        }
    }
}

enum OptionsCalendar {
    enum SessionKind: String {
        case global = "Global"
        case regular = "Regular"
        case curb = "Curb"
    }

    struct Session: Identifiable {
        let kind: SessionKind
        let start: Date
        let end: Date

        var id: Date { start }

        func isActive(at date: Date) -> Bool {
            start <= date && date < end
        }
    }

    enum Status: Equatable {
        case open(SessionKind), closed, ended, unavailable, invalidExpiration
    }

    struct Snapshot {
        let status: Status
        let sessions: [Session]
        let active: Session?
        let next: Session?
        let lastTrade: Date?
    }

    private struct YearSchedule {
        let closed: Set<String>
        let shortGlobal: Set<String>
        let earlyClose: Set<String>
    }

    private enum Day {
        case regular, earlyClose, closed, globalOnly

        var hasRegularTrading: Bool { self == .regular || self == .earlyClose }
    }

    // Cboe C1 U.S. Options Hours & Holidays and the Cboe 24/5 FAQ.
    private static let years = [
        2026: YearSchedule(
            closed: ["01-01", "04-03", "12-25"],
            shortGlobal: ["01-19", "02-16", "05-25", "06-19", "07-03", "09-07", "11-26"],
            earlyClose: ["11-27", "12-24"]
        ),
        2027: YearSchedule(
            closed: ["01-01", "03-26", "12-24"],
            shortGlobal: ["01-18", "02-15", "05-31", "06-18", "07-05", "09-06", "11-25"],
            earlyClose: ["11-26"]
        ),
    ]

    private static let eastern = ExchangeCalendar.eastern
    private static let equityGlobalLaunch = eastern.date(from: DateComponents(year: 2026, month: 10, day: 19))!
    private static let equityEarlyCurbLaunch = eastern.date(from: DateComponents(year: 2026, month: 11, day: 16))!

    static func snapshot(for product: OptionsProduct, at now: Date, expiration: Date? = nil) -> Snapshot {
        guard let sessions = sessions(for: product, on: now) else {
            return Snapshot(status: .unavailable, sessions: [], active: nil, next: nil, lastTrade: nil)
        }

        let lastTrade = expiration.flatMap { lastTradingTime(for: product, expiration: $0) }
        if expiration != nil && lastTrade == nil {
            return Snapshot(status: .invalidExpiration, sessions: [], active: nil, next: nil, lastTrade: nil)
        }

        let visible = sessions.compactMap { applyingCutoff(lastTrade, to: $0) }
        let active = visible.first { $0.isActive(at: now) }
        if let lastTrade, now >= lastTrade {
            return Snapshot(status: .ended, sessions: visible, active: nil, next: nil, lastTrade: lastTrade)
        }

        return Snapshot(
            status: active.map { .open($0.kind) } ?? .closed,
            sessions: visible, active: active,
            next: nextSession(for: product, after: now, before: lastTrade),
            lastTrade: lastTrade
        )
    }

    private static func sessions(for product: OptionsProduct, on date: Date) -> [Session]? {
        guard let schedule = day(on: date) else { return nil }
        var sessions: [Session] = []

        if product.isIndex, let global = indexGlobal(endingOn: date, schedule: schedule) {
            sessions.append(global)
        }

        if schedule.hasRegularTrading {
            let earlyClose = schedule == .earlyClose
            let regularOpen = ExchangeCalendar.time(9, 30, on: date)
            let regularClose = ExchangeCalendar.time(earlyClose ? 13 : 16, product == .aapl ? 0 : 15, on: date)

            if !product.isIndex && date >= equityGlobalLaunch {
                sessions.append(Session(
                    kind: .global, start: ExchangeCalendar.time(7, 30, on: date),
                    end: ExchangeCalendar.time(9, 25, on: date)
                ))
            }
            sessions.append(Session(kind: .regular, start: regularOpen, end: regularClose))

            let aaplCurbLaunch = earlyClose ? equityEarlyCurbLaunch : equityGlobalLaunch
            if product == .aapl && date >= aaplCurbLaunch {
                let end = ExchangeCalendar.time(earlyClose ? 13 : 16, 15, on: date)
                sessions.append(Session(kind: .curb, start: regularClose, end: end))
            }
            if product.isIndex && !earlyClose {
                sessions.append(Session(kind: .curb, start: regularClose, end: ExchangeCalendar.time(17, on: date)))
            }
        }

        if product.isIndex,
           let tomorrow = adjacentDay(to: date, offset: 1), let nextDay = day(on: tomorrow),
           let global = indexGlobal(endingOn: tomorrow, schedule: nextDay) {
            sessions.append(global)
        }
        return sessions
    }

    private static func day(on date: Date) -> Day? {
        let components = eastern.dateComponents([.year, .month, .day, .weekday], from: date)
        guard let year = years[components.year!] else { return nil }
        let monthDay = String(format: "%02d-%02d", components.month!, components.day!)
        if components.weekday == 1 || components.weekday == 7 || year.closed.contains(monthDay) { return .closed }
        if year.shortGlobal.contains(monthDay) { return .globalOnly }
        return year.earlyClose.contains(monthDay) ? .earlyClose : .regular
    }

    private static func adjacentDay(to date: Date, offset: Int) -> Date? {
        eastern.date(byAdding: .day, value: offset, to: eastern.startOfDay(for: date))
    }

    private static func indexGlobal(endingOn date: Date, schedule: Day) -> Session? {
        guard schedule != .closed, let previous = adjacentDay(to: date, offset: -1) else { return nil }
        let end = schedule == .globalOnly
            ? ExchangeCalendar.time(11, 30, on: date)
            : ExchangeCalendar.time(9, 25, on: date)
        return Session(kind: .global, start: ExchangeCalendar.time(20, 15, on: previous), end: end)
    }

    private static func lastTradingTime(for product: OptionsProduct, expiration: Date) -> Date? {
        guard let expiryDay = day(on: expiration), expiryDay.hasRegularTrading else { return nil }

        switch product {
        case .aapl, .spy:
            return sessions(for: product, on: expiration)?.last?.end
        case .spxw:
            return ExchangeCalendar.time(expiryDay == .earlyClose ? 13 : 16, on: expiration)
        case .spx:
            var date = expiration
            while let previous = adjacentDay(to: date, offset: -1), let previousDay = day(on: previous) {
                if previousDay.hasRegularTrading {
                    // AM-settled SPX currently ends at the prior business day's close.
                    return previousDay == .earlyClose
                        ? ExchangeCalendar.time(13, 15, on: previous)
                        : ExchangeCalendar.time(17, on: previous)
                }
                date = previous
            }
            return nil
        }
    }

    private static func applyingCutoff(_ cutoff: Date?, to session: Session) -> Session? {
        guard let cutoff, session.end > cutoff else { return session }
        guard session.start < cutoff else { return nil }
        return Session(kind: session.kind, start: session.start, end: cutoff)
    }

    private static func nextSession(for product: OptionsProduct, after now: Date, before cutoff: Date?) -> Session? {
        var date = eastern.startOfDay(for: now)
        while let sessions = sessions(for: product, on: date) {
            if let next = sessions.first(where: { $0.start > now }) {
                return applyingCutoff(cutoff, to: next)
            }
            guard let tomorrow = adjacentDay(to: date, offset: 1), cutoff.map({ tomorrow < $0 }) ?? true else {
                break
            }
            date = tomorrow
        }
        return nil
    }
}
