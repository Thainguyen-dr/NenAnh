import SwiftUI
import AppKit
import UniformTypeIdentifiers
import ImageIO

// MARK: - Màu
extension Color {
    init(hex: UInt32, a: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255, opacity: a)
    }
    static let bg1 = Color(hex: 0x16151C), bg2 = Color(hex: 0x0B0B0F)
    static let card = Color.white.opacity(0.045), line = Color.white.opacity(0.09)
    static let gold1 = Color(hex: 0xF6DDA8), gold2 = Color(hex: 0xC9965A)
    static let txt2 = Color.white.opacity(0.55)
}
let goldGrad = LinearGradient(colors: [.gold1, .gold2], startPoint: .topLeading, endPoint: .bottomTrailing)

// MARK: - Dữ liệu
final class Store: ObservableObject {
    static let shared = Store()
    @Published var files: [URL] = []
    @Published var thumbs: [URL: NSImage] = [:]
    @Published var formats: Set<Fmt> = [.jpeg]
    @Published var size: SizeOpt = .small
    @Published var quality: Double = 0.7
    @Published var running = false
    @Published var progress = 0.0
    @Published var status = ""
    @Published var result: Result?
    @Published var outDir: URL?
    @Published var sheet: SheetKind?
    @Published var mode: Mode = .convert
    @Published var grid: GridOpt = gridPresets[0]

    var totalBytes: Int64 { files.reduce(0) { $0 + Engine.fileSize($1) } }
    var pdfCount: Int { files.filter { $0.pathExtension.lowercased() == "pdf" }.count }

