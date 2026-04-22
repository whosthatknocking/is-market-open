import Foundation
import SwiftUI

// MARK: - Session definitions (all times in U.S. Eastern)

struct SessionDefinition {
    let id: Int
    let name: String
    let startHour: Int
    let startMinute: Int
    let endHour: Int
    let endMinute: Int
}

let kSessions: [SessionDefinition] = [
    SessionDefinition(id: 0, name: "Pre-Market",  startHour: 4,  startMinute: 0,  endHour: 9,  endMinute: 30),
    SessionDefinition(id: 1, name: "Regular",     startHour: 9,  startMinute: 30, endHour: 16, endMinute: 0),
    SessionDefinition(id: 2, name: "After-Hours", startHour: 16, startMinute: 0,  endHour: 20, endMinute: 0),
]

// MARK: - Status types

enum OverallStatus {
    case preMarket, regular, afterHours, closed

    var color: Color {
        switch self {
        case .regular:                return .green
        case .preMarket, .afterHours: return .yellow
        case .closed:                 return .red
        }
    }

    var headline: String {
        switch self {
        case .regular:    return "NYSE & Nasdaq are open."
        case .preMarket:  return "NYSE & Nasdaq pre-market is active."
        case .afterHours: return "NYSE & Nasdaq after-hours is active."
        case .closed:     return "NYSE & Nasdaq are closed."
        }
    }
}

struct SessionInfo: Identifiable {
    let id: Int
    let name: String
    let isActive: Bool
    let etRange: String
    let ptRange: String
    let localRange: String?
}

struct NextSession {
    let name: String
    let startsAt: Date
    let etTime: String
    let localTime: String
    // "" = today, "tomorrow", or weekday name e.g. "Monday"
    let dayLabel: String
}

struct MarketInfo {
    let overall: OverallStatus
    let sessions: [SessionInfo]
    let now: Date
    let localTimezone: TimeZone
    // Status bar label: "2h 15m" / "47m" when open; "opens in 3h 45m" when closed
    let countdownText: String
    let nextSession: NextSession?
}

// MARK: - Model

class MarketStatusModel: ObservableObject {
    @Published var info: MarketInfo
    @Published var regularOnly: Bool {
        didSet {
            UserDefaults.standard.set(regularOnly, forKey: "regularOnly")
            info = Self.compute(regularOnly: regularOnly)
        }
    }

    static let etTZ    = TimeZone(identifier: "America/New_York")!
    static let ptTZ    = TimeZone(identifier: "America/Los_Angeles")!
    static let posix   = Locale(identifier: "en_US_POSIX")

    private var timer: Timer?

