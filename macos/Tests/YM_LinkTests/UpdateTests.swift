import CryptoKit
import XCTest
@testable import YM_Link

final class UpdateTests: XCTestCase {
    private let signer = P256.Signing.PrivateKey()

    private func release(_ data: Data, _ version: String = "0.10.0", tamper: Bool = false) throws -> Data {
        let json: [String: Any] = [
            "version": version, "revision": String(repeating: "b", count: 40),
            "macos-arm64": ["bytes": data.count, "sha256": SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()]
        ]
        var payload = try JSONSerialization.data(withJSONObject: json)
        let signature = try signer.signature(for: payload).derRepresentation
        if tamper { payload.append(32) }
        return try JSONSerialization.data(withJSONObject: [
            "payload": payload.base64EncodedString(), "signature": signature.base64EncodedString()
        ])
    }

    func testSignedUpgradeOnly() throws {
        let data = Data("demo".utf8)
        let key = signer.publicKey.pemRepresentation
        func verify(_ value: Data) throws -> LinkRelease? {
            try LinkRelease.verified(value, publicKey: key, current: "0.2.0")
        }
        let patch = try release(data, "0.2.1")
        XCTAssertEqual(try verify(patch)?.url.lastPathComponent, "YM_Link-0.2.1-macos-arm64-bbbbbbbbbbbb.zip")
        XCTAssertNil(try LinkRelease.verified(patch, publicKey: key, current: "0.2.1"))
        let next = try XCTUnwrap(verify(release(data)))
        XCTAssertNil(try LinkRelease.verified(release(data), publicKey: key, current: "0.2.0", skipped: "0.10.0"))
        XCTAssertNotNil(try LinkRelease.verified(release(data, "0.10.1"), publicKey: key, current: "0.2.0", skipped: "0.10.0"))
        XCTAssertEqual(next.url.lastPathComponent, "YM_Link-0.10.0-macos-arm64-bbbbbbbbbbbb.zip")
        XCTAssertThrowsError(try next.asset.verify(Data("demo!".utf8)))
        XCTAssertThrowsError(try next.asset.verify(Data("test".utf8)))
        XCTAssertThrowsError(try verify(release(data, tamper: true)))
        XCTAssertThrowsError(try verify(release(Data())))
        for v in ["0.02.1", "0.3.0-rc", "1.2.3/other", "1.0"] {
            XCTAssertThrowsError(try verify(release(data, v)))
        }
        for v in ["0.2.0", "0.1.9"] { XCTAssertNil(try verify(release(data, v))) }
        XCTAssertTrue(ReleaseTransport.allowed(LinkRelease.feed))
        XCTAssertFalse(ReleaseTransport.allowed(URL(string: "https://github.com.invalid")))
        XCTAssertFalse(ReleaseTransport.allowed(URL(string: "http://github.com")))
        XCTAssertFalse(MacInstall.writable(URL(fileURLWithPath: "/Volumes/Test/YM_Link.app")))
    }

    func testAtomicSwapKeepsOriginalOnInvalidAppAndPreventsReplay() throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: dir) }
        func make(_ app: URL, version: String) throws {
            let path = app.appendingPathComponent("Contents/MacOS")
            try fm.createDirectory(at: path, withIntermediateDirectories: true)
            let info = ["CFBundleIdentifier": "app.youmu.link", "CFBundleShortVersionString": version,
                        "CFBundleExecutable": "YM_Link", "CFBundlePackageType": "APPL"]
            try PropertyListEncoder().encode(info).write(to: app.appendingPathComponent("Contents/Info.plist"))
            try fm.copyItem(at: URL(fileURLWithPath: "/usr/bin/true"), to: path.appendingPathComponent("YM_Link"))
        }
        func run(_ tool: String, _ args: [String]) throws {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: tool)
            process.arguments = args
            try process.run()
            process.waitUntilExit()
            XCTAssertEqual(process.terminationStatus, 0)
        }
        let app = dir.appendingPathComponent("YM_Link.app")
        try make(app, version: "0.2.0")
        let root = dir.appendingPathComponent("YM_Link-0.10.0-macos-arm64-bbbbbbbbbbbb")
        let next = root.appendingPathComponent("YM_Link.app")
        try make(next, version: "0.10.0")
        let info = app.appendingPathComponent("Contents/Info.plist")
        let original = try Data(contentsOf: info)
        let expected = try Data(contentsOf: next.appendingPathComponent("Contents/Info.plist"))
        func install() throws {
            let zip = dir.appendingPathComponent(UUID().uuidString + ".zip")
            try run("/usr/bin/ditto", ["-c", "-k", "--keepParent", root.path, zip.path])
            let bytes = try Data(contentsOf: zip)
            let item = try XCTUnwrap(LinkRelease.verified(release(bytes), publicKey: signer.publicKey.pemRepresentation, current: "0.2.0"))
            try MacInstall.apply(bytes, release: item, app: app)
        }
        XCTAssertThrowsError(try install())
        XCTAssertEqual(try Data(contentsOf: info), original)
        try run("/usr/bin/codesign", ["--force", "--sign", "-", next.path])
        try install()
        XCTAssertEqual(try Data(contentsOf: info), expected)
        XCTAssertThrowsError(try install())
        XCTAssertEqual(try Data(contentsOf: info), expected)
    }
}
