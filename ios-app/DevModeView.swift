import SwiftUI

/// Der einzige Bildschirm von Xalo: Loopback-Status und Developer Mode.
/// Nutzt dieselben Aufrufe wie SettingsView.developerModeSection.
struct DevModeView: View {
    @State private var engine = Engine.shared
    @State private var busy = false
    @State private var note: String?
    @State private var noteFailed = false
    @State private var confirm = false

    var body: some View {
        NavigationStack {
            List {
                Section("Loopback") {
                    LabeledContent("Status", value: engine.vpnConnected ? "an" : "aus")
                    Text("Schalte Loopback in WireGuard ein und verbinde dich mit WLAN (nicht Mobilfunk).")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Developer Mode") {
                    Button {
                        run(.reveal)
                    } label: {
                        Label("In den Einstellungen anzeigen", systemImage: "eye")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 56)
                    }
                    .disabled(busy || engine.isRunning)

                    Button {
                        confirm = true
                    } label: {
                        Label("Developer Mode einschalten", systemImage: "hammer")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 56)
                    }
                    .disabled(busy || engine.isRunning)

                    if busy {
                        HStack { ProgressView(); Text("Frage das iPhone …").foregroundStyle(.secondary) }
                    } else if let note {
                        Text(note)
                            .font(.callout)
                            .foregroundStyle(noteFailed ? .red : .secondary)
                    }
                }
            }
            .navigationTitle("Xalo")
            .alert("Developer Mode einschalten?", isPresented: $confirm) {
                Button("Einschalten und neu starten", role: .destructive) { run(.enable) }
                Button("Abbrechen", role: .cancel) {}
            } message: {
                Text("Das iPhone startet sofort neu. Nach dem Entsperren tippe im Dialog auf „Einschalten“. Geht nur ohne Code-Sperre.")
            }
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
                    note = "Developer Mode ist schon an."
                case .revealed:
                    note = "Developer Mode steht jetzt unter Einstellungen › Datenschutz & Sicherheit, ganz unten."
                case .enabling:
                    note = "Das iPhone startet jetzt neu. Nach dem Entsperren „Einschalten“ tippen."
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
