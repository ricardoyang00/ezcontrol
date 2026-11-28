import EZControlCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var state: AppState
    var onBack: () -> Void
    @State private var portText = ""
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Button(action: onBack) { Label("Back", systemImage: "chevron.left") }
                    .buttonStyle(.borderless)
                Spacer()
                Text("Settings").font(.headline)
                Spacer()
                Label("Back", systemImage: "chevron.left").hidden() // balances the title
            }

            group("Appearance") {
                themePicker("Theme", selection: $state.appearance)
                themePicker("Logo", selection: $state.logoStyle)
                Text("System follows macOS Light/Dark mode. Phones on “System” follow their own setting.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            group("General") {
                Toggle("Open at login", isOn: Binding(get: { state.launchAtLogin }, set: { state.setLaunchAtLogin($0) }))
                Toggle("Turn on when EZControl opens", isOn: $state.enableAtLaunch)
            }

            group("Pairing") {
                Toggle("Keep the same code", isOn: $state.keepSameCode)
                Text(state.keepSameCode ? "Phones can reconnect without typing a new code."
                                        : "A new code is made every time you turn control on.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if state.keepSameCode {
                    Button("Generate New Code") { state.newPairingCode() }.controlSize(.small).glassButton()
                }
            }

            group("Trackpad") {
                Text("Gestures work like your Mac’s trackpad and follow its settings, including three-finger drag.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Open Trackpad Settings…") { state.openTrackpadSettings() }.controlSize(.small).glassButton()
                Toggle("Reverse scroll direction", isOn: $state.reverseScroll)
            }

            group("Updates") {
                UpdateSettings(updater: state.updater)
            }

            group("Network") {
                HStack {
                    Text("Port")
                    Spacer()
                    TextField("8765", text: $portText)
                        .frame(width: 70).multilineTextAlignment(.trailing)
                        .onSubmit { state.setPort(Int(portText) ?? 0); portText = String(state.port) }
                }
                Text("Press Return to apply. Default is 8765.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            if let error = state.settingsError {
                Text(error).font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
            }
        }
        .toggleStyle(.switch)
        .controlSize(.small)
        .tint(Theme.accent(scheme))
        .onAppear { portText = String(state.port) }
    }

    private func themePicker(_ title: String, selection: Binding<ThemeChoice>) -> some View {
        HStack {
            Text(title)
            Spacer()
            Picker(title, selection: selection) {
                Text("System").tag(ThemeChoice.system)
                Text("Light").tag(ThemeChoice.light)
                Text("Dark").tag(ThemeChoice.dark)
            }
            .pickerStyle(.segmented).labelsHidden().frame(width: 170)
        }
    }

    private func group<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased()).font(.caption2.weight(.semibold)).tracking(1.1).foregroundStyle(Theme.accent(scheme).opacity(0.85))
            VStack(alignment: .leading, spacing: 8, content: content)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard(cornerRadius: 12)
        }
    }
}

private struct UpdateSettings: View {
    @ObservedObject var updater: Updater

    var body: some View {
        Toggle("Check for updates automatically", isOn: $updater.automaticallyChecks)
        Toggle("Download and install automatically", isOn: $updater.automaticallyInstalls)
            .disabled(!updater.automaticallyChecks)
        HStack {
            Text("Version \(updater.currentVersion)").font(.caption).foregroundStyle(.secondary)
            Spacer()
            Button("Check for Updates…") { updater.checkForUpdates() }.controlSize(.small).glassButton()
        }
    }
}
