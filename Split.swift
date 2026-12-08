import Foundation
import CoreGraphics
import ImageIO

enum Mode: String, CaseIterable, Identifiable {
    case convert, extract, grid, products
    var id: String { rawValue }
    var label: String {
        switch self {
        case .convert: return "Chuyển đổi"
        case .extract: return "Tách ảnh"
        case .grid: return "Cắt lưới"
        case .products: return "Tách sản phẩm"
        }
    }
    var hint: String {
        switch self {
        case .convert: return "Cả ảnh · từng trang PDF"
        case .extract: return "Từng hình trong trang"
        case .grid: return "Chia đều thành mảnh"
        case .products: return "Ảnh + chữ + giá"
        }
    }
}

struct GridOpt: Hashable, Identifiable {
    let rows: Int, cols: Int, label: String
    var id: String { label }
}
let gridPresets = [GridOpt(rows: 1, cols: 2, label: "2 cột"), GridOpt(rows: 2, cols: 1, label: "2 hàng"),
                   GridOpt(rows: 1, cols: 3, label: "3 cột"), GridOpt(rows: 2, cols: 2, label: "2 × 2"),
                   GridOpt(rows: 3, cols: 3, label: "3 × 3")]

enum Split {
    static let srgb = CGColorSpace(name: CGColorSpace.sRGB)!

