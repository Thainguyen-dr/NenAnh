import Foundation
import ImageIO
import PDFKit
import UniformTypeIdentifiers
import AppKit

enum Fmt: String, CaseIterable, Identifiable {
    case jpeg, png, heic, avif, tiff, gif, bmp, psd, keep
    var id: String { rawValue }
    var label: String {
        switch self {
        case .keep: return "Giữ đuôi"
        default: return rawValue.uppercased()
        }
    }
    var hint: String {
        switch self {
        case .jpeg: return "Phổ biến"
        case .png: return "Nét, nặng"
        case .heic: return "Nhẹ, Apple"
        case .avif: return "Nhẹ nhất"
        case .tiff: return "In ấn"
        case .gif: return "256 màu"
        case .bmp: return "Không nén"
        case .psd: return "Photoshop"
        case .keep: return "Như gốc"
        }
    }
    var uti: String {
        switch self {
        case .jpeg: return "public.jpeg"
        case .png: return "public.png"
        case .heic: return "public.heic"
        case .avif: return "public.avif"
        case .tiff: return "public.tiff"
        case .gif: return "com.compuserve.gif"
        case .bmp: return "com.microsoft.bmp"
        case .psd: return "com.adobe.photoshop-image"
        case .keep: return ""
        }
    }
    var ext: String { self == .jpeg ? "jpg" : rawValue }
    var lossy: Bool { self == .jpeg || self == .heic || self == .avif }
    var alpha: Bool { !(self == .jpeg || self == .bmp) }

    static func from(ext: String) -> Fmt {
        switch ext.lowercased() {
        case "jpg", "jpeg": return .jpeg
        case "png": return .png
        case "heic", "heif": return .heic
        case "avif": return .avif
        case "tif", "tiff": return .tiff
        case "gif": return .gif
        case "bmp": return .bmp
        case "psd": return .psd
        default: return .jpeg
        }
    }
}

enum SizeOpt: Int, CaseIterable, Identifiable {
    case small = 640, medium = 1280, large = 1920, original = 0
    var id: Int { rawValue }
    var label: String {
        switch self {
        case .small: return "Nhỏ"
        case .medium: return "Vừa"
        case .large: return "Lớn"
        case .original: return "Gốc"
        }
    }
    var detail: String { self == .original ? "Giữ nguyên" : "\(rawValue) px" }
}

let imageExts: Set<String> = ["jpg", "jpeg", "png", "heic", "heif", "tif", "tiff", "bmp", "gif", "webp", "avif", "psd"]

struct Result {
    var images = 0, pages = 0, failed = 0, pieces = 0, notFound = 0
    var before: Int64 = 0, after: Int64 = 0
}

enum Engine {
    static func fileSize(_ u: URL) -> Int64 {
        (try? FileManager.default.attributesOfItem(atPath: u.path)[.size] as? NSNumber)?.int64Value ?? 0
    }

