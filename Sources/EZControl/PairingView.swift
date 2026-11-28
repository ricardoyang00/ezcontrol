import AppKit
import EZControlCore
import SwiftUI

struct PairingView: View {
    @ObservedObject var state: AppState
    @State private var showingSettings = false

    var body: some View {
        VStack(spacing: 14) {
            if showingSettings {
                SettingsView(state: state) { showingSettings = false }
            } else {
                header
                if state.enabled { onContent } else { offContent }
                if let error = state.error {
                    Text(error).font(.callout).foregroundStyle(.red).multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Divider()
            HStack {
                Button { showingSettings.toggle() } label: {
                    Label("Settings", systemImage: "gearshape")
                }
                .disabled(showingSettings)
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
        }
        .padding(18)
        .frame(width: 300)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text("EZControl").font(.headline)
                Text(state.enabled ? "Control is on" : "Control is off")
                    .font(.caption).foregroundStyle(state.enabled ? .green : .secondary)
            }
            Spacer()
            Toggle("", isOn: Binding(get: { state.enabled }, set: { state.setEnabled($0) }))
                .toggleStyle(.switch).labelsHidden().tint(.green)
                .help(state.enabled ? "Turn control off" : "Turn control on")
        }
    }

    @ViewBuilder private var onContent: some View {
        if !state.accessibilityTrusted {
            VStack(alignment: .leading, spacing: 6) {
                Label("Accessibility access needed", systemImage: "exclamationmark.triangle.fill")
                    .font(.callout.weight(.semibold)).foregroundStyle(.orange)
                Text("Allow EZControl in Privacy & Security › Accessibility so it can move the pointer.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Open Settings") { state.openAccessibilitySettings() }.controlSize(.small)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
        }

        VStack(spacing: 2) {
            Text(formatCode(state.code))
                .font(.system(size: 40, weight: .semibold, design: .monospaced))
                .textSelection(.enabled)
            Text("Pairing code").font(.caption).foregroundStyle(.secondary)
        }

        if let url = state.url {
            if let qr = QRCode.image(for: url, size: 150) {
                Image(nsImage: qr).interpolation(.none).resizable().frame(width: 150, height: 150)
                    .padding(8).background(.white, in: RoundedRectangle(cornerRadius: 10))
            }
            HStack(spacing: 6) {
                Text(url).font(.system(.callout, design: .monospaced)).textSelection(.enabled)
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(url, forType: .string)
                } label: { Image(systemName: "doc.on.doc") }
                .buttonStyle(.borderless).help("Copy URL")
            }
            Text("Scan or open this on a phone on the same Wi‑Fi, then enter the code.")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            Text("No Wi‑Fi or Ethernet connection found.").font(.callout).foregroundStyle(.orange)
        }

        HStack(spacing: 6) {
            Circle().fill(state.clients > 0 ? Color.green : Color.secondary.opacity(0.5)).frame(width: 8, height: 8)
            Text(state.clients == 0 ? "No devices connected"
                 : state.clients == 1 ? "1 device connected" : "\(state.clients) devices connected")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private var offContent: some View {
        Text("Flip the switch to control this Mac from your phone's browser.")
            .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
    }
}
