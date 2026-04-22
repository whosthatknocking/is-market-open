import SwiftUI

@main
struct IsMarketOpenApp: App {
    @StateObject private var model = MarketStatusModel()

    var body: some Scene {
        MenuBarExtra {
            PopoverView()
                .environmentObject(model)
        } label: {
            Text(model.info.countdownText)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(model.info.overall.color)
        }
        .menuBarExtraStyle(.window)
    }
}
