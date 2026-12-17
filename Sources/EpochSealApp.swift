import SwiftUI

@main
struct EpochSealApp: App {
    @StateObject private var store = CapsuleStore()
    @StateObject private var storeManager = StoreManager.shared
    @StateObject private var clock = NetworkClock.shared
    @StateObject private var notifier = SealNotifier.shared
    @StateObject private var appearance = AppearanceStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(storeManager)
                .environmentObject(clock)
                .environmentObject(notifier)
                .environmentObject(appearance)
                .tint(Theme.wax)
                .preferredColorScheme(appearance.colorScheme)
        }
    }
}
