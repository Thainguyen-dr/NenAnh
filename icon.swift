// swift icon.swift <out.png> — vẽ logo Lumora 1024px
import AppKit
let S: CGFloat = 1024
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
func c(_ h: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((h >> 16) & 255) / 255, green: CGFloat((h >> 8) & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: a)
}
func grad(_ cols: [CGColor], _ locs: [CGFloat]? = nil) -> CGGradient {
    CGGradient(colorsSpace: cs, colors: cols as CFArray, locations: locs)!
}
let gold = grad([c(0xFBE7BC), c(0xE2B676), c(0xB07A3E)], [0, 0.55, 1])

// Nền squircle
let rect = CGRect(x: 100, y: 100, width: 824, height: 824)
let bg = CGPath(roundedRect: rect, cornerWidth: 186, cornerHeight: 186, transform: nil)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: c(0x000000, 0.45))
ctx.addPath(bg); ctx.setFillColor(c(0x111015)); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState(); ctx.addPath(bg); ctx.clip()
ctx.drawLinearGradient(grad([c(0x2A2732), c(0x121117), c(0x08080B)], [0, 0.55, 1]),
                       start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
ctx.drawRadialGradient(grad([c(0xD9A866, 0.30), c(0xD9A866, 0)]), startCenter: CGPoint(x: 512, y: 560), startRadius: 0,
                       endCenter: CGPoint(x: 512, y: 560), endRadius: 430, options: [])
ctx.restoreGState()
// viền sáng mảnh
ctx.addPath(CGPath(roundedRect: rect.insetBy(dx: 2, dy: 2), cornerWidth: 184, cornerHeight: 184, transform: nil))
ctx.setStrokeColor(c(0xFFFFFF, 0.10)); ctx.setLineWidth(3); ctx.strokePath()

func fillGold(_ p: CGPath, from: CGPoint = CGPoint(x: 300, y: 760), to: CGPoint = CGPoint(x: 720, y: 260)) {
    ctx.saveGState(); ctx.addPath(p); ctx.clip()
    ctx.drawLinearGradient(gold, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    ctx.restoreGState()
}
func strokeGold(_ p: CGPath, _ w: CGFloat) {
    fillGold(p.copy(strokingWithWidth: w, lineCap: .round, lineJoin: .round, miterLimit: 10))
}

// Tấm ảnh phía sau (nghiêng)
ctx.saveGState()
ctx.translateBy(x: 512, y: 500); ctx.rotate(by: 0.16); ctx.translateBy(x: -512, y: -500)
let back = CGPath(roundedRect: CGRect(x: 300, y: 330, width: 400, height: 330), cornerWidth: 44, cornerHeight: 44, transform: nil)
ctx.addPath(back); ctx.setFillColor(c(0xE2B676, 0.10)); ctx.fillPath()
ctx.addPath(back); ctx.setStrokeColor(c(0xE2B676, 0.45)); ctx.setLineWidth(10); ctx.strokePath()
ctx.restoreGState()

// Tấm ảnh phía trước
let front = CGRect(x: 282, y: 312, width: 420, height: 344)
let fp = CGPath(roundedRect: front, cornerWidth: 46, cornerHeight: 46, transform: nil)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 26, color: c(0x000000, 0.55))
ctx.addPath(fp); ctx.setFillColor(c(0x17151B)); ctx.fillPath()
ctx.restoreGState()
strokeGold(fp, 18)
// núi
ctx.saveGState(); ctx.addPath(fp); ctx.clip()
let m = CGMutablePath()
m.move(to: CGPoint(x: 282, y: 312))
m.addLine(to: CGPoint(x: 282, y: 400))
m.addLine(to: CGPoint(x: 410, y: 530))
m.addLine(to: CGPoint(x: 500, y: 440))
m.addLine(to: CGPoint(x: 560, y: 495))
m.addLine(to: CGPoint(x: 702, y: 370))
m.addLine(to: CGPoint(x: 702, y: 312))
m.closeSubpath()
fillGold(m)
ctx.restoreGState()
// mặt trời
fillGold(CGPath(ellipseIn: CGRect(x: 578, y: 548, width: 64, height: 64), transform: nil))

// Tia sáng 4 cánh (Lumora = ánh sáng)
func sparkle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
    let p = CGMutablePath(); let k = r * 0.16
    p.move(to: CGPoint(x: cx, y: cy + r))
    p.addQuadCurve(to: CGPoint(x: cx + r, y: cy), control: CGPoint(x: cx + k, y: cy + k))
    p.addQuadCurve(to: CGPoint(x: cx, y: cy - r), control: CGPoint(x: cx + k, y: cy - k))
    p.addQuadCurve(to: CGPoint(x: cx - r, y: cy), control: CGPoint(x: cx - k, y: cy - k))
    p.addQuadCurve(to: CGPoint(x: cx, y: cy + r), control: CGPoint(x: cx - k, y: cy + k))
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: 30, color: c(0xF6D79C, 0.8))
    ctx.addPath(p); ctx.setFillColor(c(0xFBE7BC)); ctx.fillPath()
    ctx.restoreGState()
    fillGold(p, from: CGPoint(x: cx - r, y: cy + r), to: CGPoint(x: cx + r, y: cy - r))
}
sparkle(700, 700, 92)
sparkle(782, 600, 34)

let img = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: img)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
