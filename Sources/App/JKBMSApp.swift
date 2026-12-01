import SwiftUI

@main
struct JKBMSApp: App {
    @StateObject private var bms = BMSService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(bms)
                .preferredColorScheme(.dark)
        }
    }
}