    init() {
        let savedRegularOnly = UserDefaults.standard.bool(forKey: "regularOnly")
        regularOnly = savedRegularOnly
        info = Self.compute(regularOnly: savedRegularOnly)
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            DispatchQueue.main.async { self.info = Self.compute(regularOnly: self.regularOnly) }
        }
    }

    deinit { timer?.invalidate() }

    func refresh() { info = Self.compute(regularOnly: regularOnly) }

    static func compute(regularOnly: Bool = false) -> MarketInfo {
        let now = Date()
        let localTZ = TimeZone.current

        var etCal = Calendar(identifier: .gregorian)
        etCal.timeZone = etTZ

        let weekday = etCal.component(.weekday, from: now)
        let isWeekend = (weekday == 1 || weekday == 7)

        var sessions: [SessionInfo] = []
        var overall: OverallStatus = .closed
        var activeSessionEnd: Date? = nil

        let dayComps = etCal.dateComponents([.year, .month, .day], from: now)

        for s in kSessions {
            var sc = dayComps; sc.hour = s.startHour; sc.minute = s.startMinute; sc.second = 0
            var ec = dayComps; ec.hour = s.endHour;   ec.minute = s.endMinute;   ec.second = 0

            let start = etCal.date(from: sc)!
            let end   = etCal.date(from: ec)!
            let isActive = !isWeekend && now >= start && now < end

            if isActive && overall == .closed && (!regularOnly || s.id == 1) {
                switch s.id {
                case 0: overall = .preMarket
                case 1: overall = .regular
                case 2: overall = .afterHours
                default: break
                }
                activeSessionEnd = end
            }

            let etOff    = etTZ.secondsFromGMT(for: now)
            let ptOff    = ptTZ.secondsFromGMT(for: now)
            let localOff = localTZ.secondsFromGMT(for: now)
            let localRange: String? = (localOff == etOff || localOff == ptOff)
                ? nil
                : formatRange(start: start, end: end, in: localTZ)

            sessions.append(SessionInfo(
                id: s.id, name: s.name, isActive: isActive,
                etRange: formatRange(start: start, end: end, in: etTZ),
                ptRange: formatRange(start: start, end: end, in: ptTZ),
                localRange: localRange
            ))
        }

        let nextSession = findNextSession(after: now, etCal: etCal, localTZ: localTZ, regularOnly: regularOnly)

        let countdownText: String
        if let end = activeSessionEnd {
            countdownText = formatCountdown(seconds: max(0, Int(end.timeIntervalSince(now))))
        } else if let next = nextSession {
            countdownText = "Opens in \(formatCountdown(seconds: max(0, Int(next.startsAt.timeIntervalSince(now)))))"
        } else {
            countdownText = "CLOSED"
        }

        return MarketInfo(
            overall: overall, sessions: sessions, now: now,
            localTimezone: localTZ, countdownText: countdownText, nextSession: nextSession
        )
    }

    // Walk forward in ET days until we find a session starting after `now`.
    private static func findNextSession(after now: Date, etCal: Calendar, localTZ: TimeZone, regularOnly: Bool) -> NextSession? {
        let sessionsToSearch = regularOnly ? kSessions.filter { $0.id == 1 } : kSessions
        var searchDate = now
        for _ in 0..<10 {
            let weekday = etCal.component(.weekday, from: searchDate)
            if weekday != 1 && weekday != 7 {
                let dayComps = etCal.dateComponents([.year, .month, .day], from: searchDate)
                for s in sessionsToSearch {
                    var sc = dayComps; sc.hour = s.startHour; sc.minute = s.startMinute; sc.second = 0
                    let start = etCal.date(from: sc)!
                    if start > now {
                        let dayLabel: String
                        if etCal.isDateInToday(start) {
                            dayLabel = ""
                        } else if etCal.isDateInTomorrow(start) {
                            dayLabel = "tomorrow"
                        } else {
                            let fmt = DateFormatter()
                            fmt.locale = posix
                            fmt.timeZone = etTZ
                            fmt.dateFormat = "EEEE"
                            dayLabel = fmt.string(from: start)
                        }
                        return NextSession(
                            name: s.name, startsAt: start,
                            etTime: formatTime(date: start, in: etTZ),
                            localTime: formatTime(date: start, in: localTZ),
                            dayLabel: dayLabel
                        )
                    }
                }
            }
            guard let next = etCal.date(byAdding: .day, value: 1, to: searchDate) else { break }
            let dc = etCal.dateComponents([.year, .month, .day], from: next)
            searchDate = etCal.date(from: dc)!
        }
        return nil
    }

    static func formatCountdown(seconds: Int) -> String {
        if seconds < 60 { return "< 1m" }
        let mins = seconds / 60
        let h = mins / 60, m = mins % 60
        if h > 0 { return m > 0 ? "\(h)h \(m)m" : "\(h)h" }
        return "\(mins)m"
    }

    static func formatRange(start: Date, end: Date, in tz: TimeZone) -> String {
        let fmt = DateFormatter()
        fmt.locale = posix; fmt.timeZone = tz; fmt.dateFormat = "h:mm a"
        return "\(fmt.string(from: start)) – \(fmt.string(from: end))"
    }

    static func formatTime(date: Date, in tz: TimeZone) -> String {
        let fmt = DateFormatter()
        fmt.locale = posix; fmt.timeZone = tz; fmt.dateFormat = "h:mm a zzz"
        return fmt.string(from: date)
    }
}
