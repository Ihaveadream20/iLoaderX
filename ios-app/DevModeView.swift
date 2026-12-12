import SwiftUI

/// The only screen of Xalo. Dark grey, name top right.
struct DevModeView: View {
    @State private var engine = Engine.shared
    @State private var busy = false
    @State private var note: String?
    @State private var noteFailed = false
    @State private var confirm = false
    @State private var askedNetwork = false

    private let background = Color(red: 0.11, green: 0.11, blue: 0.12)
    private let card = Color(red: 0.17, green: 0.17, blue: 0.18)
    private let muted = Color(red: 0.62, green: 0.62, blue: 0.65)

    var body: some View {
        ZStack {
            background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    header
                    if let pin = engine.pairingPIN {
                        pinCard(pin)
                    }
                    infoCard
                    pairingCard
                    developerCard
                    if busy {
                        HStack(spacing: 8) {
                            ProgressView().tint(.white)
                            Text("Please wait …").foregroundStyle(muted)
                        }
                        .padding(.top, 4)
                    } else if let note {
                        Text(note)
                            .font(.callout)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(noteFailed ? Color.red : muted)
                            .padding(.horizontal, 8)
                    }
                }
                .padding(20)
            }
        }
        .preferredColorScheme(.dark)
        .task {
            // Asks for Local Network access as soon as the screen appears, so
            // the app is listed under Privacy & Security and Developer Mode can show.
            guard !askedNetwork else { return }
            askedNetwork = true
            _ = await LocalNetworkAuthorization().request()
        }
        .alert("Enable Developer Mode?", isPresented: $confirm) {
            Button("Enable and Restart", role: .destructive) { run(.enable) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This iPhone restarts right away. After unlocking it, tap \"Enable\" in the prompt. Only works without a passcode.")
        }
    }

    // Name top right, large and bold.
    private var header: some View {
        HStack {
            Spacer()
            Text("Xalo")
                .font(.system(size: 40, weight: .black, design: .rounded))
                .foregroundStyle(.white)
        }
        .padding(.top, 8)
    }

    /// The code Settings asks for while the iPhone pairs with the app.
    private func pinCard(_ pin: String) -> some View {
        VStack(spacing: 10) {
            Text("Pairing code")
                .font(.headline)
                .foregroundStyle(.white)
            Text(pin)
                .font(.system(size: 44, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
                .textSelection(.enabled)
            Text("Enter this code in Settings.")
                .font(.footnote)
                .foregroundStyle(muted)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Before you start")
                .font(.headline)
                .foregroundStyle(.white)
            Text("Connect to Wi-Fi, not mobile data. Then turn on a loopback VPN, for example WireGuard with the Loopback configuration or LocalDevVPN.")
                .font(.callout)
                .foregroundStyle(muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var pairingCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Pairing File").font(.headline).foregroundStyle(.white)
                Spacer()
                Text(engine.hasPairingFile ? "present" : "missing")
                    .font(.subheadline)
                    .foregroundStyle(engine.hasPairingFile ? Color.green : muted)
            }
            if Engine.deviceCanSelfPair {
                button("Generate Pairing File", "key") { generatePairing() }
                Text("Settings › Privacy & Security › Developer Mode will open. Tap \"Pair with Xalo\" there and enter the code shown above.")
                    .font(.footnote)
                    .foregroundStyle(muted)
            } else {
                Text("This iPhone can't generate its own pairing file (it needs iOS 27). Import a file made on a computer instead.")
                    .font(.footnote)
                    .foregroundStyle(muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var developerCard: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Developer Mode").font(.headline).foregroundStyle(.white)
                Spacer()
            }
            button("Show in Settings", "eye") { showInSettings() }
            button("Enable Developer Mode", "hammer") { confirm = true }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    /// A full-width grey button.
    private func button(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(Color(red: 0.26, green: 0.26, blue: 0.28),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(busy || engine.isRunning)
        .opacity(busy || engine.isRunning ? 0.5 : 1)
    }

    private func generatePairing() {
        guard !busy else { return }
        busy = true
        note = nil
        Task {
            do {
                let path = try await PairingController.shared.startAndWait()
                engine.pairingFilePath = path
                note = "Pairing file is ready. You can now use the Developer Mode buttons."
                noteFailed = false
            } catch {
                note = (error as? LocalizedError)?.errorDescription ?? String(describing: error)
                noteFailed = true
            }
            busy = false
        }
    }

    /// Starts only the local pairing host, without the tunnel call. Tests
    /// whether Settings shows Developer Mode once the host is advertised.
    private func showInSettings() {
        guard !busy else { return }
        busy = true
        note = nil
        Task {
            do {
                let path = try await PairingController.shared.startAndWait()
                engine.pairingFilePath = path
                note = "Pairing host ran. Check Settings › Privacy & Security for Developer Mode."
                noteFailed = false
            } catch {
                note = (error as? LocalizedError)?.errorDescription ?? String(describing: error)
                noteFailed = true
            }
            busy = false
        }
    }

    private func run(_ request: DeviceConnection.DeveloperModeRequest) {
        guard !busy else { return }
        busy = true
        note = nil
        Task {
            do {
                let outcome = try await MobileDataMode.shared.run(.developerMode) {
                    try await engine.requestDeveloperMode(request)
                }
                switch outcome {
                case .alreadyOn:
                    note = "Developer Mode is already on."
                case .revealed:
                    note = "Developer Mode now shows under Settings › Privacy & Security, near the bottom."
                case .enabling:
                    note = "The iPhone restarts now. After unlocking it, tap \"Enable\"."
                }
                noteFailed = false
            } catch is CancellationError {
                note = nil
            } catch {
                note = (error as? LocalizedError)?.errorDescription ?? String(describing: error)
                noteFailed = true
            }
            busy = false
        }
    }
}
