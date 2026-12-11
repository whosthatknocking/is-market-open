import AppKit
import Foundation
import SwiftUI

enum TradingStatus: Equatable {
    case open(SessionKind), closed, unavailable

    var color: Color {
        switch self {
        case .open(.regular): return .green
        case .open: return .yellow
        case .closed: return .red
        case .unavailable: return .secondary
        }
    }

    func label(regularOnly: Bool) -> String {
        switch self {
        case .open(.regular): return "Regular trading open"
        case .open(let kind): return "\(kind.rawValue) open"
        case .closed: return regularOnly ? "Regular trading closed" : "Closed"
        case .unavailable: return "Schedule unavailable"
        }
    }
}

struct SessionInfo: Identifiable {
    let id: Date
    let kind: SessionKind
    let isActive: Bool
    let etRange: String
    let ptRange: String
    let localRange: String?
}

struct NextSession {
    let kind: SessionKind
    let startsAt: Date
    let localTime: String
    let dayLabel: String
}

struct ExchangeInfo: Identifiable {
    let exchange: Exchange
    let status: TradingStatus
    let sessions: [SessionInfo]
    let nextSession: NextSession?

    var id: Exchange { exchange }
}

struct MarketInfo {
    let overall: TradingStatus
    let exchanges: [ExchangeInfo]
    let now: Date
    let localTimezone: TimeZone
    let showLocal: Bool
    let countdownText: String
    let countdownDetail: String
    let accessibilityLabel: String
    let activeRegularOpening: Date?
    let nextSessionChange: Date?

    var easternScheduleDate: String {
        let formatter = DateFormatter()
        formatter.locale = MarketStatusModel.posix
        formatter.timeZone = MarketStatusModel.etTZ
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter.string(from: now)
    }
}

class MarketStatusModel: ObservableObject {
    private struct VenueSession {
        let exchange: Exchange
        let session: ExchangeCalendar.Session
    }

    @Published var info: MarketInfo
    @Published var regularOnly: Bool {
        didSet {
            UserDefaults.standard.set(regularOnly, forKey: "regularOnly")
            refresh()
        }
    }

    static let etTZ = ExchangeCalendar.eastern.timeZone
    static let ptTZ = TimeZone(identifier: "America/Los_Angeles")!
    static let posix = Locale(identifier: "en_US_POSIX")

    private static let refreshInterval: TimeInterval = 30
    private static let openingAlertWindow: TimeInterval = 30

    private var timer: Timer?
    private var lastAnnouncedOpening: Date?

    init() {
        let savedRegularOnly = UserDefaults.standard.bool(forKey: "regularOnly")
        regularOnly = savedRegularOnly
        info = Self.compute(regularOnly: savedRegularOnly)
        scheduleRefresh()
    }

    deinit { timer?.invalidate() }

    func refresh() {
        let snapshot = Self.compute(regularOnly: regularOnly)
        let opening = Self.openingToAnnounce(in: snapshot, since: info.now, lastAnnounced: lastAnnouncedOpening)
        if let opening { lastAnnouncedOpening = opening }

        info = snapshot
        scheduleRefresh()

        if opening != nil, NSSound(named: NSSound.Name("Tink"))?.play() != true {
            NSSound.beep()
        }
    }

