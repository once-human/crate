import CoreGraphics
import CoreText
import Foundation

/// Small, repeatable random numbers, so a project's artwork never changes between launches.
struct Dice {
    var state: UInt64
    init(_ text: String) { state = text.utf8.reduce(14695981039346656037) { ($0 ^ UInt64($1)) &* 1099511628211 } | 1; for _ in 0..<4 { _ = roll() } }
    mutating func roll() -> Double {
        state ^= state << 13; state ^= state >> 7; state ^= state << 17
        return Double(state >> 11) / Double(1 << 53)
    }
    mutating func roll(_ r: ClosedRange<Double>) -> Double { r.lowerBound + roll() * (r.upperBound - r.lowerBound) }
    mutating func int(_ r: ClosedRange<Int>) -> Int { r.lowerBound + Int(roll() * Double(r.count)) % r.count }
    mutating func chance(_ p: Double) -> Bool { roll() < p }
}

typealias P = CGPoint
func pt(_ x: Double, _ y: Double) -> P { P(x: x, y: y) }
func hex(_ h: Int) -> CGColor { CGColor(srgbRed: Double(h >> 16 & 255) / 255, green: Double(h >> 8 & 255) / 255, blue: Double(h & 255) / 255, alpha: 1) }
private func rad(_ d: Double) -> Double { d * .pi / 180 }

/// Coloured paper and scissors. Shapes have no outlines: edges are cut a little unevenly, and the ink prints a little dry.
/// Everything is made on an 800 × 1000 page with the origin at the top left.
final class Ink {
    let g: CGContext
    let name: String
    var dice: Dice
    let paper: CGColor, a: CGColor, b: CGColor, c: CGColor     // the page, then three papers from loudest to quietest
    static let page = CGSize(width: 800, height: 1000)

    private static let sets: [(Int, Int, Int, Int)] = [
        (0xE4D8C0, 0xC9502F, 0x24211D, 0xD9A23C), (0xBF4E31, 0xEBDDC5, 0x2A1713, 0xE7A58C), (0x22201D, 0xD8623F, 0xE4D8C0, 0x6C7558),
        (0x59613F, 0xE8DCC3, 0x20231A, 0xE0A23F), (0x2C445B, 0xE9DCC4, 0xE07355, 0x121E2A), (0xD09A3A, 0x27201A, 0xECE0C8, 0xB23F28),
        (0xA6AE93, 0x25281F, 0xBF4A2D, 0xEBE1CC), (0xDDB6A5, 0x2B1F2B, 0xBE3F2B, 0xF0E3D0), (0x2A2530, 0xE2A08A, 0xEADFCB, 0x8C3B33),
        (0x1F3A38, 0xE3D6BC, 0xD9843B, 0x5F8A7C)]

    init(_ context: CGContext, seed: String) {
        g = context; name = seed; dice = Dice(seed)
        let p = Self.sets[dice.int(0...(Self.sets.count - 1))]
        (paper, a, b, c) = (hex(p.0), hex(p.1), hex(p.2), hex(p.3))
        g.setFillColor(paper); g.fill(CGRect(origin: .zero, size: Self.page))
    }

    // MARK: Outlines to cut along