    func add(_ urls: [URL]) {
        var list: [URL] = []
        for u in urls {
            var isDir: ObjCBool = false
            if FileManager.default.fileExists(atPath: u.path, isDirectory: &isDir), isDir.boolValue {
                let items = (try? FileManager.default.contentsOfDirectory(at: u, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
                list += items.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
            } else { list.append(u) }
        }
        let ok = list.filter { let e = $0.pathExtension.lowercased(); return e == "pdf" || imageExts.contains(e) }
        for u in ok where !files.contains(u) { files.append(u); loadThumb(u) }
        result = nil
    }

    func remove(_ u: URL) { files.removeAll { $0 == u }; thumbs[u] = nil }
    func clear() { files = []; thumbs = [:]; result = nil }

    func loadThumb(_ u: URL) {
        DispatchQueue.global(qos: .utility).async {
            var img: NSImage?
            if u.pathExtension.lowercased() == "pdf" {
                if let p = PDFDocumentCache.firstPage(u) { img = p }
            } else if let cg = Engine.loadImage(u, maxPx: 220) {
                img = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
            }
            DispatchQueue.main.async { self.thumbs[u] = img ?? NSWorkspace.shared.icon(forFile: u.path) }
        }
    }

    func start() {
        guard !files.isEmpty, !formats.isEmpty, !running else { return }
        running = true; progress = 0; result = nil; status = "Đang chuẩn bị…"
        let files = self.files, fmts = Fmt.allCases.filter { formats.contains($0) }
        let maxPx = size.rawValue, q = quality, mode = self.mode, grid = self.grid
        DispatchQueue.global(qos: .userInitiated).async {
            let total = max(1, Engine.workUnits(files))
            let (r, out) = Engine.run(files: files, formats: fmts, maxPx: maxPx, quality: q, mode: mode, grid: grid) { done, s in
                DispatchQueue.main.async { self.progress = Double(done) / Double(total); self.status = s }
            }
            DispatchQueue.main.async {
                self.running = false; self.result = r; self.outDir = out; self.progress = 1
                NSSound(named: "Glass")?.play()
            }
        }
    }
}

import PDFKit
enum PDFDocumentCache {
    static func firstPage(_ u: URL) -> NSImage? {
        guard let d = PDFDocument(url: u), let p = d.page(at: 0) else { return nil }
        return p.thumbnail(of: NSSize(width: 220, height: 220), for: .mediaBox)
    }
}

func bytes(_ b: Int64) -> String {
    let f = ByteCountFormatter(); f.countStyle = .file; f.allowedUnits = [.useKB, .useMB, .useGB]
    return f.string(fromByteCount: b)
}

enum SheetKind: String, Identifiable { case guide, terms, firstRun, about, whatsNew; var id: String { rawValue } }

// MARK: - App
final class AppDelegate: NSObject, NSApplicationDelegate {
    func application(_ application: NSApplication, open urls: [URL]) { Store.shared.add(urls) }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct LumoraApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene {
        Window("Lumora", id: "main") {
            ContentView().environmentObject(Store.shared)
                .frame(width: 600, height: 890)
                .preferredColorScheme(.dark)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("Giới thiệu Lumora") { Store.shared.sheet = .about }
            }
            CommandGroup(replacing: .help) {
                Button("Hướng dẫn sử dụng Lumora") { Store.shared.sheet = .guide }.keyboardShortcut("?", modifiers: .command)
                Button("Điều khoản sử dụng") { Store.shared.sheet = .terms }
                Button("Có gì mới") { Store.shared.sheet = .whatsNew }
            }
        }
    }
}

// MARK: - Giao diện
struct ContentView: View {
    @EnvironmentObject var s: Store
    @ObservedObject var up = Updater.shared
    @State private var hover = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [.bg1, .bg2], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            RadialGradient(colors: [Color.gold2.opacity(0.16), .clear], center: .init(x: 0.5, y: -0.05),
                           startRadius: 10, endRadius: 420).ignoresSafeArea()
            VStack(spacing: 16) {
                header
                dropZone
                section("CHẾ ĐỘ", trailing: s.mode == .convert ? nil : "Lưu vào thư mục “Đã tách”") { modeRow }
                section("ĐỊNH DẠNG XUẤT", trailing: "Chọn được nhiều") { formatGrid }
                section("KÍCH CỠ", trailing: s.mode == .convert ? nil : "Áp dụng cho từng ảnh tách ra") { sizeRow }
                if s.formats.contains(where: { $0.lossy || $0 == .keep }) {
                    section("CHẤT LƯỢNG", trailing: "\(Int(s.quality * 100))%") { qualityRow }
                }
                Spacer(minLength: 0)
                footer
            }
            .padding(.horizontal, 28).padding(.top, 34).padding(.bottom, 24)
            if let msg = updateBanner {
                VStack {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text(msg).font(.system(size: 11.5, weight: .medium))
                    }
                    .padding(.horizontal, 14).padding(.vertical, 7)
                    .background(Capsule().fill(Color(hex: 0x2A2418)))
                    .overlay(Capsule().strokeBorder(goldGrad, lineWidth: 1))
                    .padding(.top, 8)
                    Spacer()
                }
            }
        }
        .sheet(item: $s.sheet) { k in
            Group {
                switch k {
                case .guide: GuideSheet()
                case .terms: TermsSheet(firstRun: false)
                case .firstRun: TermsSheet(firstRun: true)
                case .about: AboutSheet()
                case .whatsNew: WhatsNewSheet()
                }
            }.environmentObject(s)
        }
        .onAppear {
            let d = UserDefaults.standard
            if d.string(forKey: "acceptedTermsVersion") == nil {
                s.sheet = .firstRun
            } else if d.string(forKey: "lastSeenVersion") != appVersion {
                s.sheet = .whatsNew
            }
            d.set(appVersion, forKey: "lastSeenVersion")
            Updater.shared.start()
        }
        .animation(.easeInOut(duration: 0.2), value: s.files.count)
        .animation(.easeInOut(duration: 0.2), value: s.result != nil)
    }

    var updateBanner: String? {
        switch up.state {
        case .downloading(let v): return "Đang tải bản cập nhật v\(v)…"
        case .installing(let v): return "Đang cài v\(v), app sẽ tự mở lại…"
        case .available(let v) where up.auto: return "Có bản mới v\(v), sẽ cập nhật khi xử lý xong…"
        default: return nil
        }
    }

    var header: some View {
        HStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 46, height: 46)
            VStack(alignment: .leading, spacing: 2) {
                Text("Lumora").font(.system(size: 26, weight: .semibold, design: .serif)).foregroundStyle(goldGrad)
                Text("Nén & chuyển đổi ảnh hàng loạt").font(.system(size: 12.5)).foregroundColor(.txt2)
            }
            Spacer()
            Button { s.sheet = .whatsNew } label: { Text("v\(appVersion)") }.buttonStyle(Ghost()).help("Có gì mới")
            Button { s.sheet = .guide } label: { Image(systemName: "questionmark") }.buttonStyle(Ghost()).help("Hướng dẫn sử dụng")
            Button { s.sheet = .about } label: { Image(systemName: "info") }.buttonStyle(Ghost()).help("Giới thiệu & bản quyền")
        }
    }

    var dropZone: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(hover ? Color.gold2.opacity(0.10) : Color.card)
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(hover ? AnyShapeStyle(goldGrad) : AnyShapeStyle(Color.line),
                              style: StrokeStyle(lineWidth: 1.3, dash: s.files.isEmpty ? [6, 6] : []))
            if s.files.isEmpty {
                VStack(spacing: 12) {
                    ZStack {
                        Circle().fill(Color.gold2.opacity(0.12)).frame(width: 64, height: 64)
                        Image(systemName: "photo.stack").font(.system(size: 26, weight: .light)).foregroundStyle(goldGrad)
                    }
                    Text("Kéo ảnh, PDF hoặc cả thư mục vào đây").font(.system(size: 15, weight: .medium))
                    Text("JPG · PNG · HEIC · WEBP · TIFF · PDF…").font(.system(size: 11.5)).foregroundColor(.txt2)
                    Button("Chọn tệp…") { pick() }.buttonStyle(Ghost()).padding(.top, 4)
                }
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("\(s.files.count) tệp").font(.system(size: 15, weight: .semibold))
                        Text("· \(bytes(s.totalBytes))" + (s.pdfCount > 0 ? " · \(s.pdfCount) PDF sẽ được bung từng trang" : ""))
                            .font(.system(size: 12)).foregroundColor(.txt2)
                        Spacer()
                        Button { s.clear() } label: { Label("Xoá hết", systemImage: "xmark") }.buttonStyle(Ghost())
                        Button { pick() } label: { Label("Thêm", systemImage: "plus") }.buttonStyle(Ghost())
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 10) {
                            ForEach(s.files, id: \.self) { u in Thumb(url: u) }
                        }.padding(.vertical, 2)
                    }
                }.padding(16)
            }
        }
        .frame(height: 168)
        .onDrop(of: [.fileURL], isTargeted: $hover) { providers in
            for p in providers {
                _ = p.loadObject(ofClass: URL.self) { url, _ in
                    if let url { DispatchQueue.main.async { s.add([url]) } }
                }
            }
            return true
        }
    }

    var formatGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
            ForEach(Fmt.allCases) { f in
                let on = s.formats.contains(f)
                Button {
                    if on { if s.formats.count > 1 { s.formats.remove(f) } } else { s.formats.insert(f) }
                } label: {
                    VStack(spacing: 2) {
                        Text(f.label).font(.system(size: 12.5, weight: .semibold))
                        Text(f.hint).font(.system(size: 9.5)).opacity(0.65)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                    .foregroundColor(on ? Color(hex: 0x1A140C) : .white.opacity(0.85))
                    .background(RoundedRectangle(cornerRadius: 10).fill(on ? AnyShapeStyle(goldGrad) : AnyShapeStyle(Color.card)))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(on ? .clear : Color.line))
                }.buttonStyle(.plain)
            }
        }
    }

    var modeRow: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(Mode.allCases) { m in
                    let on = s.mode == m
                    Button { s.mode = m } label: {
                        VStack(spacing: 2) {
                            Text(m.label).font(.system(size: 12.5, weight: .semibold))
                            Text(m.hint).font(.system(size: 9.5)).opacity(0.65).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .foregroundColor(on ? .gold1 : .white.opacity(0.8))
                        .background(RoundedRectangle(cornerRadius: 10).fill(on ? Color.gold2.opacity(0.14) : Color.card))
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(on ? AnyShapeStyle(goldGrad) : AnyShapeStyle(Color.line)))
                    }.buttonStyle(.plain)
                }
            }
            if s.mode == .grid {
                HStack(spacing: 6) {
                    Text("Chia:").font(.system(size: 11)).foregroundColor(.txt2)
                    ForEach(gridPresets) { g in
                        let on = s.grid == g
                        Button { s.grid = g } label: {
                            HStack(spacing: 5) {
                                GridIcon(rows: g.rows, cols: g.cols).frame(width: 12, height: 12)
                                Text(g.label).font(.system(size: 11.5, weight: .medium))
                            }
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .foregroundColor(on ? Color(hex: 0x1A140C) : .white.opacity(0.8))
                            .background(Capsule().fill(on ? AnyShapeStyle(goldGrad) : AnyShapeStyle(Color.card)))
                            .overlay(Capsule().strokeBorder(on ? .clear : Color.line))
                        }.buttonStyle(.plain)
                    }
                    Spacer()
                }
            }
        }
    }

    var sizeRow: some View {
        HStack(spacing: 8) {
            ForEach(SizeOpt.allCases) { o in
                let on = s.size == o
                Button { s.size = o } label: {
                    VStack(spacing: 2) {
                        Text(o.label).font(.system(size: 13, weight: .semibold))
                        Text(o.detail).font(.system(size: 10)).opacity(0.65)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 9)
                    .foregroundColor(on ? .gold1 : .white.opacity(0.8))
                    .background(RoundedRectangle(cornerRadius: 10).fill(on ? Color.gold2.opacity(0.14) : Color.card))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(on ? AnyShapeStyle(goldGrad) : AnyShapeStyle(Color.line)))
                }.buttonStyle(.plain)
            }
        }
    }

    var qualityRow: some View {
        HStack(spacing: 12) {
            Text("Nhẹ").font(.system(size: 11)).foregroundColor(.txt2)
            Slider(value: $s.quality, in: 0.3...1.0, step: 0.05).tint(.gold2)
            Text("Đẹp").font(.system(size: 11)).foregroundColor(.txt2)
        }
    }

    @ViewBuilder var footer: some View {
        VStack(spacing: 12) {
            if s.running {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: s.progress).tint(.gold2)
                    Text(s.status).font(.system(size: 11)).foregroundColor(.txt2).lineLimit(1)
                }
            } else if let r = s.result {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.seal.fill").font(.system(size: 22)).foregroundStyle(goldGrad)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Đã tạo \(r.images) ảnh" + (r.pieces > 0 ? " · tách \(r.pieces) mảnh" : (r.pages > 0 ? " · bung \(r.pages) trang PDF" : "")))
                            .font(.system(size: 13.5, weight: .semibold))
                        Text("\(bytes(r.before)) → \(bytes(r.after))" + saving(r) + (r.failed > 0 ? " · \(r.failed) lỗi" : "") + (r.notFound > 0 ? " · \(r.notFound) trang không tìm thấy ảnh" : ""))
                            .font(.system(size: 11.5)).foregroundColor(.txt2)
                    }
                    Spacer()
                    if let d = s.outDir {
                        Button { NSWorkspace.shared.open(d) } label: { Label("Mở thư mục", systemImage: "folder") }.buttonStyle(Ghost())
                    }
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.card))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.line))
            }
            Button { s.start() } label: {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                    Text(s.files.isEmpty ? "Thêm tệp để bắt đầu" : "Bắt đầu xử lý \(s.files.count) tệp")
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Color(hex: 0x1A140C))
                .frame(maxWidth: .infinity).frame(height: 50)
                .background(RoundedRectangle(cornerRadius: 14).fill(goldGrad))
                .shadow(color: .gold2.opacity(0.35), radius: 14, y: 6)
                .opacity(s.files.isEmpty || s.running ? 0.45 : 1)
            }
            .buttonStyle(.plain).disabled(s.files.isEmpty || s.running)
            .keyboardShortcut(.defaultAction)
            HStack(spacing: 6) {
                Text("© 2026 Lumora · Sáng lập: \(founder)")
                Text("·")
                Button("Điều khoản") { s.sheet = .terms }.buttonStyle(.plain).underline()
            }
            .font(.system(size: 10.5)).foregroundColor(.white.opacity(0.4))
        }
    }

    func saving(_ r: Result) -> String {
        guard r.before > 0, r.after < r.before else { return "" }
        return " (giảm \(Int((1 - Double(r.after) / Double(r.before)) * 100))%)"
    }

    func section<C: View>(_ title: String, trailing: String?, @ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(title).font(.system(size: 10.5, weight: .semibold)).tracking(1.4).foregroundColor(.txt2)
                Spacer()
                if let t = trailing { Text(t).font(.system(size: 10.5)).foregroundColor(.white.opacity(0.35)) }
            }
            c()
        }
    }

    func pick() {
        let p = NSOpenPanel()
        p.allowsMultipleSelection = true; p.canChooseDirectories = true
        p.allowedContentTypes = [.image, .pdf, .folder]
        p.prompt = "Thêm"
        if p.runModal() == .OK { s.add(p.urls) }
    }
}

