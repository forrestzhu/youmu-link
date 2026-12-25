import Combine
import XCTest
@testable import YM_Link

final class ModelsTests: XCTestCase {
    @MainActor
    func testRecordingConsentIsIndependentOfPairingAndDoesNotStartMirroring() {
        let model = DesktopModel(startBackend: false)
        var requests = 0
        model.refreshScreenConsent(check: { false })
        XCTAssertEqual(model.screenConsent, .request)
        model.requestScreenConsent(check: { false }, request: { requests += 1; return false })
        XCTAssertEqual(model.screenConsent, .settings)
        model.refreshScreenConsent(check: { false })
        XCTAssertEqual(model.screenConsent, .settings)
        model.refreshScreenConsent(check: { true })
        XCTAssertEqual(model.screenConsent, .granted)
        model.requestScreenConsent(check: { true }, request: { requests += 1; return false })
        XCTAssertEqual(requests, 1)
        model.refreshScreenConsent(check: { false })
        XCTAssertEqual(model.screenConsent, .request)
        model.requestScreenConsent(check: { false }, request: { true })
        XCTAssertEqual(model.screenConsent, .granted)
        XCTAssertFalse(model.isConnected)
        XCTAssertFalse(model.isMirroring)
        XCTAssertTrue(model.pendingActions.isEmpty)
    }

    @MainActor
    func testUnchangedSnapshotsDoNotPublishUIUpdates() {
        let model = DesktopModel(startBackend: false)
        var snapshots = 0
        var inputs = 0
        let snapshotSubscription = model.$snapshot.dropFirst().sink { _ in snapshots += 1 }
        let inputSubscription = model.$pairingInput.dropFirst().sink { _ in inputs += 1 }
        defer { snapshotSubscription.cancel(); inputSubscription.cancel() }
        for _ in 0..<20 { model.applySnapshot(.empty) }
        XCTAssertEqual(snapshots, 0, "idle polling must not invalidate the view graph")
        XCTAssertEqual(inputs, 0, "absent pairing must not repeatedly reset published input")

        var changed = Snapshot.empty
        changed.status = "connected"
        model.applySnapshot(changed)
        model.applySnapshot(changed)
        XCTAssertEqual(snapshots, 1)
        XCTAssertEqual(inputs, 0, "unrelated state changes must not publish pairing input")
        changed.errorId = 1
        changed.error = "connection timed out"
        model.applySnapshot(changed)
        XCTAssertNotNil(model.error)
        model.error = nil
        model.applySnapshot(changed)
        XCTAssertNil(model.error, "an unchanged snapshot must not repeat a dismissed error")
        changed.errorId = 2
        model.applySnapshot(changed)
        XCTAssertNotNil(model.error, "a new error event with the same text must still arrive")
        XCTAssertEqual(snapshots, 3)
    }

    @MainActor
    func testChangedPairingAndTransferSnapshotsStillPublish() {
        let model = DesktopModel(startBackend: false)
        var updates = 0
        let subscription = model.$snapshot.dropFirst().sink { _ in updates += 1 }
        defer { subscription.cancel() }
        var value = Snapshot.empty
        value.pairing = Pairing(peerName: "Synthetic PC", code: nil, expiresIn: 120, mode: "enter", windowId: "window-1", attempt: 1, stage: "ready", error: nil, errorRevision: 0, retryAfterMs: 0)
        model.applySnapshot(value)
        model.editPairing("04")
        var inputUpdates = 0
        let inputSubscription = model.$pairingInput.dropFirst().sink { _ in inputUpdates += 1 }
        defer { inputSubscription.cancel() }
        value.pairing?.expiresIn = 119
        model.applySnapshot(value)
        XCTAssertEqual(model.pairingInput.text, "04")
        XCTAssertEqual(inputUpdates, 0, "a countdown tick must not republish unchanged input")
        value.pairing?.stage = "connecting"
        model.applySnapshot(value)
        value.pairing?.attempt = 2
        value.pairing?.stage = "ready"
        model.applySnapshot(value)
        value.transfers = [Transfer(id: "transfer", name: "Synthetic.mp4", transferred: 0, total: 128, status: "running")]
        model.applySnapshot(value)
        value.transfers[0].transferred = 64
        model.applySnapshot(value)
        model.applySnapshot(value)
        XCTAssertEqual(model.snapshot.transfers.first?.fraction, 0.5)
        XCTAssertEqual(updates, 6)
        value.pairing = nil
        model.applySnapshot(value)
        XCTAssertEqual(model.pairingInput.text, "")
        XCTAssertEqual(inputUpdates, 1)
    }

