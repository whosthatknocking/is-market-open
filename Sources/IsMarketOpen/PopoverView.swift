import SwiftUI

struct PopoverView: View {
    @EnvironmentObject var model: MarketStatusModel

    private var showLocal: Bool {
        model.info.sessions.contains { $0.localRange != nil }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerSection
                .padding(.bottom, 14)
            Divider()
                .padding(.bottom, 11)
            sessionTable
            Divider()
                .padding(.top, 11)
                .padding(.bottom, 8)
            HStack {
                Picker("", selection: $model.regularOnly) {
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
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .onAppear { model.refresh() }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 7) {
                Circle()
                    .fill(model.info.overall.color)
                    .frame(width: 9, height: 9)
                Text(model.info.overall.headline)
                    .font(.system(size: 13, weight: .semibold))
            }

            Text(formattedNow)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .padding(.leading, 16)

            if let next = model.info.nextSession {
                let parts = [next.name, next.dayLabel, next.localTime]
                    .filter { !$0.isEmpty }
                    .joined(separator: " · ")
                HStack(spacing: 5) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 10))
                    Text("Next: \(parts)")
                        .font(.system(size: 12))
                }
                .foregroundStyle(.secondary)
                .padding(.leading, 16)
                .padding(.top, 2)
            }
        }
    }

    private var formattedNow: String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.timeZone = model.info.localTimezone
        fmt.dateFormat = "EEEE, MMMM d, yyyy · h:mm a zzz"
        return fmt.string(from: model.info.now)
    }

    // MARK: - Sessions table (Grid keeps columns aligned without fixed pixel widths)

    @ViewBuilder
    private var sessionTable: some View {
        if showLocal {
            sessionsGrid(showLocal: true)
        } else {
            sessionsGrid(showLocal: false)
        }
    }

    private var localAbbrev: String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.timeZone = model.info.localTimezone
        fmt.dateFormat = "zzz"
        return fmt.string(from: model.info.now)
    }

    private func sessionsGrid(showLocal: Bool) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
            // Column headers
            GridRow {
                Text("").frame(width: 8)   // dot column
                Text("Session")
                Text("Eastern")
                Text("Pacific")
                if showLocal { Text(localAbbrev) }
            }
            .font(.system(size: 11))
            .foregroundStyle(.tertiary)

            Divider()
                .gridCellUnsizedAxes(.horizontal)

            ForEach(model.info.sessions) { s in
                GridRow {
                    Circle()
                        .fill(dotColor(for: s))
                        .frame(width: 7, height: 7)
                    Text(s.name)
                        .font(.system(size: 13, weight: s.isActive ? .semibold : .regular))
                    Text(s.etRange)
                        .font(.system(size: 13, weight: s.isActive ? .semibold : .regular, design: .monospaced))
                    Text(s.ptRange)
                        .font(.system(size: 13, weight: s.isActive ? .semibold : .regular, design: .monospaced))
                    if showLocal {
                        Text(s.localRange ?? "")
                            .font(.system(size: 13, weight: s.isActive ? .semibold : .regular, design: .monospaced))
                    }
                }
            }
        }
    }

    private func dotColor(for s: SessionInfo) -> Color {
        s.isActive ? model.info.overall.color : Color.secondary.opacity(0.25)
    }
}