    static func loadImage(_ url: URL, maxPx: Int) -> CGImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        var limit = maxPx
        if let p = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any],
           let w = p[kCGImagePropertyPixelWidth] as? Int, let h = p[kCGImagePropertyPixelHeight] as? Int {
            let m = max(w, h)
            if limit == 0 || limit > m { limit = m }
        }
        if limit == 0 { return CGImageSourceCreateImageAtIndex(src, 0, nil) }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: limit,
        ]
        return CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary)
    }

    static func flatten(_ img: CGImage) -> CGImage {
        let w = img.width, h = img.height
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return img }
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
        return ctx.makeImage() ?? img
    }

    static func write(_ img: CGImage, to url: URL, fmt: Fmt, quality: Double) -> Bool {
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, fmt.uti as CFString, 1, nil) else { return false }
        var props: [CFString: Any] = [:]
        // AVIF không ghi được ở 100% → giới hạn 95%
        let q = fmt == .avif ? min(quality, 0.95) : quality
        if fmt.lossy { props[kCGImageDestinationLossyCompressionQuality] = q }
        CGImageDestinationAddImage(dest, fmt.alpha ? img : flatten(img), props as CFDictionary)
        if CGImageDestinationFinalize(dest) { return true }
        if fmt.lossy && q > 0.85 { return write(img, to: url, fmt: fmt, quality: 0.85) }
        return false
    }

    static func renderPDF(_ page: PDFPage, maxPx: Int) -> CGImage? {
        let box = page.bounds(for: .mediaBox)
        let rotated = page.rotation % 180 != 0
        let pw = rotated ? box.height : box.width, ph = rotated ? box.width : box.height
        var scale = 200.0 / 72.0
        if maxPx > 0 { scale = min(scale, Double(maxPx) / Double(max(pw, ph))) }
        let size = NSSize(width: (pw * scale).rounded(), height: (ph * scale).rounded())
        let ns = page.thumbnail(of: size, for: .mediaBox)
        return ns.cgImage(forProposedRect: nil, context: nil, hints: nil)
    }

    /// Số đơn vị việc (để vẽ thanh tiến độ)
    static func workUnits(_ files: [URL]) -> Int {
        files.reduce(0) { acc, u in
            if u.pathExtension.lowercased() == "pdf" { return acc + (PDFDocument(url: u)?.pageCount ?? 1) }
            return acc + 1
        }
    }

    static func run(files: [URL], formats: [Fmt], maxPx: Int, quality: Double, mode: Mode = .convert, grid: GridOpt = gridPresets[0],
                    progress: @escaping (Int, String) -> Void) -> (Result, URL?) {
        var r = Result()
        var done = 0
        var lastOut: URL?
        let fm = FileManager.default
        func emit(_ img: CGImage, outDir: URL, base: String, srcExt: String) {
            for f in formats {
                let real = f == .keep ? Fmt.from(ext: srcExt) : f
                let dest = outDir.appendingPathComponent(base).appendingPathExtension(real.ext)
                if write(img, to: dest, fmt: real, quality: quality) {
                    r.images += 1; r.after += fileSize(dest)
                } else { r.failed += 1 }
            }
        }
        func num(_ i: Int, _ n: Int) -> String {
            let pad = max(2, String(n).count); let s = String(i)
            return String(repeating: "0", count: max(0, pad - s.count)) + s
        }
        /// Tách 1 trang/ảnh thành nhiều mảnh theo chế độ
        func pieces(_ img: CGImage) -> [CGImage] {
            switch mode {
            case .grid: return Split.grid(img, grid)
            case .extract: return Split.crops(img, products: false)
            case .products: return Split.crops(img, products: true)
            case .convert: return [img]
            }
        }
        func emitPieces(_ ps: [CGImage], outDir: URL, base: String, srcExt: String) {
            if ps.isEmpty { r.notFound += 1 }
            for (k, p) in ps.enumerated() {
                emit(Split.resize(p, maxPx: maxPx), outDir: outDir, base: "\(base)-\(num(k + 1, ps.count))", srcExt: srcExt)
                r.pieces += 1
            }
        }
        let folder = mode == .convert ? "Đã nén" : "Đã tách"
        for u in files {
            let ext = u.pathExtension.lowercased()
            let base = u.deletingPathExtension().lastPathComponent
            var outDir = u.deletingLastPathComponent().appendingPathComponent(folder)
            r.before += fileSize(u)
            if ext == "pdf" {
                if mode == .convert { outDir = outDir.appendingPathComponent(base) }
                try? fm.createDirectory(at: outDir, withIntermediateDirectories: true)
                lastOut = mode == .convert ? outDir.deletingLastPathComponent() : outDir
                guard let doc = PDFDocument(url: u) else { r.failed += 1; done += 1; continue }
                let n = doc.pageCount
                let embedded = mode == .extract ? Split.embedded(pdf: u) : []
                for i in 0..<n {
                    autoreleasepool {
                        progress(done, "\(u.lastPathComponent) · trang \(i + 1)/\(n)")
                        let pname = mode == .convert ? "\(base)-\(num(i + 1, n))" : "\(base)-p\(num(i + 1, n))"
                        if mode == .convert {
                            if let p = doc.page(at: i), let img = renderPDF(p, maxPx: maxPx) {
                                emit(img, outDir: outDir, base: pname, srcExt: "png")
                            } else { r.failed += 1 }
                        } else {
                            // Tách ảnh: ưu tiên ảnh gắn sẵn trong PDF; nếu trang chỉ là 1 ảnh phẳng thì nhận diện trên trang
                            var ps: [CGImage] = []
                            if mode == .extract, i < embedded.count, let pg = doc.page(at: i) {
                                let b = pg.bounds(for: .mediaBox)
                                let pageAR = Double(b.width / b.height)
                                let imgs = embedded[i]
                                let flat = imgs.count == 1 && abs(Double(imgs[0].width) / Double(imgs[0].height) - pageAR) < 0.03
                                if !imgs.isEmpty && !flat { ps = imgs }
                            }
                            if ps.isEmpty, let p = doc.page(at: i), let img = renderPDF(p, maxPx: 0) { ps = pieces(img) }
                            emitPieces(ps, outDir: outDir, base: pname, srcExt: "png")
                        }
                        r.pages += 1
                        done += 1
                    }
                }
            } else {
                try? fm.createDirectory(at: outDir, withIntermediateDirectories: true)
                lastOut = outDir
                autoreleasepool {
                    progress(done, u.lastPathComponent)
                    if mode == .convert {
                        if let img = loadImage(u, maxPx: maxPx) { emit(img, outDir: outDir, base: base, srcExt: ext) } else { r.failed += 1 }
                    } else if let img = loadImage(u, maxPx: 0) {
                        emitPieces(pieces(img), outDir: outDir, base: base, srcExt: ext)
                    } else { r.failed += 1 }
                    done += 1
                }
            }
        }
        progress(done, "Hoàn tất")
        return (r, lastOut)
    }
}
