#!/usr/bin/env swift
// Regenerate osx/Puzzles.icns: redraws the collage of Pattern, Net, Fifteen and
// Cube at high resolution, and keeps the existing hand-made 16, 32, 48 and
// 128 pixel images byte for byte. Run as: swift osx/make-icon.swift
import AppKit

// Coordinates are the pixels of the original 128x128 image, y down.
let S = 8, N = 128 * S
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
func context(_ buf: UnsafeMutableRawPointer?) -> CGContext {
  CGContext(data: buf, width: N, height: N, bitsPerComponent: 8, bytesPerRow: N*4, space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}
func col(_ v: Int) -> CGColor {
  CGColor(colorSpace: cs, components: [CGFloat((v>>16)&255)/255, CGFloat((v>>8)&255)/255, CGFloat(v&255)/255, 1])!
}
let out = context(nil)
/// Clamp a fade factor. Each one needs it before two are multiplied.
func ramp(_ v: Double) -> Double { max(0, min(1, v)) }
/// Draw into a fresh layer, fade it by `alpha` (given in icon units), and composite.
func layer(_ alpha: ((Double, Double) -> Double)? = nil, _ draw: (CGContext) -> Void) {
  var px = [UInt8](repeating: 0, count: N*N*4)
  px.withUnsafeMutableBytes { raw in
    let c = context(raw.baseAddress)
    c.translateBy(x: 0, y: CGFloat(N)); c.scaleBy(x: CGFloat(S), y: -CGFloat(S))
    draw(c)
    if let alpha = alpha {
      let p = raw.bindMemory(to: UInt8.self)
      for y in 0..<N { for x in 0..<N {
        let a = max(0, min(1, alpha((Double(x)+0.5)/Double(S), (Double(y)+0.5)/Double(S))))
        if a < 1 { let i = (y*N+x)*4; for k in 0..<4 { p[i+k] = UInt8(Double(p[i+k])*a) } }
      } }
    }
    out.draw(c.makeImage()!, in: CGRect(x: 0, y: 0, width: N, height: N))
  }
}
func rect(_ c: CGContext, _ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ v: Int) {
  c.setFillColor(col(v)); c.fill(CGRect(x: x0, y: y0, width: x1-x0, height: y1-y0))
}
func poly(_ c: CGContext, _ pts: [(CGFloat, CGFloat)], _ v: Int) {
  c.setFillColor(col(v)); c.beginPath(); c.move(to: CGPoint(x: pts[0].0, y: pts[0].1))
  for p in pts.dropFirst() { c.addLine(to: CGPoint(x: p.0, y: p.1)) }
  c.closePath(); c.fillPath()
}
func line(_ c: CGContext, _ a: (CGFloat, CGFloat), _ b: (CGFloat, CGFloat), _ w: CGFloat, _ v: Int) {
  c.setStrokeColor(col(v)); c.setLineWidth(w); c.setLineCap(.square)
  c.move(to: CGPoint(x: a.0, y: a.1)); c.addLine(to: CGPoint(x: b.0, y: b.1)); c.strokePath()
}
func cyanWires(_ c: CGContext) {
  // black casing first, then the cyan core
  for (w, v) in [(CGFloat(3), 0x000000), (CGFloat(1), 0x00ffff)] {
    c.setFillColor(col(v))
    let h = w/2
    c.fill(CGRect(x: 110.5-h, y: 24, width: w, height: 46))
    c.fill(CGRect(x: 55, y: 49.5-h, width: 55.5+h, height: w))
    c.fill(CGRect(x: 78.5-h, y: 49.5-h, width: w, height: 20.5+h))
  }
  rect(c, 110, 49, 111, 50, 0x00ffff); rect(c, 78, 49, 79, 50, 0x00ffff)
}

// Net
layer { c in
  rect(c, 50, 0, 128, 76, 0xc0c0c0)
  rect(c, 95, 0, 128, 76, 0x888888)          // locked squares
  rect(c, 94, 0, 95, 76, 0x515151); rect(c, 50, 33, 126, 34, 0x515151)
  rect(c, 50, 16, 80, 19, 0x000000); rect(c, 77, 16, 80, 33, 0x000000)   // unpowered wire
  cyanWires(c)
  rect(c, 102, 9, 118, 25, 0x000000); rect(c, 103, 10, 117, 24, 0x00ffff)
  rect(c, 50, 0, 128, 3, 0x000000); rect(c, 125, 0, 128, 76, 0x000000)
  rect(c, 50, 1, 127, 2, 0xff0000); rect(c, 126, 1, 127, 76, 0xff0000)
}
// Fifteen
layer { c in
  c.clip(to: CGRect(x: 0, y: 50, width: 68, height: 78))
  rect(c, 0, 50, 68, 128, 0xc0c0c0)
  for ty in [CGFloat(30), 78, 126] { for tx in [CGFloat(-46), 2, 50] {
    let x1 = tx+48, y1 = ty+48
    poly(c, [(tx,ty), (x1,ty), (x1-2,ty+2), (tx+2,ty+2), (tx+2,y1-2), (tx,y1)], 0xf1f1f1)
    poly(c, [(x1,ty), (x1,y1), (tx,y1), (tx+2,y1-2), (x1-2,y1-2), (x1-2,ty+2)], 0x929292)
  } }
  // the digit 7, centred on its tile
  let f = CTFontCreateWithName("Helvetica" as CFString, 15.5, nil)
  var ch: [UniChar] = [55], g: [CGGlyph] = [0]
  CTFontGetGlyphsForCharacters(f, &ch, &g, 1)
  var b = CGRect.zero; CTFontGetBoundingRectsForGlyphs(f, .horizontal, g, &b, 1)
  c.saveGState(); c.translateBy(x: 25.5, y: 102); c.scaleBy(x: 1, y: -1)
  var t = CGAffineTransform(translationX: -b.midX, y: -b.midY)
  c.addPath(CTFontCreatePathForGlyph(f, g[0], &t)!); c.setFillColor(col(0)); c.fillPath()
  c.restoreGState()
}
// Cube: the blue squares around it, fading into the neighbouring games
layer({ x, y in ramp((x-60)/5) * ramp((y-78)/3 + (x >= 64 ? 1 : 0)) }) { c in rect(c, 60, 78, 64.5, 128, 0x0000ff) }
layer({ x, y in (y-58)/6 }) { c in rect(c, 79, 58, 125, 64, 0x0000ff) }
layer { c in
  rect(c, 112, 64, 127, 80, 0x0000ff)
  rect(c, 64, 112, 127, 128, 0x0000ff)
  rect(c, 64, 64, 112, 112, 0xc0c0c0)
  poly(c, [(112,64), (127,79), (127,127), (112,112)], 0xc0c0c0)
  line(c, (64.5,112.5), (112.5,112.5), 1, 0); line(c, (112.5,64.5), (112.5,112.5), 1, 0)
  line(c, (64.5,64.5), (112.5,64.5), 1, 0);   line(c, (64.5,64.5), (64.5,112.5), 1, 0)
  line(c, (112.5,64.5), (127,79), 1, 0);      line(c, (112.5,112.5), (127,127), 1, 0)
  line(c, (64.5,112.5), (80,128), 1, 0)
  rect(c, 127, 0, 128, 128, 0x000000); rect(c, 64, 127, 128, 128, 0x000000)
}
// Net's two drops fade out over the top of the cube
layer({ x, y in y < 65 ? 0 : (70-y)/5 }) { c in c.clip(to: CGRect(x: 70, y: 65, width: 45, height: 6)); cyanWires(c) }
// Pattern, soft along its right and lower edges
layer({ x, y in ramp((69.5-x)/9) * ramp((69.5-y)/9) }) { c in
  rect(c, 0, 0, 70, 70, 0x393939)
  let xs: [(CGFloat, CGFloat)] = [(3,25), (26,49), (50,73)]
  let v = [[0x000000,0x000000,0x000000], [0x000000,0x000000,0xfefefe], [0xfefefe,0x6d6d6d,0x6d6d6d]]
  for (j, y) in xs.enumerated() { for (i, x) in xs.enumerated() { rect(c, x.0, y.0, x.1, y.1, v[j][i]) } }
}

let master = out.makeImage()!
func png(_ n: Int) -> Data {
  let c = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.interpolationQuality = .high; c.draw(master, in: CGRect(x: 0, y: 0, width: n, height: n))
  return NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
}
func bigEndian(_ n: Int) -> Data { Data([24, 16, 8, 0].map { UInt8((n >> $0) & 255) }) }

// An .icns file is "icns", its length, then (type, length, data) entries.
let icns = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Puzzles.icns")
let old = try! Data(contentsOf: icns)
// The hand-made images and their masks: 16, 32, 48 and 128 pixels.
let keep = ["is32", "s8mk", "il32", "l8mk", "ih32", "h8mk", "it32", "t8mk"]
var body = Data()
var at = 8
while at + 8 <= old.count {
  let type = String(decoding: old[at..<at+4], as: UTF8.self)
  let length = old[at+4..<at+8].reduce(0) { $0 << 8 | Int($1) }
  if length < 8 || at + length > old.count { fatalError("\(icns.path) is damaged") }
  if keep.contains(type) { body += old[at..<at+length] }
  at += length
}
for (type, n) in [("ic11", 32), ("ic12", 64), ("ic13", 256), ("ic08", 256),
                  ("ic14", 512), ("ic09", 512), ("ic10", 1024)] {
  let data = png(n)
  body += Data(type.utf8) + bigEndian(data.count + 8) + data
}
try! (Data("icns".utf8) + bigEndian(body.count + 8) + body).write(to: icns)
print("wrote \(icns.path)")
