import EZControlCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var state: AppState
    var onBack: () -> Void
    @State private var portText = ""
    @State private var tab = Tab.general
    @Environment(\.colorScheme) private var scheme

    enum Tab: String, CaseIterable, Identifiable {
        case general = "General", appearance = "Appearance", controls = "Controls", updates = "Updates"
        var id: Self { self }
        var symbol: String {
            switch self {
            case .general: "gearshape"
            case .appearance: "paintpalette"
            case .controls: "hand.point.up.left"
            case .updates: "arrow.triangle.2.circlepath"
            }
        }
    }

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

            tabBar

            Group {
                switch tab {
                case .general: general
                case .appearance: appearance
                case .controls: controls
                case .updates: updates
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)

            if let error = state.settingsError {
                Text(error).font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
            }
        }
        .toggleStyle(.switch)
        .controlSize(.small)
        .tint(Theme.accent(scheme))
        .onAppear { portText = String(state.port) }
    }

    /// Icon tabs, like the toolbar of a macOS Settings window.
    private var tabBar: some View {
        HStack(spacing: 4) {
            ForEach(Tab.allCases) { t in
                let selected = t == tab
                Button { tab = t } label: {
                    VStack(spacing: 3) {
                        Image(systemName: t.symbol).font(.system(size: 15, weight: .medium)).frame(height: 18)
                        Text(t.rawValue).font(.caption2.weight(selected ? .semibold : .regular))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .foregroundStyle(selected ? Theme.accent(scheme) : Color.secondary)
                    .background(RoundedRectangle(cornerRadius: 9).fill(selected ? Theme.accent(scheme).opacity(0.14) : .clear))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(4)
        .glassCard(cornerRadius: 12)
    }

    // MARK: - Pages

    @ViewBuilder private var general: some View {
        group("Startup") {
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
    }

    @ViewBuilder private var appearance: some View {
        group("Appearance") {
            themePicker("Theme", selection: $state.appearance)
            themePicker("Logo", selection: $state.logoStyle)
            Text("System follows macOS Light/Dark mode. Phones on “System” follow their own setting.")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private var controls: some View {
        group("Trackpad") {
            Text("Gestures work like your Mac’s trackpad and follow its settings, including three-finger drag.")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Open Trackpad Settings…") { state.openTrackpadSettings() }.controlSize(.small).glassButton()
            Toggle("Reverse scroll direction", isOn: $state.reverseScroll)
        }

        group("Laser Pointer") {
            LaserColorPicker(color: $state.laserColor)
            Text("Used for the dot on your Mac and on the phone.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private var updates: some View {
        group("Updates") {
            UpdateSettings(updater: state.updater)
        }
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

/// Preset swatches plus a hex code field for any other color.
private struct LaserColorPicker: View {
    @Binding var color: LaserColor
    @State private var hexText = ""
    @State private var invalid = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                ForEach(LaserColor.presets, id: \.color.hex) { preset in
                    Button { color = preset.color } label: { swatch(preset.color, selected: preset.color == color) }
                        .buttonStyle(.plain)
                        .help(preset.name)
                        .accessibilityLabel(preset.name)
                }
            }
            HStack(spacing: 8) {
                Text("Custom")
                Spacer()
                Circle().fill(Color(cgColor: (LaserColor(hex: hexText) ?? color).cgColor()))
                    .frame(width: 14, height: 14)
                TextField("#ff3b30", text: $hexText)
                    .font(.body.monospaced())
                    .frame(width: 82)
                    .multilineTextAlignment(.trailing)
                    .onSubmit(apply)
                    .onChange(of: hexText) { _ in invalid = false }
            }
            Text(invalid ? "Enter a 6-digit hex code, like #ff3b30." : "Type a hex code and press Return.")
                .font(.caption).foregroundStyle(invalid ? Color.red : Color.secondary)
        }
        .padding(.vertical, 2)
        .onAppear { hexText = color.hex }
        .onChange(of: color) { new in hexText = new.hex }
    }

    private func apply() {
        let text = hexText.trimmingCharacters(in: .whitespaces)
        guard let new = LaserColor(hex: text) else { invalid = true; return }
        color = new
        hexText = new.hex
    }

    private func swatch(_ c: LaserColor, selected: Bool) -> some View {
        Circle()
            .fill(Color(cgColor: c.cgColor()))
            .frame(width: 20, height: 20)
            .overlay(Circle().strokeBorder(.white.opacity(0.9), lineWidth: 2).padding(-1).opacity(selected ? 1 : 0))
            .overlay(Circle().strokeBorder(Color(cgColor: c.cgColor()), lineWidth: 1.5).padding(-4).opacity(selected ? 1 : 0))
            .contentShape(Circle())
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
