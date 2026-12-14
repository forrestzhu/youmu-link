import AppKit
import Darwin
import SwiftUI

@main
struct YMLinkApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var updates = SoftwareUpdate()
    @StateObject private var model: DesktopModel

    init() {
        if CommandLine.arguments.contains("--verify-localizations") {
            let expected = Bundle.main.resourceURL?.appendingPathComponent(Localizer.resourceBundleName).resolvingSymlinksInPath().standardizedFileURL.path
            let actual = Localizer.resourceBundle(relativeTo: .main)?.bundleURL.resolvingSymlinksInPath().standardizedFileURL.path
            let publicKey = Localizer.resourceBundle(relativeTo: .main)?.url(forResource: "update-public", withExtension: "pem")
            let valid = publicKey != nil && expected != nil && actual == expected
                && Localizer.string("start_mirror", language: "en") == "Start mirroring"
                && Localizer.string("start_mirror", language: "zh-Hans") == "开始镜像"
            print(valid ? "PASS: packaged English and Simplified Chinese resources." : "FAIL: packaged localization resources.")
            Darwin.exit(valid ? 0 : 1)
        }
        _model = StateObject(wrappedValue: DesktopModel())
    }

    var body: some Scene {
        WindowGroup("YM_Link") {
            ContentView()
                .environmentObject(model)
                .frame(minWidth: 920, minHeight: 620)
                .onAppear {
                    delegate.attachStatusMenu(model, updates)
                    NSApp.setActivationPolicy(.regular)
                    NSApp.activate(ignoringOtherApps: true)
                }
        }
        .defaultSize(width: 1060, height: 720)
        .commands {
            CommandGroup(after: .newItem) {
                Button(model.l("rescan")) { model.command("rescan") }
                    .keyboardShortcut("r", modifiers: .command)
                Button(model.l("connect_address")) { model.showAddress = true }
                    .keyboardShortcut("k", modifiers: .command)
            }
        }
        Settings {
            SettingsView().environmentObject(model).environmentObject(updates)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    weak var model: DesktopModel?
    private var updates: SoftwareUpdate?
    private var statusMenu: StatusMenuController?

    func applicationWillTerminate(_ notification: Notification) {
        statusMenu?.close()
        model?.shutdown()
        updates?.finish()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    /// Called once SwiftUI has the model; safe to call again from onAppear refreshes.
    func attachStatusMenu(_ model: DesktopModel, _ updates: SoftwareUpdate) {
        self.model = model
        guard statusMenu == nil else { return }
        self.updates = updates
        updates.start()
        statusMenu = StatusMenuController(model: model) {
            NSApp.activate(ignoringOtherApps: true)
            if let window = NSApp.orderedWindows.first(where: { !$0.isKind(of: NSPanel.self) }) {
                window.makeKeyAndOrderFront(nil)
            }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject private var updates: SoftwareUpdate
    @EnvironmentObject private var model: DesktopModel

    var body: some View {
        Form {
            LabeledContent(model.l("device_name"), value: model.snapshot.deviceName)
            Picker(model.l("language"), selection: $model.language) {
                Text(model.l("system_language")).tag("system")
                Text("简体中文").tag("zh-Hans")
                Text("English").tag("en")
            }
            LabeledContent(model.l("network")) {
                Text("TCP \(model.snapshot.listenPort) · UDP \(model.snapshot.discoveryPort)")
                    .monospacedDigit()
            }
            Section {
                Toggle(model.l("update_auto"), isOn: $updates.automatic).help(model.l("update_hint"))
                LabeledContent("YM_Link " + updates.version) {
                    if updates.ready != nil {
                        Button(model.l("update_cancel")) { updates.cancel() }
                    } else {
                        Button(model.l("update_check")) { updates.check() }.disabled(updates.busy)
                    }
                }
                if !updates.status.isEmpty {
                    Text([updates.ready, model.l(updates.status)].compactMap { $0 }.joined(separator: " · "))
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
            Text(model.l("privacy_note"))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 460)
    }
}
