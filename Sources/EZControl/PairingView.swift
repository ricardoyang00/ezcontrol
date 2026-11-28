import AppKit
import EZControlCore
import SwiftUI

struct PairingView: View {
    @ObservedObject var state: AppState
    @State private var showingSettings = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 14) {
            if showingSettings {
                SettingsView(state: state) { showingSettings = false }
            } else {
                header
                UpdateBanner(updater: state.updater)
                if state.enabled { onContent } else { offContent }
                if let error = state.error {
                    Text(error).font(.callout).foregroundStyle(.red).multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack {
                Button { showingSettings.toggle() } label: {
                    Label("Settings", systemImage: "gearshape")
                }
                .glassButton()
                .disabled(showingSettings)
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }.glassButton()
            }
        }
        .padding(18)
        .frame(width: 304)
        .background(NeonBackdrop())
        .tint(Theme.accent(scheme))
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(nsImage: state.logo ?? NSApp.applicationIconImage).resizable().frame(width: 34, height: 34)
                .shadow(color: Theme.periwinkle.opacity(0.6), radius: 8)
            VStack(alignment: .leading, spacing: 1) {
                Text("EZControl").font(.system(.headline, design: .rounded).weight(.bold))
                Text(state.enabled ? "Control is on" : "Control is off")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(state.enabled ? Theme.accent(scheme) : Color.primary.opacity(0.45))
            }
            Spacer()
            Toggle("", isOn: Binding(get: { state.enabled }, set: { state.setEnabled($0) }))
                .toggleStyle(.switch).labelsHidden().tint(Theme.accent(scheme))
                .shadow(color: state.enabled ? Theme.periwinkle.opacity(0.8) : .clear, radius: 8)
                .help(state.enabled ? "Turn control off" : "Turn control on")
        }
    }

    @ViewBuilder private var onContent: some View {
        if !state.accessibilityTrusted {
            VStack(alignment: .leading, spacing: 6) {
                Label("Accessibility access needed", systemImage: "exclamationmark.triangle.fill")
                    .font(.callout.weight(.semibold)).foregroundStyle(.orange)
                Text("Allow EZControl in Privacy & Security › Accessibility so it can move the pointer.")
                    .font(.caption).foregroundStyle(Color.primary.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)
                Button("Open Settings") { state.openAccessibilitySettings() }.controlSize(.small).glassButton()
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard()
        }

        VStack(spacing: 12) {
            VStack(spacing: 2) {
                Text(formatCode(state.code))
                    .font(.system(size: 42, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(Theme.codeGradient(scheme))
                    .shadow(color: Theme.periwinkle.opacity(0.55), radius: 10)
                    .textSelection(.enabled)
                Text("PAIRING CODE").font(.caption2.weight(.semibold)).tracking(1.2).foregroundStyle(Color.primary.opacity(0.45))
            }

            if let url = state.url {
                if let qr = QRCode.image(for: url, size: 150, color: Palette.royal) {
                    Image(nsImage: qr).interpolation(.none).resizable().frame(width: 150, height: 150)
                        .padding(10)
                        .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: Theme.royal.opacity(0.18), radius: 14, y: 6)
                }
                HStack(spacing: 6) {
                    Text(url).font(.system(.callout, design: .monospaced)).textSelection(.enabled)
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(url, forType: .string)
                    } label: { Image(systemName: "doc.on.doc").foregroundStyle(Theme.accent(scheme)) }
                    .buttonStyle(.borderless).help("Copy URL")
                }
                Text("Scan or open this on a phone on the same Wi‑Fi, then enter the code.")
                    .font(.caption).foregroundStyle(Color.primary.opacity(0.5)).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("No Wi‑Fi or Ethernet connection found.").font(.callout).foregroundStyle(.orange)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: 20)

        HStack(spacing: 6) {
            Circle().fill(state.clients > 0 ? Theme.accent(scheme) : Color.primary.opacity(0.2)).frame(width: 8, height: 8)
                .shadow(color: state.clients > 0 ? Theme.periwinkle : .clear, radius: 5)
            Text(state.clients == 0 ? "No devices connected"
                 : state.clients == 1 ? "1 device connected" : "\(state.clients) devices connected")
                .font(.caption).foregroundStyle(Color.primary.opacity(0.55))
        }
    }

    private var offContent: some View {
        VStack(spacing: 8) {
            Image(systemName: "iphone.radiowaves.left.and.right")
                .font(.system(size: 30)).foregroundStyle(Theme.gradient)
                .shadow(color: Theme.periwinkle.opacity(0.6), radius: 8)
            Text("Flip the switch to control this Mac from your phone's browser.")
                .font(.callout).foregroundStyle(Color.primary.opacity(0.6)).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: 20)
    }
}

/// Shown when a background check found a newer version.
private struct UpdateBanner: View {
    @ObservedObject var updater: Updater
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if let version = updater.availableVersion {
            HStack(spacing: 8) {
                Image(systemName: "arrow.down.circle.fill").foregroundStyle(Theme.accent(scheme))
                Text("EZControl \(version) is available").font(.callout.weight(.medium))
                Spacer()
                Button("Update") { updater.checkForUpdates() }.controlSize(.small).glassButton(prominent: true)
            }
            .padding(10)
            .glassCard(cornerRadius: 12)
        }
    }
}
