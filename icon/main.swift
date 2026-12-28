// Cuts the app icon from the same paper as the artwork: a wooden crate with three prints standing in it.
import AppKit

let g = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
g.translateBy(x: 0, y: 1024); g.scaleBy(x: 1, y: -1)
// iPhone icons are a full square, because iOS rounds the corners itself.
if CommandLine.arguments.contains("--square") { g.scaleBy(x: 1024 / 824, y: 1024 / 824); g.translateBy(x: -100, y: -100) }
else { g.addPath(CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 186, cornerHeight: 186, transform: nil)); g.clip() }
let i = Ink(g, seed: "crate")
let night = hex(0x22201D), clay = hex(0xD8623F), cream = hex(0xE9DEC8), ochre = hex(0xDDA23F), moss = hex(0x6C7558)
g.setFillColor(night); g.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))

i.cut(i.box(282, 276, 270, 420, turn: -7), moss)
i.cut(i.box(486, 246, 278, 440, turn: 6), cream)
let front = i.box(366, 316, 284, 400, turn: -1.5)
i.cut(front, clay)
i.inside(front) { i.cut(i.disc(560, 420, 66), cream); i.cut([pt(340, 560), pt(520, 450), pt(680, 590), pt(680, 740), pt(340, 740)], night) }
for k in 0..<3 { i.cut(i.box(232, 552 + Double(k) * 96, 560, 76, turn: [0.6, -0.5, 0.4][k]), ochre) }
for x in [252.0, 706] { i.cut(i.box(x, 536, 66, 300), hex(0xB67F2B)) }
for x in [285.0, 739] { for k in 0..<3 { i.cut(i.disc(x, 590 + Double(k) * 96, 11), night) } }
try NSBitmapImageRep(cgImage: g.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(filePath: CommandLine.arguments[1]))
