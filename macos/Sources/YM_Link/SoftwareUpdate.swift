import AppKit
import CryptoKit
import Foundation

enum UpdateFailure: Error { case invalid, location }

struct LinkRelease: Decodable {
    struct Asset: Decodable {
        let bytes: Int
        let sha256: String

        func verify(_ data: Data) throws {
            guard data.count == bytes,
                  SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined() == sha256
            else { throw UpdateFailure.invalid }
        }
    }
    private struct Envelope: Decodable { let payload: Data; let signature: Data }
    let version: String
    let revision: String
    let asset: Asset
    enum CodingKeys: String, CodingKey {
        case version, revision
        case asset = "macos-arm64"
    }

    static let base = "https://github.com/forrestzhu/youmu-link/releases"
    static let feed = URL(string: base + "/latest/download/ym-link-update.json")!
    var url: URL {
        URL(string: Self.base + "/download/v\(version)/YM_Link-\(version)-macos-arm64-\(revision.prefix(12)).zip")!
    }

    static func verified(_ data: Data, publicKey: String, current: String, skipped: String? = nil) throws -> LinkRelease? {
        let envelope = try JSONDecoder().decode(Envelope.self, from: data)
        let key = try P256.Signing.PublicKey(pemRepresentation: publicKey)
        let signature = try P256.Signing.ECDSASignature(derRepresentation: envelope.signature)
        guard key.isValidSignature(signature, for: envelope.payload) else { throw UpdateFailure.invalid }
        let release = try JSONDecoder().decode(Self.self, from: envelope.payload)
        func components(_ value: String) throws -> [Int] {
            let result = value.split(separator: ".").compactMap { Int($0) }
            guard result.count == 3, result.allSatisfy({ (0...9999).contains($0) }),
                  result.map(String.init).joined(separator: ".") == value else { throw UpdateFailure.invalid }
            return result
        }
        guard release.revision.wholeMatch(of: #/[0-9a-f]{40}/#) != nil,
              release.asset.sha256.wholeMatch(of: #/[0-9a-f]{64}/#) != nil,
              (1...160*1024*1024).contains(release.asset.bytes) else { throw UpdateFailure.invalid }
        if skipped == release.version { return nil }
        return try components(current).lexicographicallyPrecedes(components(release.version)) ? release : nil
    }
}

final class ReleaseTransport: NSObject, URLSessionTaskDelegate {
    static func allowed(_ url: URL?) -> Bool {
        guard let url, url.scheme == "https", url.user == nil, url.password == nil,
              url.port == nil || url.port == 443, let host = url.host else { return false }
        return ["github.com", "release-assets.githubusercontent.com", "objects.githubusercontent.com"].contains(host)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(Self.allowed(request.url) ? request : nil)
    }

    static func fetch(_ url: URL, limit: Int) async throws -> Data? {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForResource = 300
        let session = URLSession(configuration: config, delegate: ReleaseTransport(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        let (bytes, response) = try await session.bytes(from: url)
        guard let http = response as? HTTPURLResponse, allowed(response.url) else { throw UpdateFailure.invalid }
        if http.statusCode == 404 && url == LinkRelease.feed { return nil }
        guard http.statusCode == 200, http.expectedContentLength <= limit else { throw UpdateFailure.invalid }
        var data = Data()
        for try await byte in bytes {
            guard data.count < limit else { throw UpdateFailure.invalid }
            data.append(byte)
        }
        return data
    }
}

enum MacInstall {
    static func writable(_ app: URL) -> Bool {
        app.lastPathComponent == "YM_Link.app" && !app.path.contains("/AppTranslocation/") &&
        !app.path.hasPrefix("/Volumes/") && FileManager.default.isWritableFile(atPath: app.deletingLastPathComponent().path)
    }

    // Run only on normal termination. The old app remains at its original path until the atomic swap.
    static func apply(_ archive: Data, release: LinkRelease, app: URL) throws {
        try release.asset.verify(archive)
        guard writable(app) else { throw UpdateFailure.location }
        let fm = FileManager.default
        let original = app.appendingPathComponent("Contents/Info.plist")
        guard let installed = try PropertyListSerialization.propertyList(from: Data(contentsOf: original), format: nil) as? [String: Any],
              installed["CFBundleIdentifier"] as? String == "app.youmu.link",
              let version = installed["CFBundleShortVersionString"] as? String,
              version.compare(release.version, options: .numeric) == .orderedAscending
        else { throw UpdateFailure.invalid }
        let work = app.deletingLastPathComponent().appendingPathComponent(".ym-link-" + UUID().uuidString)
        try fm.createDirectory(at: work, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: work) }
        let zip = work.appendingPathComponent("package.zip")
        try archive.write(to: zip, options: .withoutOverwriting)
        func run(_ command: String, _ args: [String]) throws {
            let task = Process()
            task.executableURL = URL(fileURLWithPath: command)
            task.arguments = args
            task.standardError = FileHandle.nullDevice
            try task.run()
            task.waitUntilExit()
            guard task.terminationStatus == 0 else { throw UpdateFailure.invalid }
        }
        try run("/usr/bin/ditto", ["-x", "-k", zip.path, work.path])
        let root = work.appendingPathComponent(release.url.deletingPathExtension().lastPathComponent)
        let next = root.appendingPathComponent("YM_Link.app")
        let info = next.appendingPathComponent("Contents/Info.plist")
        guard let values = try PropertyListSerialization.propertyList(from: Data(contentsOf: info), format: nil) as? [String: Any],
              values["CFBundleIdentifier"] as? String == "app.youmu.link",
              values["CFBundleShortVersionString"] as? String == release.version,
              fm.isExecutableFile(atPath: next.appendingPathComponent("Contents/MacOS/YM_Link").path)
        else { throw UpdateFailure.invalid }
        try run("/usr/bin/codesign", ["--verify", "--strict", next.path])
        guard renamex_np(app.path, next.path, UInt32(RENAME_SWAP)) == 0 else { throw UpdateFailure.location }
    }
}

@MainActor
final class SoftwareUpdate: ObservableObject {
    @Published private(set) var status = ""
    @Published private(set) var busy = false
    @Published private(set) var ready: String?
    @Published var automatic = UserDefaults.standard.object(forKey: "autoUpdate") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(automatic, forKey: "autoUpdate")
            cancel()
            if automatic { check() }
        }
    }

    private var timer: Timer?
    private var task: Task<Void, Never>?
    private var staged: (LinkRelease, Data)?
    private let defaults = UserDefaults.standard
    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

    func start() {
        if defaults.bool(forKey: "updateFailed") { status = "update_failed" }
        defaults.removeObject(forKey: "updateFailed")
        scheduled()
        timer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.scheduled() }
        }
    }

    private func scheduled() {
        let age = Date().timeIntervalSince1970 - defaults.double(forKey: "updateChecked")
        if automatic && (age >= 86400 || age < 0) { check(background: true) }
    }

    func check(background: Bool = false) {
        guard !busy, staged == nil else { return }
        busy = true
        if !background { status = "update_checking" }
        task = Task {
            do {
                guard let keyURL = Localizer.resourceBundle(relativeTo: .main)?.url(forResource: "update-public", withExtension: "pem")
                else { throw UpdateFailure.invalid }
                let key = try String(contentsOf: keyURL, encoding: .utf8)
                let feed = try await ReleaseTransport.fetch(LinkRelease.feed, limit: 16384)
                try Task.checkCancellation()
                let skipped = background ? defaults.string(forKey: "skippedUpdate") : nil
                if let feed, let release = try LinkRelease.verified(feed, publicKey: key, current: version, skipped: skipped) {
                    guard MacInstall.writable(Bundle.main.bundleURL) else { throw UpdateFailure.location }
                    status = "update_downloading"
                    guard let data = try await ReleaseTransport.fetch(release.url, limit: release.asset.bytes) else { throw UpdateFailure.invalid }
                    try Task.checkCancellation()
                    try release.asset.verify(data)
                    staged = (release, data)
                    ready = release.version
                    status = "update_ready"
                } else {
                    status = background ? "" : "update_current"
                    defaults.set(Date().timeIntervalSince1970, forKey: "updateChecked")
                }
            } catch {
                guard !Task.isCancelled else { return }
                status = error as? UpdateFailure == .location ? "update_move" : "update_failed"
            }
            if !Task.isCancelled { busy = false }
        }
    }

    func cancel() {
        if let ready {
            defaults.set(ready, forKey: "skippedUpdate")
            defaults.set(Date().timeIntervalSince1970, forKey: "updateChecked")
        }
        task?.cancel()
        staged = nil
        ready = nil
        status = ""
        busy = false
    }

    func finish() {
        timer?.invalidate()
        task?.cancel()
        guard let (release, data) = staged else { return }
        do {
            try MacInstall.apply(data, release: release, app: Bundle.main.bundleURL)
            defaults.removeObject(forKey: "updateFailed")
        } catch { defaults.set(true, forKey: "updateFailed") }
        staged = nil
    }
}
