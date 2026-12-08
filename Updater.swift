import Foundation
import AppKit

/// Tự kiểm tra bản mới trên GitHub Releases, tải về, thay app và mở lại.
final class Updater: ObservableObject {
    static let shared = Updater()
    static let repo = "Thainguyen-dr/NenAnh"
    static let assetName = "Lumora-mac.zip"

    enum State: Equatable { case idle, checking, upToDate, available(String), downloading(String), installing(String), failed(String) }
    @Published var state: State = .idle
    @Published var auto: Bool = UserDefaults.standard.object(forKey: "autoUpdate") as? Bool ?? true {
        didSet { UserDefaults.standard.set(auto, forKey: "autoUpdate") }
    }
    private var pending: (version: String, url: URL)?
    private var timer: Timer?

    var statusText: String {
        switch state {
        case .idle: return "Phiên bản đang dùng: \(appVersion)"
        case .checking: return "Đang kiểm tra bản mới…"
        case .upToDate: return "Bạn đang dùng bản mới nhất (\(appVersion))."
        case .available(let v): return "Có bản mới v\(v)."
        case .downloading(let v): return "Đang tải bản v\(v)…"
        case .installing(let v): return "Đang cài bản v\(v), app sẽ tự mở lại…"
        case .failed(let m): return "Không cập nhật được: \(m)"
        }
    }

    func start() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { if self.auto { self.check(silent: true) } }
        timer = Timer.scheduledTimer(withTimeInterval: 3 * 3600, repeats: true) { _ in
            if self.auto { self.check(silent: true) }
        }
    }

    static func newer(_ a: String, than b: String) -> Bool {
        let pa = a.split(separator: ".").map { Int($0) ?? 0 }, pb = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(pa.count, pb.count) {
            let x = i < pa.count ? pa[i] : 0, y = i < pb.count ? pb[i] : 0
            if x != y { return x > y }
        }
        return false
    }

    /// silent = tự động (không báo khi không có gì mới); có bản mới thì tự cài nếu bật tự động
    func check(silent: Bool) {
        if case .downloading = state { return }
        if case .installing = state { return }
        if !silent { state = .checking }
        var req = URLRequest(url: URL(string: "https://api.github.com/repos/\(Self.repo)/releases/latest")!)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("Lumora/\(appVersion)", forHTTPHeaderField: "User-Agent")
        req.timeoutInterval = 20
        URLSession.shared.dataTask(with: req) { data, _, err in
            DispatchQueue.main.async {
                guard let data, err == nil,
                      let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let tag = j["tag_name"] as? String else {
                    if !silent { self.state = .failed("không kết nối được máy chủ") }
                    return
                }
                let v = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
                guard Self.newer(v, than: appVersion) else {
                    if !silent { self.state = .upToDate }
                    return
                }
                let assets = j["assets"] as? [[String: Any]] ?? []
                guard let a = assets.first(where: { ($0["name"] as? String) == Self.assetName }),
                      let s = a["browser_download_url"] as? String, let u = URL(string: s) else {
                    self.state = .failed("bản mới chưa có file cài"); return
                }
                self.pending = (v, u)
                self.state = .available(v)
                if self.auto { self.installWhenIdle() }
            }
        }.resume()
    }

    /// Chờ xử lý ảnh xong rồi mới cài
    func installWhenIdle() {
        if Store.shared.running {
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { self.installWhenIdle() }
            return
        }
        install()
    }

    func install() {
        guard let p = pending else { return }
        state = .downloading(p.version)
        URLSession.shared.downloadTask(with: p.url) { tmp, _, err in
            guard let tmp, err == nil else {
                DispatchQueue.main.async { self.state = .failed("tải về bị lỗi") }; return
            }
            let fm = FileManager.default
            let work = fm.temporaryDirectory.appendingPathComponent("lumora-update-\(UUID().uuidString)")
            try? fm.createDirectory(at: work, withIntermediateDirectories: true)
            let zip = work.appendingPathComponent("u.zip")
            try? fm.moveItem(at: tmp, to: zip)
            let ok = Self.sh("/usr/bin/ditto", ["-x", "-k", zip.path, work.path])
            let newApp = work.appendingPathComponent("Lumora.app")
            let newVer = (NSDictionary(contentsOf: newApp.appendingPathComponent("Contents/Info.plist"))?["CFBundleShortVersionString"] as? String) ?? ""
            DispatchQueue.main.async {
                guard ok, fm.fileExists(atPath: newApp.path), newVer == p.version else {
                    self.state = .failed("file cài không hợp lệ"); return
                }
                let cur = Bundle.main.bundleURL
                guard fm.isWritableFile(atPath: cur.deletingLastPathComponent().path) else {
                    self.state = .failed("không có quyền ghi vào thư mục chứa app")
                    NSWorkspace.shared.open(URL(string: "https://github.com/\(Self.repo)/releases/latest")!)
                    return
                }
                self.state = .installing(p.version)
                // Chờ app thoát → giữ bản cũ làm dự phòng → thay bản mới → mở lại
                let pid = ProcessInfo.processInfo.processIdentifier
                let q = { (s: String) in "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'" }
                let backup = work.appendingPathComponent("Lumora-old.app").path
                let script = """
                while kill -0 \(pid) 2>/dev/null; do sleep 0.3; done
                xattr -dr com.apple.quarantine \(q(newApp.path)) 2>/dev/null
                if mv \(q(cur.path)) \(q(backup)) && mv \(q(newApp.path)) \(q(cur.path)); then
                  open \(q(cur.path))
                else
                  [ -e \(q(cur.path)) ] || mv \(q(backup)) \(q(cur.path)); open \(q(cur.path))
                fi
                """
                let t = Process()
                t.executableURL = URL(fileURLWithPath: "/bin/sh")
                t.arguments = ["-c", script]
                try? t.run()
                // Đóng bảng đang mở rồi thoát; bảng mở có thể chặn terminate → ép thoát sau 2 giây
                Store.shared.sheet = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { NSApp.terminate(nil) }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { exit(0) }
            }
        }.resume()
    }

    @discardableResult
    static func sh(_ path: String, _ args: [String]) -> Bool {
        let p = Process(); p.executableURL = URL(fileURLWithPath: path); p.arguments = args
        do { try p.run(); p.waitUntilExit(); return p.terminationStatus == 0 } catch { return false }
    }
}
