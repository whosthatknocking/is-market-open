import SwiftUI

struct OptionsTimeline: TimelineSchedule {
    let product: OptionsProduct
    let expiration: Date?

    func entries(from startDate: Date, mode: Mode) -> AnySequence<Date> {
        AnySequence(sequence(first: startDate) { date in
            OptionsCalendar.snapshot(for: product, at: date, expiration: expiration).nextRefresh(after: date)
        })
    }
}

struct OptionsView: View {
    struct Selection {
        var product = OptionsProduct.aapl
        var usesExpiration = false
        var expiration = Date()
    }

    @Binding var selection: Selection
    let localTimezone: TimeZone

    var body: some View {
        let expiration = selection.usesExpiration ? selection.expiration : nil
        VStack(alignment: .leading, spacing: 10) {
            Picker("Cboe C1 product", selection: $selection.product) {
                ForEach(OptionsProduct.allCases) { product in
                    Text(product.title).tag(product)
                }
            }

            Toggle("Apply expiration cutoff", isOn: $selection.usesExpiration)
                .font(.system(size: 12))
            if selection.usesExpiration {
                DatePicker("Expiration (ET)", selection: $selection.expiration, displayedComponents: .date)
                    .environment(\.calendar, ExchangeCalendar.eastern)
                    .environment(\.timeZone, MarketStatusModel.etTZ)
            }

            TimelineView(OptionsTimeline(product: selection.product, expiration: expiration)) { context in
                let now = max(context.date, Date())
                let schedule = OptionsCalendar.snapshot(for: selection.product, at: now, expiration: expiration)
                scheduleView(schedule, now: now)
            }
        }
    }

    private func scheduleView(_ schedule: OptionsCalendar.Snapshot, now: Date) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            statusLine(for: schedule, now: now)
            if let cutoff = schedule.cutoff {
                let label = cutoff.holidayAdjusted ? "Holiday-adjusted cutoff" : "Scheduled last trade"
                Text("\(label) · \(formattedDate(cutoff.lastTrade, in: MarketStatusModel.etTZ))")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            if let next = schedule.next {
                Text("Next · \(next.kind.rawValue) · \(formattedDate(next.start, in: localTimezone))")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            if !schedule.sessions.isEmpty {
                Divider()
                sessionsGrid(schedule.sessions, now: now)
            }
        }
    }

    private func statusLine(for schedule: OptionsCalendar.Snapshot, now: Date) -> some View {
        let label: String
        let color: Color
        switch schedule.status {
        case .open(let kind):
            label = "\(kind.rawValue) trading open"
            color = kind == .regular ? .green : .yellow
        case .closed:
            label = "Closed"
            color = .red
        case .ended:
            label = "Trading ended for this expiration"
            color = .red
        case .unavailable:
            label = "Schedule unavailable"
            color = .secondary
        case .invalidExpiration:
            label = selection.product == .spx ? "Choose a standard monthly SPX expiration" : "Invalid expiration date for \(selection.product.rawValue)"
            color = .secondary
        case .expirationOutsideCoverage:
            label = "Expiration outside the bundled calendar"
            color = .secondary
        }

        return HStack(spacing: 7) {
            Circle()
                .fill(color)
                .frame(width: 9, height: 9)
                .accessibilityHidden(true)
            Text(label)
                .font(.system(size: 13, weight: .semibold))
            if let active = schedule.active {
                let time = MarketStatusModel.formatCountdown(seconds: Int(active.end.timeIntervalSince(now)))
                Text("Closes in \(time)")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func sessionsGrid(_ sessions: [OptionsCalendar.Session], now: Date) -> some View {
        let showLocal = sessions.contains { session in
            [session.start, session.end].contains { instant in
                localTimezone.secondsFromGMT(for: instant) != MarketStatusModel.etTZ.secondsFromGMT(for: instant)
            }
        }

        return Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
            GridRow {
                Text("Session")
                Text("Eastern · \(formattedDate(now, in: MarketStatusModel.etTZ, format: "MMM d"))")
                if showLocal { Text("Local") }
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)

            ForEach(sessions) { session in
                GridRow {
                    Text(session.kind.rawValue)
                    Text(range(for: session, relativeTo: now, in: MarketStatusModel.etTZ)).monospacedDigit()
                    if showLocal {
                        Text(range(for: session, relativeTo: now, in: localTimezone)).monospacedDigit()
                    }
                }
                .font(.system(size: 12, weight: session.isActive(at: now) ? .semibold : .regular))
            }
        }
    }

    private func range(for session: OptionsCalendar.Session, relativeTo now: Date, in zone: TimeZone) -> String {
        MarketStatusModel.formatRange(from: session.start, to: session.end, relativeTo: now, in: zone)
    }

    private func formattedDate(_ date: Date, in zone: TimeZone, format: String = "EEE, MMM d · h:mm a zzz") -> String {
        let formatter = DateFormatter()
        formatter.locale = MarketStatusModel.posix
        formatter.timeZone = zone
        formatter.dateFormat = format
        return formatter.string(from: date)
    }
}