    static func resize(_ img: CGImage, maxPx: Int) -> CGImage {
        let m = max(img.width, img.height)
        guard maxPx > 0, m > maxPx else { return img }
        let s = Double(maxPx) / Double(m)
        let w = max(1, Int((Double(img.width) * s).rounded())), h = max(1, Int((Double(img.height) * s).rounded()))
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: srgb,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return img }
        ctx.interpolationQuality = .high
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
        return ctx.makeImage() ?? img
    }

    static func grid(_ img: CGImage, _ g: GridOpt) -> [CGImage] {
        var out: [CGImage] = []
        let cw = Double(img.width) / Double(g.cols), ch = Double(img.height) / Double(g.rows)
        for r in 0..<g.rows {
            for c in 0..<g.cols {
                let rect = CGRect(x: (Double(c) * cw).rounded(), y: (Double(r) * ch).rounded(),
                                  width: cw.rounded(.down), height: ch.rounded(.down))
                if let p = img.cropping(to: rect) { out.append(p) }
            }
        }
        return out
    }

    // MARK: Nhận diện vùng ảnh / khối sản phẩm trên trang
    struct Comp { var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1, n = 0
        var w: Int { maxX - minX + 1 }; var h: Int { maxY - minY + 1 }
        var area: Int { w * h }
        var rect: CGRect { CGRect(x: minX, y: minY, width: w, height: h) }
    }

    static func components(_ mask: [Bool], _ W: Int, _ H: Int) -> [Comp] {
        var seen = [Bool](repeating: false, count: W * H)
        var comps: [Comp] = []
        var stack: [Int] = []
        for start in 0..<(W * H) where mask[start] && !seen[start] {
            var c = Comp(); stack.append(start); seen[start] = true
            while let i = stack.popLast() {
                let x = i % W, y = i / W
                c.n += 1; c.minX = min(c.minX, x); c.maxX = max(c.maxX, x); c.minY = min(c.minY, y); c.maxY = max(c.maxY, y)
                for dy in -1...1 { for dx in -1...1 {
                    let nx = x + dx, ny = y + dy
                    if nx < 0 || ny < 0 || nx >= W || ny >= H { continue }
                    let j = ny * W + nx
                    if mask[j] && !seen[j] { seen[j] = true; stack.append(j) }
                } }
            }
            comps.append(c)
        }
        return comps
    }

    /// products = false: chỉ khung ảnh; true: ảnh + chữ/giá xung quanh
    static func detect(_ img: CGImage, products: Bool) -> [CGRect] {
        let W = 320
        let scale = Double(W) / Double(img.width)
        let H = max(1, Int(Double(img.height) * scale))
        var buf = [UInt8](repeating: 0, count: W * H * 4)
        let ok: Bool = buf.withUnsafeMutableBytes { p in
            guard let ctx = CGContext(data: p.baseAddress, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4,
                                      space: srgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
            ctx.interpolationQuality = .medium
            ctx.draw(img, in: CGRect(x: 0, y: 0, width: W, height: H))
            return true
        }
        guard ok else { return [] }
        // màu nền = trung vị viền trang
        var rs: [Int] = [], gs: [Int] = [], bs: [Int] = []
        func px(_ x: Int, _ y: Int) -> (Int, Int, Int) { let i = (y * W + x) * 4; return (Int(buf[i]), Int(buf[i + 1]), Int(buf[i + 2])) }
        for x in 0..<W { for y in [0, 1, H - 2, H - 1] where y >= 0 && y < H { let c = px(x, y); rs.append(c.0); gs.append(c.1); bs.append(c.2) } }
        for y in 0..<H { for x in [0, 1, W - 2, W - 1] { let c = px(x, y); rs.append(c.0); gs.append(c.1); bs.append(c.2) } }
        func med(_ a: [Int]) -> Int { a.sorted()[a.count / 2] }
        let bg = (med(rs), med(gs), med(bs))
        func diff(_ i: Int) -> Int {
            let c = px(i % W, i / W); return max(abs(c.0 - bg.0), abs(c.1 - bg.1), abs(c.2 - bg.2))
        }
        var d = [Int](repeating: 0, count: W * H)
        for i in 0..<(W * H) { d[i] = diff(i) }
        let page = W * H
        // Khung ảnh: vùng lớn, đặc
        let photoMask = d.map { $0 > 45 }
        var photos = components(photoMask, W, H).filter {
            $0.area >= page / 60 && Double($0.n) / Double($0.area) >= 0.5 && $0.w >= W / 12 && $0.h >= H / 20
                && !($0.w >= W * 97 / 100 && $0.h >= H * 97 / 100)
        }.map { $0.rect }
        // bỏ khung nằm trong khung khác
        photos = photos.filter { r in !photos.contains { $0 != r && $0.contains(r) } }
        var rects = photos
        if products && !photos.isEmpty {
            // gán chữ/giá (nét đậm) vào ảnh gần nhất cùng dải ngang
            let ink = components(d.map { $0 > 85 }, W, H).filter { $0.n >= 3 && $0.area < page / 60 }
            for c in ink {
                let r = c.rect, cy = r.midY
                var best = -1, bestD = Double.infinity
                for (k, p) in photos.enumerated() {
                    let ext = p.height * 0.12
                    guard cy >= p.minY - ext && cy <= p.maxY + ext else { continue }
                    let dx = max(0, max(p.minX - r.maxX, r.minX - p.maxX))
                    let dy = max(0, max(p.minY - r.maxY, r.minY - p.maxY))
                    let dist = Double(dx * dx + dy * dy).squareRoot()
                    if dist < bestD { bestD = dist; best = k }
                }
                if best >= 0 && bestD <= Double(W) * 0.4 { rects[best] = rects[best].union(r) }
            }
            rects = rects.map { $0.insetBy(dx: -CGFloat(W) * 0.015, dy: -CGFloat(W) * 0.015) }
        }
        let band = Double(H) * 0.08
        rects.sort { (($0.minY / band).rounded(), $0.minX) < (($1.minY / band).rounded(), $1.minX) }
        let full = CGRect(x: 0, y: 0, width: img.width, height: img.height)
        return rects.map { r in
            CGRect(x: r.minX / scale, y: r.minY / scale, width: r.width / scale, height: r.height / scale)
                .insetBy(dx: products ? 0 : 1.5 / scale, dy: products ? 0 : 1.5 / scale).integral.intersection(full)
        }
    }

    static func crops(_ img: CGImage, products: Bool) -> [CGImage] {
        detect(img, products: products).compactMap { img.cropping(to: $0) }
    }

    // MARK: Ảnh gắn sẵn trong PDF
    final class Box { var imgs: [CGImage] = []; var seen = Set<Int>() }

    static func embedded(pdf url: URL) -> [[CGImage]] {
        guard let doc = CGPDFDocument(url as CFURL) else { return [] }
        var pages: [[CGImage]] = []
        if doc.numberOfPages == 0 { return [] }
        for i in 1...doc.numberOfPages {
            let box = Box()
            if let pg = doc.page(at: i), let dict = pg.dictionary {
                var res: CGPDFDictionaryRef?
                if CGPDFDictionaryGetDictionary(dict, "Resources", &res), let res { collect(res, box, 0) }
            }
            pages.append(box.imgs)
        }
        return pages
    }

    static func collect(_ res: CGPDFDictionaryRef, _ box: Box, _ depth: Int) {
        guard depth < 6 else { return }
        var xo: CGPDFDictionaryRef?
        guard CGPDFDictionaryGetDictionary(res, "XObject", &xo), let xo else { return }
        CGPDFDictionaryApplyBlock(xo, { _, obj, _ in
            var st: CGPDFStreamRef?
            guard CGPDFObjectGetValue(obj, .stream, &st), let st, let sd = CGPDFStreamGetDictionary(st) else { return true }
            let key = unsafeBitCast(st, to: Int.self)
            if box.seen.contains(key) { return true }
            box.seen.insert(key)
            var sub: UnsafePointer<CChar>?
            guard CGPDFDictionaryGetName(sd, "Subtype", &sub), let sub else { return true }
            let s = String(cString: sub)
            if s == "Image", let img = decode(st, sd), img.width >= 80, img.height >= 80 { box.imgs.append(img) }
            if s == "Form" {
                var r2: CGPDFDictionaryRef?
                if CGPDFDictionaryGetDictionary(sd, "Resources", &r2), let r2 { collect(r2, box, depth + 1) }
            }
            return true
        }, nil)
    }

    static func decode(_ st: CGPDFStreamRef, _ sd: CGPDFDictionaryRef) -> CGImage? {
        var isMask: CGPDFBoolean = 0
        if CGPDFDictionaryGetBoolean(sd, "ImageMask", &isMask), isMask != 0 { return nil }
        var fmt = CGPDFDataFormat.raw
        guard let cf = CGPDFStreamCopyData(st, &fmt) else { return nil }
        let data = cf as Data
        if fmt == .jpegEncoded || fmt == .JPEG2000 {
            guard let src = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
            return CGImageSourceCreateImageAtIndex(src, 0, nil)
        }
        var w: CGPDFInteger = 0, h: CGPDFInteger = 0, bpc: CGPDFInteger = 0
        guard CGPDFDictionaryGetInteger(sd, "Width", &w), CGPDFDictionaryGetInteger(sd, "Height", &h),
              CGPDFDictionaryGetInteger(sd, "BitsPerComponent", &bpc), bpc == 8 else { return nil }
        var n = 0
        var name: UnsafePointer<CChar>?
        var arr: CGPDFArrayRef?
        if CGPDFDictionaryGetName(sd, "ColorSpace", &name), let name {
            switch String(cString: name) { case "DeviceRGB": n = 3; case "DeviceGray": n = 1; case "DeviceCMYK": n = 4; default: n = 0 }
        } else if CGPDFDictionaryGetArray(sd, "ColorSpace", &arr), let arr {
            var first: UnsafePointer<CChar>?
            if CGPDFArrayGetName(arr, 0, &first), let first, String(cString: first) == "ICCBased" {
                var icc: CGPDFStreamRef?
                if CGPDFArrayGetStream(arr, 1, &icc), let icc, let idict = CGPDFStreamGetDictionary(icc) {
                    var nn: CGPDFInteger = 0
                    if CGPDFDictionaryGetInteger(idict, "N", &nn) { n = Int(nn) }
                }
            }
        }
        guard [1, 3, 4].contains(n) else { return nil }
        let bpr = Int(w) * n
        guard data.count >= bpr * Int(h), let prov = CGDataProvider(data: data as CFData) else { return nil }
        let cs: CGColorSpace = n == 1 ? CGColorSpaceCreateDeviceGray() : n == 3 ? srgb : CGColorSpaceCreateDeviceCMYK()
        return CGImage(width: Int(w), height: Int(h), bitsPerComponent: 8, bitsPerPixel: 8 * n, bytesPerRow: bpr,
                       space: cs, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue), provider: prov,
                       decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
}
