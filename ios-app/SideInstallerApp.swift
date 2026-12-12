import SwiftUI

@main
struct SideInstallerApp: App {
    // The one engine, handed to every screen through the environment.
    @State private var engine = Engine.shared
    // Held here so every screen redraws when the language setting changes.
    @StateObject private var localizer = Localizer.shared
    // The saved Apple IDs, shared by every screen that signs in.
    @StateObject private var accounts = AccountStore.shared

    init() {
        // A pairing code still up from a run that was killed means nothing now.
        PairingLiveActivity.shared.endLeftovers()
        PairingNotification.shared.reset()
        // So is an install's progress.
        InstallActivity.shared.endLeftovers()
        // iOS hands over the last crash's diagnostic now, for Report a problem.
        CrashDiagnostics.shared.start()
        // Drawn now so the first tap already has its sound.
        SoundEffects.prepare()
    }

    var body: some Scene {
        WindowGroup {
            DevModeView()
                .environment(engine)
                .environmentObject(localizer)
                .environmentObject(accounts)
                .toggleStyle(SoundingToggleStyle())
        }
    }
}
