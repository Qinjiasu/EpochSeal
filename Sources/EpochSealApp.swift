import SwiftUI

@main
struct EpochSealApp: App {
    @StateObject private var store = CapsuleStore()
    @StateObject private var storeManager = StoreManager.shared
    @StateObject private var clock = NetworkClock.shared
    @StateObject private var notifier = SealNotifier.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(storeManager)
                .environmentObject(clock)
                .environmentObject(notifier)
                .tint(Theme.wax)
                .preferredColorScheme(nil)
        }
    }
}
