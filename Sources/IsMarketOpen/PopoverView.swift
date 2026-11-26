import SwiftUI

struct PopoverView: View {
    @EnvironmentObject var model: MarketStatusModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(formattedNow)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            if model.info.exchanges.contains(where: { !$0.sessions.isEmpty }) {
                Text("Eastern schedule for \(model.info.easternScheduleDate)")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            ForEach(model.info.exchanges) { exchange in
                Divider()
                exchangeSection(exchange)
            }

            Divider()
            HStack {
                Picker("Trading sessions", selection: $model.regularOnly) {
                    Text("All sessions").tag(false)
                    Text("Regular only").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 200)
                Spacer()
                Button("Quit IsMarketOpen") { NSApplication.shared.terminate(nil) }
                    .buttonStyle(.plain)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
    }

    private func exchangeSection(_ exchange: ExchangeInfo) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Circle()
                    .fill(exchange.status.color)
                    .frame(width: 9, height: 9)
                    .accessibilityHidden(true)
                Text(exchange.exchange.rawValue)
                    .font(.system(size: 13, weight: .semibold))
                Text(exchange.status.label(regularOnly: model.regularOnly))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)

            if !exchange.sessions.isEmpty {
                sessionsGrid(exchange.sessions)
            }
            if let next = exchange.nextSession {
                let parts = [next.kind.rawValue, next.dayLabel, next.localTime]
                    .filter { !$0.isEmpty }
                    .joined(separator: " · ")
                Text("Next · \(parts)")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var formattedNow: String {
        let formatter = DateFormatter()
        formatter.locale = MarketStatusModel.posix
        formatter.timeZone = model.info.localTimezone
        formatter.dateFormat = "EEEE, MMMM d, yyyy · h:mm a zzz"
        return formatter.string(from: model.info.now)
    }

    private func sessionsGrid(_ sessions: [SessionInfo]) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
            GridRow {
                Text("Session")
                Text("Eastern")
                Text("Pacific")
                if model.info.showLocal { Text("Local") }
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)

            ForEach(sessions) { session in
                GridRow {
                    Text(session.kind.rawValue)
                    Text(session.etRange).monospacedDigit()
                    Text(session.ptRange).monospacedDigit()
                    if let localRange = session.localRange {
                        Text(localRange).monospacedDigit()
                    }
                }
                .font(.system(size: 12, weight: session.isActive ? .semibold : .regular))
            }
        }
    }
}