struct Thumb: View {
    @EnvironmentObject var s: Store
    let url: URL
    @State private var hov = false
    var body: some View {
        VStack(spacing: 5) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if let i = s.thumbs[url] { Image(nsImage: i).resizable().aspectRatio(contentMode: .fill) }
                    else { Color.white.opacity(0.05) }
                }
                .frame(width: 84, height: 104).clipShape(RoundedRectangle(cornerRadius: 9))
                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.line))
                if url.pathExtension.lowercased() == "pdf" {
                    Text("PDF").font(.system(size: 8.5, weight: .bold)).padding(.horizontal, 5).padding(.vertical, 2)
                        .background(Capsule().fill(goldGrad)).foregroundColor(.black).padding(5)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                }
                if hov {
                    Button { s.remove(url) } label: {
                        Image(systemName: "xmark.circle.fill").font(.system(size: 16)).foregroundColor(.white)
                            .shadow(radius: 3)
                    }.buttonStyle(.plain).padding(4)
                }
            }.frame(width: 84, height: 104)
            Text(url.lastPathComponent).font(.system(size: 10)).foregroundColor(.txt2).lineLimit(1).frame(width: 84)
        }
        .onHover { hov = $0 }
    }
}

struct Ghost: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .padding(.horizontal, 12).padding(.vertical, 6)
            .foregroundColor(.gold1)
            .background(Capsule().fill(Color.white.opacity(configuration.isPressed ? 0.12 : 0.06)))
            .overlay(Capsule().strokeBorder(Color.line))
    }
}

struct GridIcon: View {
    let rows: Int, cols: Int
    var body: some View {
        GeometryReader { g in
            Path { p in
                let w = g.size.width, h = g.size.height
                p.addRoundedRect(in: CGRect(x: 0, y: 0, width: w, height: h), cornerSize: CGSize(width: 2, height: 2))
                for c in 1..<max(cols, 1) { let x = w * CGFloat(c) / CGFloat(cols); p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: h)) }
                for r in 1..<max(rows, 1) { let y = h * CGFloat(r) / CGFloat(rows); p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: w, y: y)) }
            }.stroke(lineWidth: 1.2)
        }
    }
}