    private func scheduleRefresh() {
        timer?.invalidate()
        let timer = Timer(fire: Self.nextRefreshDate(for: info), interval: 0, repeats: false) { [weak self] _ in
            self?.refresh()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    static func nextRefreshDate(for snapshot: MarketInfo) -> Date {
        let periodicRefresh = snapshot.now.addingTimeInterval(refreshInterval)
        return min(snapshot.nextSessionChange ?? periodicRefresh, periodicRefresh)
    }

    static func openingToAnnounce(in snapshot: MarketInfo, since previous: Date, lastAnnounced: Date?) -> Date? {
        guard let opening = snapshot.activeRegularOpening,
              previous < opening,
              snapshot.now.timeIntervalSince(opening) < openingAlertWindow else { return nil }
        if let lastAnnounced, opening <= lastAnnounced { return nil }
        return opening
    }

    static func compute(
        regularOnly: Bool = false,
        now: Date = Date(),
        localTZ: TimeZone = .current
    ) -> MarketInfo {
        let schedules = Exchange.allCases.map { exchange in
            let schedule = ExchangeCalendar.sessions(for: exchange, on: now)
            let visible = (schedule ?? []).filter { !regularOnly || $0.kind == .regular }
            let active = visible.first { $0.isActive(at: now) }
            let next = findNextSession(for: exchange, after: now, regularOnly: regularOnly)
            let status = active.map { TradingStatus.open($0.kind) } ?? (schedule == nil ? .unavailable : .closed)
            return (exchange: exchange, status: status, visible: visible, active: active, next: next)
        }

        let dates = [now] + schedules.flatMap { $0.visible }.flatMap { [$0.start, $0.end] }
        let showLocal = ![etTZ, ptTZ].contains { zone in
            dates.allSatisfy { zone.secondsFromGMT(for: $0) == localTZ.secondsFromGMT(for: $0) }
        }

        let exchanges = schedules.map { schedule in
            let sessions = schedule.visible.map { session in
                SessionInfo(
                    id: session.start, kind: session.kind, isActive: session.isActive(at: now),
                    etRange: formatRange(from: session.start, to: session.end, relativeTo: now, in: etTZ),
                    ptRange: formatRange(from: session.start, to: session.end, relativeTo: now, in: ptTZ),
                    localRange: showLocal ? formatRange(from: session.start, to: session.end, relativeTo: now, in: localTZ) : nil
                )
            }
            let next = schedule.next.map { session in
                NextSession(
                    kind: session.kind, startsAt: session.start,
                    localTime: formatTime(session.start, in: localTZ),
                    dayLabel: localDayLabel(for: session.start, relativeTo: now, in: localTZ)
                )
            }
            return ExchangeInfo(exchange: schedule.exchange, status: schedule.status, sessions: sessions, nextSession: next)
        }

        let activeSessions = schedules.compactMap { schedule in
            schedule.active.map { VenueSession(exchange: schedule.exchange, session: $0) }
        }
        let nextSessions = schedules.compactMap { schedule in
            schedule.next.map { VenueSession(exchange: schedule.exchange, session: $0) }
        }
        let regularSessions = activeSessions.filter { $0.session.kind == .regular }
        let closeCandidates = regularSessions.isEmpty ? activeSessions : regularSessions
        let active = closeCandidates.min { $0.session.end < $1.session.end }?.session
        let next = nextSessions.min { $0.session.start < $1.session.start }?.session
        let nextSessionChange = (activeSessions.map { $0.session.end } + nextSessions.map { $0.session.start }).min()
        let coveredExchanges = exchanges.filter { $0.status != .unavailable }
        let overall: TradingStatus
        let countdownText: String
        let countdownDetail: String

        if let active {
            overall = .open(active.kind)
            let duration = formatCountdown(seconds: Int(active.end.timeIntervalSince(now)))
            let venues = closeCandidates.filter { $0.session.end == active.end && $0.session.kind == active.kind }
                .map(\.exchange)
            let names = venueNames(venues)
            countdownText = names.isEmpty ? duration : "\(names) \(duration)"
            countdownDetail = "\(active.kind.rawValue) closes in \(duration)\(venueSuffix(venues))"
        } else if let next {
            overall = .closed
            let duration = formatCountdown(seconds: Int(next.start.timeIntervalSince(now)))
            let venues = nextSessions.filter { $0.session.start == next.start && $0.session.kind == next.kind }
                .map(\.exchange)
            let names = venueNames(venues)
            countdownText = names.isEmpty ? "Opens in \(duration)" : "\(names) opens in \(duration)"
            countdownDetail = "\(next.kind.rawValue) opens in \(duration)\(venueSuffix(venues))"
        } else if coveredExchanges.isEmpty {
            overall = .unavailable
            countdownText = "Schedule unavailable"
            countdownDetail = countdownText
        } else {
            overall = .closed
            let venues = coveredExchanges.map(\.exchange)
            let names = venueNames(venues)
            countdownText = names.isEmpty ? "CLOSED" : "\(names) closed"
            countdownDetail = overall.label(regularOnly: regularOnly) + venueSuffix(venues)
        }

        let coverageNotes = coveredExchanges.isEmpty ? [] : exchanges.filter { $0.status == .unavailable }
            .map { "\($0.exchange.rawValue) schedule unavailable" }

        return MarketInfo(
            overall: overall, exchanges: exchanges, now: now, localTimezone: localTZ,
            showLocal: showLocal, countdownText: countdownText, countdownDetail: countdownDetail,
            accessibilityLabel: ([countdownDetail] + coverageNotes).joined(separator: ". "),
            activeRegularOpening: regularSessions.map { $0.session.start }.max(), nextSessionChange: nextSessionChange
        )
    }

    private static func venueNames(_ venues: [Exchange]) -> String {
        venues.count == Exchange.allCases.count ? "" : venues.map(\.countdownName).joined(separator: " + ")
    }

    private static func venueSuffix(_ venues: [Exchange]) -> String {
        venues.count == Exchange.allCases.count ? "" : " on " + venues.map(\.rawValue).joined(separator: ", ")
    }

    private static func findNextSession(
        for exchange: Exchange, after now: Date, regularOnly: Bool
    ) -> ExchangeCalendar.Session? {
        let calendar = ExchangeCalendar.eastern
        var day = calendar.startOfDay(for: now)
        while let sessions = ExchangeCalendar.sessions(for: exchange, on: day) {
            if let next = sessions.first(where: { $0.start > now && (!regularOnly || $0.kind == .regular) }) {
                return next
            }
            guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = tomorrow
        }
        return nil
    }

    private static func localDayLabel(for start: Date, relativeTo now: Date, in timeZone: TimeZone) -> String {
        var calendar = ExchangeCalendar.eastern
        calendar.timeZone = timeZone
        if calendar.isDate(start, inSameDayAs: now) { return "" }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now),
           calendar.isDate(start, inSameDayAs: tomorrow) {
            return "tomorrow"
        }

        let formatter = DateFormatter()
        formatter.locale = posix
        formatter.timeZone = timeZone
        formatter.dateFormat = "EEEE"
        return formatter.string(from: start)
    }

    static func formatCountdown(seconds: Int) -> String {
        if seconds < 60 { return "< 1m" }
        let minutes = seconds / 60
        let hours = minutes / 60
        let remainingMinutes = minutes % 60
        if hours > 0 { return remainingMinutes > 0 ? "\(hours)h \(remainingMinutes)m" : "\(hours)h" }
        return "\(minutes)m"
    }

    static func formatRange(
        from startDate: Date, to endDate: Date, relativeTo now: Date, in timeZone: TimeZone
    ) -> String {
        var calendar = ExchangeCalendar.eastern
        calendar.timeZone = timeZone
        let formatter = DateFormatter()
        formatter.locale = posix
        formatter.timeZone = timeZone
        formatter.dateFormat = calendar.isDate(startDate, inSameDayAs: now) ? "h:mm a" : "EEE h:mm a"
        let start = formatter.string(from: startDate)
        formatter.dateFormat = calendar.isDate(endDate, inSameDayAs: now) ? "h:mm a" : "EEE h:mm a"
        let end = formatter.string(from: endDate)
        return "\(start) – \(end)"
    }

    private static func formatTime(_ date: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = posix
        formatter.timeZone = timeZone
        formatter.dateFormat = "h:mm a zzz"
        return formatter.string(from: date)
    }
}