    @MainActor
    func testRepeatedRejectionDoesNotRestartFeedbackOrClearANewWindow() async throws {
        let model = DesktopModel(startBackend: false)
        var value = Snapshot.empty
        value.pairing = Pairing(peerName: "Synthetic PC", code: nil, expiresIn: 120, mode: "enter", windowId: "window-1", attempt: 1, stage: "ready", error: nil, errorRevision: 0, retryAfterMs: 0)
        model.applySnapshot(value)
        model.editPairing("042")
        value.pairing?.stage = "incorrect"
        value.pairing?.error = "incorrect"
        value.pairing?.errorRevision = 1
        model.applySnapshot(value)
        model.applySnapshot(value)
        XCTAssertEqual(model.pairingInput.rejectionCount, 1)
        XCTAssertTrue(model.pairingInput.feedback)
        value.pairing?.stage = "ready"
        value.pairing?.attempt = 2
        model.applySnapshot(value)
        try await Task.sleep(for: .milliseconds(650))
        XCTAssertFalse(model.pairingInput.feedback)
        XCTAssertEqual(model.pairingInput.text, "")
        model.editPairing("12")
        model.applySnapshot(value)
        XCTAssertEqual(model.pairingInput.text, "12")
        value.pairing?.stage = "incorrect"
        value.pairing?.errorRevision = 2
        model.applySnapshot(value)
        value.pairing?.windowId = "window-2"
        value.pairing?.stage = "ready"
        value.pairing?.error = nil
        value.pairing?.errorRevision = 0
        model.applySnapshot(value)
        model.editPairing("9")
        try await Task.sleep(for: .milliseconds(650))
        XCTAssertEqual(model.pairingInput.text, "9")
        XCTAssertFalse(model.pairingInput.feedback)
    }

    func testExplicitLanguageIgnoresHostPreferenceAndLocaleFolderCase() throws {
        let resources = try XCTUnwrap(Localizer.resourceBundle(relativeTo: Bundle(for: Self.self)))
        XCTAssertEqual(Localizer.string("start_mirror", language: "ZH-HANS", in: resources, preferredLanguages: ["en"]), "开始镜像")
        XCTAssertEqual(Localizer.string("start_mirror", language: "en", in: resources, preferredLanguages: ["zh-Hans"]), "Start mirroring")
        XCTAssertEqual(Localizer.string("start_mirror", language: "system", in: resources, preferredLanguages: ["zh-Hans-CN", "en"]), "开始镜像")
        XCTAssertEqual(Localizer.string("start_mirror", language: "system", in: resources, preferredLanguages: ["fr-FR"]), "Start mirroring")
        XCTAssertEqual(Localizer.string("unknown-localization-key", language: "zh-Hans", in: resources), "unknown-localization-key")
    }

