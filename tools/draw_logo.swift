import CoreGraphics
import CoreText
import Foundation
import ImageIO

// Draws every oneko GAMES logo and icon.
// Usage, from the site folder: swift tools/draw_logo.swift <path to Fredoka-SemiBold.ttf>
// Fredoka is free to use under the SIL Open Font License.
guard CommandLine.arguments.count > 1,
      let desc = (CTFontManagerCreateFontDescriptorsFromURL(URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL) as? [CTFontDescriptor])?.first
else { fatalError("Give the path to Fredoka-SemiBold.ttf") }
let orange: UInt32 = 0xE67E22, ink: UInt32 = 0x17130F, cream: UInt32 = 0xFFF6E6, white: UInt32 = 0xFFFFFF, dark: UInt32 = 0x0F0F0F
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
func c(_ h: UInt32) -> CGColor { CGColor(colorSpace: cs, components: [CGFloat((h>>16)&255)/255, CGFloat((h>>8)&255)/255, CGFloat(h&255)/255, 1])! }
func P(_ a: CGFloat, _ b: CGFloat) -> CGPoint { CGPoint(x: a, y: b) }

func png(_ path: String, _ w: Int, _ h: Int, _ draw: (CGContext) -> Void) {
  let x = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  draw(x)
  let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil)!
  CGImageDestinationAddImage(d, x.makeImage()!, nil); CGImageDestinationFinalize(d)
}
func line(_ s: String, _ size: CGFloat, _ col: UInt32, _ track: CGFloat) -> CTLine {
  let a = [kCTFontAttributeName: CTFontCreateWithFontDescriptor(desc, size, nil), kCTForegroundColorAttributeName: c(col), kCTKernAttributeName: track] as CFDictionary
  return CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, s as CFString, a)!)
}
/// The O: a cat's head with eyes looking out of the hole. Centre (a, b), radius r. simple = for tiny icons.
func cat(_ x: CGContext, _ a: CGFloat, _ b: CGFloat, _ r: CGFloat, simple: Bool = false) {
  func disc(_ px: CGFloat, _ py: CGFloat, _ rad: CGFloat, _ k: UInt32, _ sy: CGFloat = 1) {
    x.setFillColor(c(k)); x.fillEllipse(in: CGRect(x: px-rad, y: py-rad*sy, width: 2*rad, height: 2*rad*sy))
  }
  x.setLineJoin(.round); x.setFillColor(c(orange)); x.setStrokeColor(c(orange)); x.setLineWidth(r*0.14)
  for s in [CGFloat(-1), 1] {
    x.move(to: P(a+s*r*0.915, b+r*0.10)); x.addLine(to: P(a+s*r*0.83, b+r*1.12)); x.addLine(to: P(a+s*r*0.20, b+r*0.88))
    x.closePath(); x.drawPath(using: .fillStroke)
  }
  disc(a, b, r, orange); disc(a, b, r*(simple ? 0.70 : 0.66), ink)
  for s in [CGFloat(-1), 1] {
    if simple { disc(a+s*r*0.29, b, r*0.19, cream, 1.35) }
    else { disc(a+s*r*0.27, b+r*0.02, r*0.17, cream, 1.2); disc(a+s*r*0.27+r*0.04, b+r*0.01, r*0.075, ink, 1.7) }
  }
}
/// Cat O + Neko, with GAMES spaced out to the same width as Neko. 773 x 336 layout.
let layout = CGSize(width: 773, height: 336)
func wordmark(_ x: CGContext, _ fg: UInt32) {
  let base: CGFloat = 124
  cat(x, 118, base+78, 88)
  let neko = line("Neko", 230, fg, 0), nb = CTLineGetBoundsWithOptions(neko, .useGlyphPathBounds)
  let left: CGFloat = 232
  x.textPosition = P(left - nb.minX, base); CTLineDraw(neko, x)
  let plain = CTLineGetBoundsWithOptions(line("GAMES", 76, orange, 0), .useGlyphPathBounds)
  let games = line("GAMES", 76, orange, (nb.width - plain.width)/4)
  x.textPosition = P(left - plain.minX, 32); CTLineDraw(games, x)
}
func icon(_ x: CGContext, _ s: CGFloat, background: Bool, simple: Bool) {
  if background { x.setFillColor(c(dark)); x.fill(CGRect(x: 0, y: 0, width: s, height: s)) }
  let r = s * (background ? 0.33 : 0.455)
  cat(x, s/2, s/2 - r*0.095, r, simple: simple)
}

for (name, fg) in [("oneko_GAMES", white), ("oneko_GAMES_on_light", ink)] {
  png("res/logo/\(name).png", 1546, 672) { $0.scaleBy(x: 2, y: 2); wordmark($0, fg) }
  var box = CGRect(origin: .zero, size: layout)
  let p = CGContext(URL(fileURLWithPath: "res/logo/\(name).pdf") as CFURL, mediaBox: &box, nil)!
  p.beginPDFPage(nil); wordmark(p, fg); p.endPDFPage(); p.closePDF()
}
png("res/logo/logo_rect.png", 1024, 1024) { icon($0, 1024, background: true, simple: false) }
for (n, s) in [("apple-touch-icon", 180), ("android-chrome-192x192", 192), ("android-chrome-512x512", 512)] {
  png("res/icon/\(n).png", s, s) { icon($0, CGFloat(s), background: true, simple: false) }
}
for s in [16, 32] { png("res/icon/favicon-\(s)x\(s).png", s, s) { icon($0, CGFloat(s), background: false, simple: true) } }

// favicon.ico holds both small sizes as PNGs
var head = Data([0, 0, 1, 0, 2, 0]), body = Data()
for s in [16, 32] {
  let d = try! Data(contentsOf: URL(fileURLWithPath: "res/icon/favicon-\(s)x\(s).png"))
  head.append(contentsOf: [UInt8(s), UInt8(s), 0, 0, 1, 0, 32, 0])
  for v in [UInt32(d.count), UInt32(6 + 32 + body.count)] { withUnsafeBytes(of: v.littleEndian) { head.append(contentsOf: $0) } }
  body.append(d)
}
try! (head + body).write(to: URL(fileURLWithPath: "res/icon/favicon.ico"))
