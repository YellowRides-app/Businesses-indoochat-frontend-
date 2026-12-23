// Draws the IndooChat Business logo and writes every icon / launch image for iOS and Android.
// Run from the project folder:  swift tool/make_icons.swift
// Same geometry and colours as lib/core/widgets/brand_logo.dart.
import AppKit

func rgb(_ hex: Int) -> CGColor {
  CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}

/// `tile`: corner radius as a fraction of the side; 0 = full square (iOS rounds app icons itself).
func logo(px: Int, corner: CGFloat, opaque: Bool) -> Data {
  let s = CGFloat(px)
  let space = CGColorSpace(name: CGColorSpace.sRGB)!
  let alpha = opaque ? CGImageAlphaInfo.noneSkipLast : CGImageAlphaInfo.premultipliedLast
  let c = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: alpha.rawValue)!
  c.translateBy(x: 0, y: s); c.scaleBy(x: 1, y: -1) // y down, as in Flutter
  let box = CGRect(x: 0, y: 0, width: s, height: s)
  c.saveGState()
  if corner > 0 { c.addPath(CGPath(roundedRect: box, cornerWidth: s * corner, cornerHeight: s * corner, transform: nil)); c.clip() }
  let g = CGGradient(colorsSpace: space, colors: [rgb(0x0B6E69), rgb(0x134E4A), rgb(0x073B4C)] as CFArray, locations: [0, 0.45, 1])!
  c.drawLinearGradient(g, start: .zero, end: CGPoint(x: s, y: s), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
  c.restoreGState()

  let m = CGPoint(x: s / 2, y: s / 2), r = s * 0.2825
  func rad(_ d: CGFloat) -> CGFloat { d * .pi / 180 }
  let ring = CGMutablePath()
  ring.addArc(center: m, radius: r, startAngle: rad(-17), endAngle: rad(118.8), clockwise: false)
  ring.addLine(to: CGPoint(x: m.x - s * 0.278, y: m.y + s * 0.2825))
  ring.addArc(center: m, radius: r, startAngle: rad(148.8), endAngle: rad(289.7), clockwise: false)
  c.addPath(ring)
  c.setStrokeColor(rgb(0xFFFFFF)); c.setLineWidth(s * 0.0755); c.setLineCap(.round); c.setLineJoin(.round); c.strokePath()
  let d = s * 0.058
  c.setFillColor(rgb(0xF4A62A))
  c.fillEllipse(in: CGRect(x: m.x + s * 0.2096 - d, y: m.y - s * 0.2 - d, width: 2 * d, height: 2 * d))
  return NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
}

func write(_ data: Data, _ path: String) {
  try! FileManager.default.createDirectory(atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
  try! data.write(to: URL(fileURLWithPath: path))
}

let ios = "ios/Runner/Assets.xcassets"
for (name, px) in [
  ("20x20@1x", 20), ("20x20@2x", 40), ("20x20@3x", 60), ("29x29@1x", 29), ("29x29@2x", 58), ("29x29@3x", 87),
  ("40x40@1x", 40), ("40x40@2x", 80), ("40x40@3x", 120), ("60x60@2x", 120), ("60x60@3x", 180),
  ("76x76@1x", 76), ("76x76@2x", 152), ("83.5x83.5@2x", 167), ("1024x1024@1x", 1024),
] { write(logo(px: px, corner: 0, opaque: true), "\(ios)/AppIcon.appiconset/Icon-App-\(name).png") }
for (suffix, px) in [("", 120), ("@2x", 240), ("@3x", 360)] {
  write(logo(px: px, corner: 0.21, opaque: false), "\(ios)/LaunchImage.imageset/LaunchImage\(suffix).png")
}
let res = "android/app/src/main/res"
for (d, px) in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)] {
  write(logo(px: px, corner: 0.21, opaque: false), "\(res)/mipmap-\(d)/ic_launcher.png")
}
