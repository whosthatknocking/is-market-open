import SwiftUI

@main
struct IsMarketOpenApp: App {
    @StateObject private var model = MarketStatusModel()

    var body: some Scene {
        MenuBarExtra {
            PopoverView()
                .environmentObject(model)
        } label: {
            HStack(spacing: 4) {
                Circle()
                    .fill(model.info.overall.color)
                    .frame(width: 7, height: 7)
                Text(model.info.countdownText)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
            }
        }
        .menuBarExtraStyle(.window)
    }
}