    func testLocalizationResourcesTravelWithRelocatedApp() throws {
        let files = FileManager.default
        let temporary = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try files.createDirectory(at: temporary, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: temporary) }
        let source = try XCTUnwrap(Localizer.resourceBundle(relativeTo: Bundle(for: Self.self)))
        let original = temporary.appendingPathComponent("original/YM_Link.app")
        let resources = original.appendingPathComponent("Contents/Resources")
        try files.createDirectory(at: resources, withIntermediateDirectories: true)
        let info: [String: String] = ["CFBundleIdentifier": "app.youmu.link.test", "CFBundlePackageType": "APPL", "CFBundleExecutable": "YM_Link"]
        let data = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        try data.write(to: original.appendingPathComponent("Contents/Info.plist"))
        try files.copyItem(at: source.bundleURL, to: resources.appendingPathComponent(Localizer.resourceBundleName))
        let relocated = temporary.appendingPathComponent("relocated/YM_Link.app")
        try files.createDirectory(at: relocated.deletingLastPathComponent(), withIntermediateDirectories: true)
        try files.moveItem(at: original, to: relocated)
        XCTAssertFalse(files.fileExists(atPath: original.path))
        let host = try XCTUnwrap(Bundle(url: relocated))
        let moved = try XCTUnwrap(Localizer.resourceBundle(relativeTo: host))
        XCTAssertEqual(moved.bundleURL.resolvingSymlinksInPath().standardizedFileURL.path, relocated.appendingPathComponent("Contents/Resources/" + Localizer.resourceBundleName).resolvingSymlinksInPath().standardizedFileURL.path)
        XCTAssertEqual(Localizer.string("start_mirror", language: "en", in: moved), "Start mirroring")
        XCTAssertEqual(Localizer.string("start_mirror", language: "zh-Hans", in: moved), "开始镜像")
    }

    func testRustSnapshotContractAndLocalizedControls() throws {
        let json = #"""
        {
          "device_name":"Test Mac","status":"connected","listen_port":47620,"discovery_port":47610,
          "peers":[{"id":"peer-1","address":"192.168.1.2:47620","name":"Test headset","platform":"android","status":"connected","trusted":true}],
          "pairing":{"peer_name":"Test headset","code":"0427","expires_in":120,"mode":"display","window_id":"window-1","attempt":4,"stage":"ready","error":null,"error_revision":0,"retry_after_ms":0},
          "displays":[{"id":1,"name":"Display","width":1920,"height":1080}],
          "mirror":{"status":"running","permission":"granted","display_id":1,"audio":true,"quality":"balanced","fps":30.0,"bitrate_mbps":12.5,"latency_ms":null,"error":null},
          "shares":[{"id":"share-1","name":"Films","path":"/test/Films"}],
          "transfers":[{"id":"transfer-1","name":"Film.mp4","transferred":64,"total":128,"status":"transferring"}],
          "error_id":0,"error":null
        }
        """#
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let snapshot = try decoder.decode(Snapshot.self, from: Data(json.utf8))
        XCTAssertEqual(snapshot.deviceName, "Test Mac")
        XCTAssertEqual(snapshot.errorId, 0)
        XCTAssertTrue(try XCTUnwrap(snapshot.peers.first).trusted)
        XCTAssertEqual(snapshot.pairing?.expiresIn, 120)
        XCTAssertEqual(snapshot.mirror.displayId, 1)
        XCTAssertEqual(snapshot.mirror.bitrateMbps, 12.5)
        XCTAssertNil(snapshot.mirror.latencyMs)
        XCTAssertEqual(snapshot.transfers.first?.fraction, 0.5)
        XCTAssertEqual(Localizer.string("start_mirror", language: "en"), "Start mirroring")
        XCTAssertEqual(Localizer.string("start_mirror", language: "zh-Hans"), "开始镜像")
        XCTAssertEqual(Localizer.backendMessage("pairing code rejected", language: "zh-Hans"), "配对码不正确。")
        XCTAssertEqual(Localizer.backendMessage("connection timed out", language: "en"), "The connection timed out. Check that both devices are on the same network and try again.")
        XCTAssertEqual(Localizer.backendMessage("unexpected failure at /private/test/file", language: "zh-Hans"), Localizer.string("command_failed", language: "zh-Hans"))
        XCTAssertEqual(Localizer.backendMessage("mirror is not active", language: "zh-Hans"), "当前没有活动的屏幕镜像，请先在这台 Mac 上开始镜像。")
        for message in ["start mirroring on the Mac before remote resume", "start mirroring on the Mac before remote display selection", "first mirror start requires local confirmation"] {
            XCTAssertEqual(Localizer.backendMessage(message, language: "en"), "Start mirroring on this Mac first. Remote controls become available after local confirmation.")
        }
        XCTAssertEqual(Localizer.backendMessage("mirror command timed out", language: "en"), "The mirror command timed out. Check the connection and try again.")
        XCTAssertEqual(Localizer.backendMessage("connection no longer active", language: "zh-Hans"), Localizer.string("error_connection", language: "zh-Hans"))
        XCTAssertEqual(Localizer.backendMessage("incompatible application version; upgrade YM_Link on both devices", language: "zh-Hans"), "两端版本不兼容，请更新两台设备上的 YM_Link 后重新连接。")
        XCTAssertEqual(Localizer.backendMessage("protocol error: incompatible application version; upgrade YM_Link on both devices", language: "zh-Hans"), Localizer.string("error_version_incompatible", language: "zh-Hans"))
        XCTAssertEqual(Localizer.backendMessage("connection busy; try starting mirror again", language: "en"), "The connection is busy. Try starting mirroring again shortly.")
        XCTAssertEqual(Localizer.backendMessage("connection too slow for screen mirroring; turn off system audio or reconnect", language: "zh-Hans"), "连接速度不足，无法继续镜像。请关闭系统音频或重新连接。")
        XCTAssertEqual(Localizer.backendMessage("connection too slow for screen mirroring; turn off system audio or reconnect", language: "en"), "The connection is too slow to continue mirroring. Turn off system audio or reconnect.")

        let pausedJSON = json.replacingOccurrences(of: #""mirror":{"status":"running""#, with: #""mirror":{"status":"paused""#)
        let paused = try decoder.decode(Snapshot.self, from: Data(pausedJSON.utf8)).mirror
        XCTAssertEqual(paused.status, "paused")
        XCTAssertTrue(paused.isActive)
        XCTAssertFalse(paused.isMirroring)
        XCTAssertEqual(paused.displayId, 1)
        XCTAssertTrue(paused.audio)
        XCTAssertEqual(paused.quality, "balanced")
        XCTAssertEqual(Localizer.string("pause_mirror", language: "zh-Hans"), "暂停镜像")
        XCTAssertEqual(Localizer.string("resume_mirror", language: "en"), "Resume mirroring")
        var stopped = paused
        stopped.status = "stopped"
        XCTAssertFalse(stopped.isActive)
        XCTAssertFalse(stopped.isMirroring)
    }

    @MainActor
    func testBackgroundConnectionWarningsNeverOpenAnAlert() throws {
        let model = DesktopModel(startBackend: false)
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        func decode(_ feedback: String) throws -> Snapshot {
            let json = #"""
            {"device_name":"Mac","status":"ready","listen_port":1,"discovery_port":2,
             "peers":[],"displays":[],"shares":[],"transfers":[],
             "mirror":{"status":"stopped","permission":"unknown","audio":false,"quality":"balanced"},
             \#(feedback)}
            """#
            return try decoder.decode(Snapshot.self, from: Data(json.utf8))
        }
        model.applySnapshot(try decode(#""error_id":1,"error":"paired identity key changed","error_is_background":true"#))
        XCTAssertNil(model.error)
        XCTAssertEqual(model.snapshot.visibleConnectionWarning, "paired identity key changed")
        model.applySnapshot(try decode(#""error_id":2,"error":"paired identity key changed","error_is_background":false"#))
        XCTAssertNil(model.snapshot.visibleConnectionWarning)
        XCTAssertEqual(model.error, model.l("error_identity_changed"))

        var value = try decode(#""error_id":3,"error":"folder is already shared","connection_warning":"paired identity key changed""#)
        model.applySnapshot(value)
        XCTAssertEqual(model.error, model.l("error_folder_shared"))
        XCTAssertEqual(model.snapshot.visibleConnectionWarning, "paired identity key changed")
        model.error = nil
        value.connectionWarning = nil
        model.applySnapshot(value)
        XCTAssertNil(model.error)
        XCTAssertNil(model.snapshot.visibleConnectionWarning)
    }

    func testConnectionFailuresHaveSpecificRecoveryMessages() {
        for language in ["zh-Hans", "en"] {
            for (message, key) in [
                ("paired identity key changed; forget the old device before pairing again", "error_identity_changed"),
                ("pairing busy; try again", "error_pairing_busy"),
                ("cannot connect; confirm the other device is on the same Wi-Fi", "error_connection"),
                ("a shared folder is unavailable; add it again after reconnecting the disk", "error_shared_folder_offline")
            ] {
                let expected = Localizer.string(key, language: language)
                XCTAssertNotEqual(expected, key)
                XCTAssertEqual(Localizer.backendMessage(message, language: language), expected)
            }
        }
    }

    func testBackendErrorsAreDeliveredOncePerEventEvenWhenTextRepeats() {
        var cursor = SnapshotErrorCursor()
        var snapshot = Snapshot.empty
        XCTAssertNil(cursor.consume(snapshot))
        snapshot.error = "folder is already shared"
        snapshot.errorId = 1
        XCTAssertEqual(cursor.consume(snapshot), snapshot.error)
        XCTAssertNil(cursor.consume(snapshot))
        snapshot.errorId = 2
        XCTAssertEqual(cursor.consume(snapshot), snapshot.error)
        XCTAssertNil(cursor.consume(snapshot))
        snapshot.error = nil
        XCTAssertNil(cursor.consume(snapshot))
        snapshot.error = "folder is already shared"
        XCTAssertNil(cursor.consume(snapshot))
        snapshot.error = nil
        snapshot.errorId = 3
        XCTAssertNil(cursor.consume(snapshot))
        snapshot.error = "folder is already shared"
        XCTAssertNil(cursor.consume(snapshot))
        snapshot.errorId = 4
        XCTAssertEqual(cursor.consume(snapshot), snapshot.error)
    }
    func testNonAsciiGraphemesCannotConsumeTheReadyAttemptsSubmission() {
        let pairing = Pairing(peerName: "Synthetic PC", code: nil, expiresIn: 120, mode: "enter", windowId: "unicode-window", attempt: 1, stage: "ready", error: nil, errorRevision: 0, retryAfterMs: 0)
        for malformed in ["0\u{0301}427", "0\u{FE0F}427", "０４２７"] {
            var input = PairingInput()
            _ = input.apply(pairing)
            XCTAssertNil(input.edit(malformed, pairing: pairing))
            XCTAssertEqual(input.edit("0427", pairing: pairing), "0427", "rejected graphemes must leave the same attempt available")
        }
    }
    func testFourDigitInputSubmitsOnceAndWrongCodeClearsWithinItsLogicalWindow() {
        var pairing = Pairing(peerName: "Synthetic PC", code: nil, expiresIn: 120, mode: "enter", windowId: "window-1", attempt: 1, stage: "ready", error: nil, errorRevision: 0, retryAfterMs: 0)
        var input = PairingInput()
        XCTAssertFalse(input.apply(pairing))
        XCTAssertNil(input.edit("042", pairing: pairing))
        XCTAssertEqual(input.edit("0427", pairing: pairing), "0427")
        XCTAssertNil(input.edit("9999", pairing: pairing))
        pairing.stage = "incorrect"; pairing.error = "incorrect"; pairing.errorRevision = 1
        XCTAssertTrue(input.apply(pairing)); XCTAssertTrue(input.feedback)
        pairing.stage = "ready"; pairing.attempt = 2
        XCTAssertFalse(input.apply(pairing), "same rejection must not shake again on TCP retry")
        input.clearRejected(window: "window-1", revision: input.rejectionCount)
        XCTAssertEqual(input.text, ""); XCTAssertTrue(input.errorVisible)
        XCTAssertNil(input.edit("０４２７", pairing: pairing)); XCTAssertEqual(input.text, "")
        XCTAssertEqual(input.edit("0427", pairing: pairing), "0427"); XCTAssertFalse(input.errorVisible)
        pairing.windowId = "window-2"; pairing.attempt = 3; pairing.error = nil; pairing.errorRevision = 0
        XCTAssertFalse(input.apply(pairing)); XCTAssertNil(input.edit("4", pairing: pairing))
        input.clearRejected(window: "window-1", revision: 1)
        XCTAssertEqual(input.text, "4", "late clearing must not erase a new window")
        XCTAssertFalse(input.apply(nil)); XCTAssertEqual(input.text, "")
    }

    func testTrayMenuStatusMirrorsConnectionStates() {
        func describe(_ snapshot: Snapshot, language: String = "en") -> TrayMenuStatus {
            TrayMenuStatus.describe(snapshot: snapshot, language: language)
        }
        var snapshot = Snapshot.empty
        XCTAssertEqual(describe(snapshot).dot, .muted)
        XCTAssertEqual(describe(snapshot).title, "Starting")
        XCTAssertEqual(describe(snapshot, language: "zh-Hans").title, "正在启动")

        snapshot.status = "ready"
        XCTAssertEqual(describe(snapshot).title, "Searching for Quest…")
        XCTAssertEqual(describe(snapshot, language: "zh-Hans").title, "正在搜索 Quest…")

        snapshot.status = "error"
        XCTAssertEqual(describe(snapshot).dot, .red)
        XCTAssertEqual(describe(snapshot).title, "Status unavailable")
        XCTAssertEqual(describe(snapshot).detail, "Open the main window for details")

        snapshot.status = "connected"
        snapshot.peers = [Peer(id: "p1", address: "192.0.2.7", name: "Quest 3S", platform: "quest", status: "connected", trusted: true)]
        let connected = describe(snapshot)
        XCTAssertEqual(connected.dot, .green)
        XCTAssertEqual(connected.title, "Connected · Quest 3S")
        XCTAssertEqual(describe(snapshot, language: "zh-Hans").title, "已连接 · Quest 3S")

        snapshot.status = "ready"
        snapshot.peers = [Peer(id: "p1", address: "192.0.2.7", name: "Quest 3S", platform: "quest", status: "disconnected", trusted: true)]
        let paired = describe(snapshot)
        XCTAssertEqual(paired.dot, .green)
        XCTAssertEqual(paired.title, "Paired · Quest 3S")
        XCTAssertEqual(describe(snapshot, language: "zh-Hans").title, "已配对 · Quest 3S")

        snapshot.mirror = MirrorState(status: "running", permission: "granted", displayId: 1, audio: true, quality: "balanced", fps: 60, bitrateMbps: 12.36, latencyMs: nil, error: nil)
        let mirroring = describe(snapshot)
        XCTAssertEqual(mirroring.dot, .green)
        XCTAssertEqual(mirroring.title, "Mirroring")
        XCTAssertEqual(mirroring.detail, "Quest 3S · 60 fps · 12.4 Mbps")
        XCTAssertEqual(describe(snapshot, language: "zh-Hans").detail, "Quest 3S · 60 fps · 12.4 Mbps")
        snapshot.mirror.status = "paused"
        let paused = describe(snapshot)
        XCTAssertEqual(paused.title, "Mirror paused")
        XCTAssertEqual(paused.detail, "Quest 3S")

        snapshot.mirror = .empty
        snapshot.peers = [Peer(id: "s1", address: "192.0.2.9", name: "Other", platform: "quest", status: "discovered", trusted: false)]
        let searching = describe(snapshot)
        XCTAssertEqual(searching.dot, .muted)
        XCTAssertEqual(searching.title, "Searching for Quest…", "discovered-only devices must stay in search")

        var unnamedSnapshot = Snapshot.empty
        unnamedSnapshot.status = "connected"
        let unnamed = TrayMenuStatus.describe(snapshot: unnamedSnapshot, language: "en")
        XCTAssertEqual(unnamed.title, "Connected", "a connection without a readable name keeps the plain status line")

        // The status_* keys describe() consumes must exist in both languages too, or the
        // platform fallback chains would silently diverge on a key drift.
        for key in ["tray_open", "tray_exit", "tray_searching", "tray_connected_format", "tray_paired_format",
                    "tray_mirror_running", "tray_mirror_paused", "tray_unavailable", "tray_unavailable_hint",
                    "status_starting", "status_connected", "status_paired", "status_unknown"] {
            XCTAssertNotEqual(Localizer.string(key, language: "en"), key, "missing English tray string: \(key)")
            XCTAssertNotEqual(Localizer.string(key, language: "zh-Hans"), key, "missing Chinese tray string: \(key)")
        }
    }

}