    func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, turn: Double = 0) -> [P] {
        spin([pt(x, y), pt(x + w, y), pt(x + w, y + h), pt(x, y + h)], turn)
    }
    /// Curves are cut in short straight snips, the way scissors do it.
    func disc(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double? = nil, _ from: Double = 0, _ to: Double = 360) -> [P] {
        let ry = ry ?? rx, n = max(5, Int(abs(to - from) / 360 * (15 + rx / 16)))
        var out: [P] = []
        for k in 0...n {
            let mid = k > 0 && k < n, t = (Double(k) + (mid ? dice.roll(-0.22...0.22) : 0)) / Double(n), q = rad(from + (to - from) * t)
            let r = to - from < 360 || mid ? dice.roll(0.988...1.012) : 1
            out.append(pt(x + cos(q) * rx * r, y + sin(q) * ry * r))
        }
        return out
    }
    func bend(_ p: P, _ c1: P, _ c2: P, _ q: P, _ n: Int = 14) -> [P] {
        (0...n).map { k in
            let t = Double(k) / Double(n), u = 1 - t
            let w0 = u * u * u, w1 = 3 * u * u * t, w2 = 3 * u * t * t, w3 = t * t * t
            return pt(w0 * p.x + w1 * c1.x + w2 * c2.x + w3 * q.x, w0 * p.y + w1 * c1.y + w2 * c2.y + w3 * q.y)
        }
    }
    func spin(_ s: [P], _ deg: Double, about o: P? = nil) -> [P] {
        guard deg != 0 else { return s }
        let m = o ?? pt(s.map(\.x).reduce(0, +) / Double(s.count), s.map(\.y).reduce(0, +) / Double(s.count)), k = rad(deg)
        return s.map { p in let x = p.x - m.x, y = p.y - m.y; return pt(m.x + x * cos(k) - y * sin(k), m.y + x * sin(k) + y * cos(k)) }
    }
    /// A ribbon following a line, wider or narrower along the way.
    func ribbon(_ s: [P], _ w: Double, _ w2: Double? = nil) -> [P] {
        var l: [P] = [], r: [P] = []
        for k in s.indices {
            let p = s[max(0, k - 1)], q = s[min(s.count - 1, k + 1)], d = max(0.001, hypot(q.x - p.x, q.y - p.y))
            let half = (w + ((w2 ?? w) - w) * Double(k) / Double(max(1, s.count - 1))) / 2 * dice.roll(0.97...1.03)
            let nx = -(q.y - p.y) / d * half, ny = (q.x - p.x) / d * half
            l.append(pt(s[k].x + nx, s[k].y + ny)); r.append(pt(s[k].x - nx, s[k].y - ny))
        }
        return l + r.reversed()
    }

    // MARK: Cutting and printing

    func path(_ s: [P]) -> CGPath { let p = CGMutablePath(); if s.count > 2 { p.addLines(between: s); p.closeSubpath() }; return p }

    func cut(_ s: [P], _ col: CGColor) {
        // Long edges drift slightly instead of running ruler straight.
        var out: [P] = []
        for (p, q) in zip(s, s.dropFirst() + [s[0]]) {
            out.append(p)
            let d = hypot(q.x - p.x, q.y - p.y)
            if d > 150 { for t in [0.36, 0.7] { let o = dice.roll(-2.6...2.6); out.append(pt(p.x + (q.x - p.x) * t - (q.y - p.y) / d * o, p.y + (q.y - p.y) * t + (q.x - p.x) / d * o)) } }
        }
        press(path(out), col)
    }
    func press(_ shape: CGPath, _ col: CGColor) {
        g.saveGState(); g.addPath(shape); g.clip()
        g.setFillColor(col); g.fill(shape.boundingBox)
        // Dry ink: tiny flecks where the paper shows through, gathered in patches.
        let box = shape.boundingBox.intersection(CGRect(origin: .zero, size: Self.page))
        if !box.isNull {
            g.setFillColor(paper.copy(alpha: 0.5)!)
            let patches = min(26, Int(box.width * box.height / 9000) + 1)
            for _ in 0..<patches {
                let x = box.minX + dice.roll() * box.width, y = box.minY + dice.roll() * box.height, spread = dice.roll(18...80)
                for _ in 0..<dice.int(6...24) {
                    let q = dice.roll(0...6.28), d = dice.roll() * spread, r = dice.roll(0.5...1.9)
                    g.fillEllipse(in: CGRect(x: x + cos(q) * d, y: y + sin(q) * d, width: r * dice.roll(1...2.4), height: r))
                }
            }
        }
        g.restoreGState()
    }
    /// Whatever is drawn here only shows inside the shape.
    func inside(_ s: [P], _ draw: () -> Void) { g.saveGState(); g.addPath(path(s)); g.clip(); draw(); g.restoreGState() }
    func strip(_ p: P, _ q: P, _ w: Double, _ col: CGColor) { cut(ribbon([p, q], w), col) }

    /// One letter, set as large as the page likes.
    func letter(_ text: String, _ face: String, height: Double, at o: P, turn: Double = 0, _ col: CGColor) {
        let font = CTFontCreateWithName(face as CFString, 1000, nil)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]))
        let whole = CGMutablePath()
        for run in CTLineGetGlyphRuns(line) as! [CTRun] {
            let n = CTRunGetGlyphCount(run); var ids = [CGGlyph](repeating: 0, count: n), at = [CGPoint](repeating: .zero, count: n)
            CTRunGetGlyphs(run, CFRange(), &ids); CTRunGetPositions(run, CFRange(), &at)
            for k in 0..<n { if let p = CTFontCreatePathForGlyph(font, ids[k], nil) { whole.addPath(p, transform: CGAffineTransform(translationX: at[k].x, y: 0)) } }
        }
        let b = whole.boundingBox, s = height / max(1, b.height)
        var t = CGAffineTransform(translationX: o.x, y: o.y).rotated(by: rad(turn)).scaledBy(x: s, y: -s).translatedBy(x: -b.midX, y: -b.midY)
        if let p = whole.copy(using: &t) { press(p, col) }
    }
    /// The fibres of the page, over everything.
    func finish() {
        for k in 0..<1500 {
            g.setFillColor((k % 2 == 0 ? hex(0xFFFFFF) : hex(0x000000)).copy(alpha: dice.roll(0.02...0.075))!)
            let r = dice.roll(0.6...2); g.fillEllipse(in: CGRect(x: dice.roll() * 800, y: dice.roll() * 1000, width: r * 1.6, height: r))
        }
    }
}
