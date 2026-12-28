import CoreGraphics
import Foundation

/// Picks a subject from what a project is, then draws it. Same project, same drawing, every time.
enum Artwork {
    typealias Subject = (words: [String], draw: (Ink) -> Void)

    /// Checked in order: the first match wins, so put specific words before general ones.
    static let subjects: [Subject] = [
        (["1618", "golden", "fibonacci"], spiral),
        (["snake"], snake), (["meow", "tindog", " cat ", " dog "], cat),
        (["watch", "fob", "bsw0", "wearable"], watch),
        (["pixelos", "lineage", "local manifests", "rom for"], phone),
        (["kernel", "vendor xiaomi", "device xiaomi", "hardware xiaomi", "firmware", "chip"], chip),
        (["garment", "mortals", "apparel", "drip", "fashion"], garment),
        (["voice", "speech", "play my", "split", "music", "audio", "sound"], wave),
        (["search engine", "geolead", "scraper"], pins),
        (["figma", "fignotes", "art agent", "illustration", "designer", "brand", "drafter", "studio"], pen),
        (["via ", "viarides", "ride", "commuter", "bus", "nh48", "highway"], road),
        (["detection", "recognition", "headtrack", "attendify", "glasses", "evoframe"], eye),
        (["agent", "gpt", "llama", "assistant", "copilot", "claude", " ai ", "ai powered", "friday", "llm", "workflows"], mind),
        ([" arch ", "archos", "archiso", "arch linux"], mountain),
        (["hyprland", "nook", "dotfiles", "impulse", "smov", "desk", "shell", "desktop"], windows),
        (["bventy", "event", "anvaya", "foss", "thistoric"], theatre),
        (["legal", "contract", "blueprint", "license"], contract),
        (["auth", "login", "useraccounts", "identity", "openhuman"], key),
        (["shelf", "buyers", "bazaar", "bazar", "store", "shop", "leads"], market),
        (["moodle", "headfirst", "sem2", "placement", "alumini", "alumni", "sih", "unfold", "blog", "docs"], books),
        (["ecohub", "gift", "govind"], plant),
        (["social", "webhook", "message", "chat"], plane),
        (["hast", "tree", " graph", " rust "], tree),
        (["portfolio", "pfolio", ".com", "onkaryaglewad"], person),
        (["profile", "personal", "onkar", "khushi", "avatar", "ready player", "human"], portrait),
        (["mysql", "storage", "server", "backend", " api ", "django"], database),
        (["site", "web", "landing", "wix", "twentytwenty", "starter"], page),
    ]

    static func subject(for repo: Repo) -> (Ink) -> Void {
        let name = " " + repo.name.lowercased().replacing(/[-_.]+/, with: " ") + " "
        let about = " " + (repo.description ?? "").lowercased() + " "
        if let hit = subjects.first(where: { $0.words.contains { name.contains($0) } }) { return hit.draw }
        if let hit = subjects.first(where: { $0.words.contains { about.contains($0) } }) { return hit.draw }
        if repo.isFork && repo.language == nil { return portrait }      // forked profile pages
        return letterform
    }

    private static let cache: NSCache<NSString, CGImage> = { let c = NSCache<NSString, CGImage>(); c.countLimit = 70; return c }()

    static func image(for repo: Repo, width: Int = 480) -> CGImage? {
        let id = "\(repo.id)@\(width)" as NSString
        if let hit = cache.object(forKey: id) { return hit }
        guard let img = render(seed: repo.name, width: width, subject(for: repo)) else { return nil }
        cache.setObject(img, forKey: id); return img
    }
    static func cached(_ repo: Repo, width: Int) -> CGImage? { cache.object(forKey: "\(repo.id)@\(width)" as NSString) }

    static func render(seed: String, width: Int, _ draw: (Ink) -> Void) -> CGImage? {
        let height = width * 5 / 4, s = Double(width) / 800
        guard let g = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        g.translateBy(x: 0, y: Double(height)); g.scaleBy(x: s, y: -s); g.interpolationQuality = .high
        let ink = Ink(g, seed: seed); draw(ink); ink.finish()
        return g.makeImage()
    }

    // MARK: Subjects

    /// Kernels and drivers: a die with its legs running off the page.
    static func chip(_ i: Ink) {
        let s = i.dice.roll(330...520), x = i.dice.roll(120...(690 - s)), y = i.dice.roll(150...(860 - s)), n = i.dice.int(4...6), hot = i.dice.int(0...(n - 1)), side = i.dice.chance(0.5)
        for k in 0..<n {
            let t = s * (Double(k) + 0.5) / Double(n), w = s / Double(n) * 0.46, bent = i.dice.roll(60...150), c = k == hot ? i.a : i.b
            if side {
                i.cut(i.box(x + t - w / 2, -10, w, y + 20), c); i.cut(i.box(x + t - w / 2, y + s - 10, w, 1010 - y - s), c)
            } else {
                i.cut(i.box(-10, y + t - w / 2, x + 20, w), c)
                i.cut([pt(x + s - 10, y + t - w / 2), pt(x + s + 40, y + t - w / 2), pt(x + s + 40 + bent, y + t - w / 2 + bent), pt(820, y + t - w / 2 + bent), pt(820, y + t + w / 2 + bent), pt(x + s + 30 + bent, y + t + w / 2 + bent), pt(x + s + 30, y + t + w / 2), pt(x + s - 10, y + t + w / 2)], c)
            }
        }
        i.cut(i.box(x, y, s, s, turn: i.dice.roll(-2...2)), i.c)
        let m = i.dice.int(2...3), u = s * 0.72 / Double(m)
        for r in 0..<m { for q in 0..<m {
            let bx = x + s * 0.14 + Double(q) * u, by = y + s * 0.14 + Double(r) * u, v = i.dice.roll()
            if v > 0.72 { i.cut(i.disc(bx + u * 0.45, by + u * 0.45, u * 0.4), i.a) } else if v > 0.28 { i.cut(i.box(bx, by, u * 0.88, u * 0.88, turn: i.dice.roll(-3...3)), v > 0.5 ? i.paper : i.b) }
            else { for z in 0..<3 { i.cut(i.box(bx, by + Double(z) * u * 0.3, u * 0.88, u * 0.17), i.b) } }
        } }
    }

    /// ROMs: a phone made of the layers inside it, fanned like cards.
    static func phone(_ i: Ink) {
        let cols = [i.b, i.c, i.a], lean = i.dice.roll(9...15)
        for k in 0..<3 {
            let q = i.spin(i.box(250 + Double(k) * 40, 170 + Double(k) * 26, 350, 690), -lean + Double(k) * lean, about: pt(400, 980)); i.cut(q, cols[k])
            if k == 2 { i.inside(q) {
                i.cut(i.disc(505, 830, 250), i.b); i.cut(i.disc(505, 830, 150), i.paper); i.cut(i.disc(505, 830, 62), i.a)
                for z in 0..<3 { i.cut(i.box(372, 290 + Double(z) * 62, [250.0, 180, 220][z], 30), i.paper) }
            } }
        }
    }

    /// Watches: a dial too big for the page.
    static func watch(_ i: Ink) {
        let x = i.dice.roll(170...640), y = i.dice.roll(420...680), r = i.dice.roll(370...450)
        i.cut(i.box(x - r * 0.52, -20, r * 1.04, 1040, turn: i.dice.roll(-7...7)), i.c)
        i.cut(i.disc(x, y, r), i.b); i.cut(i.disc(x, y, r * 0.86), i.paper)
        let from = i.dice.roll(0...360); i.cut([pt(x, y)] + i.disc(x, y, r * 0.86, nil, from, from + i.dice.roll(60...150)), i.a)
        for k in 0..<12 { let q = Double(k) * 30 * .pi / 180, l = k % 3 == 0 ? 0.6 : 0.7
            i.strip(pt(x + cos(q) * r * l, y + sin(q) * r * l), pt(x + cos(q) * r * 0.79, y + sin(q) * r * 0.79), k % 3 == 0 ? 34 : 15, i.b) }
        let h = i.dice.roll(0...6.28); i.cut(i.ribbon([pt(x - cos(h) * 60, y - sin(h) * 60), pt(x + cos(h) * r * 0.56, y + sin(h) * r * 0.56)], 40, 22), i.b)
        i.cut(i.ribbon([pt(x - cos(h + 2.1) * 80, y - sin(h + 2.1) * 80), pt(x + cos(h + 2.1) * r * 0.76, y + sin(h + 2.1) * r * 0.76)], 22, 9), i.b); i.cut(i.disc(x, y, 34), i.c)
    }

    /// Arch: the mountain in the name.
    static func mountain(_ i: Ink) {
        let p = i.dice.roll(300...520), top = i.dice.roll(190...330), sx = i.dice.roll(90...700)
        i.cut(i.disc(sx, top + i.dice.roll(-40...150), i.dice.roll(110...180)), i.a)
        let q = p + (p > 400 ? -1 : 1) * i.dice.roll(260...330); i.cut([pt(q, top + 230), pt(q + 420, 1010), pt(q - 420, 1010)], i.c)
        let l = pt(p - 470, 1010), r = pt(p + 470, 1010), ridge = [pt(p, top), pt(p + 34, top + 190), pt(p - 26, top + 330), pt(p + 60, top + 520), pt(p + 10, 1010)]
        i.cut([pt(p, top), r, l], i.b); i.cut(ridge + [r], i.paper); i.cut([pt(p + 34, top + 190), pt(p + 120, top + 205), pt(p + 105, top + 330), pt(p + 190, top + 400), pt(p + 60, top + 520), pt(p - 26, top + 330)], i.c)
        for k in 0..<i.dice.int(2...4) { let y = 850 + Double(k) * 46; i.cut(i.box(i.dice.roll(-60...420), y, i.dice.roll(200...520), 17), k == 1 ? i.a : i.c) }
    }

    /// Desktops: a tiling window manager, tiled.
    static func windows(_ i: Ink) {
        var left = i.dice.int(5...8)
        let gap = 13.0
        func split(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ depth: Int) {
            if depth > 0 && left > 0 && (depth > 3 || i.dice.chance(0.8)) && max(w, h) > 230 {
                left -= 1; let t = [0.382, 0.5, 0.618][i.dice.int(0...2)]
                if w * 1.15 > h { split(x, y, w * t, h, depth - 1); split(x + w * t, y, w * (1 - t), h, depth - 1) } else { split(x, y, w, h * t, depth - 1); split(x, y + h * t, w, h * (1 - t), depth - 1) }
                return
            }
            let q = i.box(x + gap, y + gap, w - 2 * gap, h - 2 * gap), v = i.dice.int(0...5), base = [i.a, i.b, i.c, i.b, i.c, i.a][v]; i.cut(q, base)
            i.inside(q) { switch v {
                case 0: i.cut(i.disc(x + w * 0.72, y + h, min(w, h) * 0.62), i.paper)
                case 1, 2: var r = y + 48; while r < y + h - 36 { i.cut(i.box(x + 38 + Double(i.dice.int(0...2)) * 26, r, w * i.dice.roll(0.2...0.6), 13), i.dice.chance(0.2) ? i.a : i.paper); r += 34 }
                case 3: i.cut([pt(x, y + h), pt(x + w, y + h * 0.35), pt(x + w, y + h)], i.c)
                case 4: for z in 0..<5 { let bh = h * i.dice.roll(0.15...0.7); i.cut(i.box(x + w * (0.12 + 0.16 * Double(z)), y + h - gap - bh, w * 0.1, bh), i.b) }
                default: break } }
        }
        split(28, 28, 744, 944, 5)
    }

    /// 1618: the golden rectangle in solid quarter turns.
    static func spiral(_ i: Ink) {
        var x = 91.0, y = 0.0, w = 618.0, h = 1000.0
        let cols = [i.b, i.a, i.c, i.a, i.b, i.c, i.a, i.b, i.c]
        for k in 0..<9 {
            let s = min(w, h); var o = P.zero, from = 0.0, q: [P] = []
            switch k % 4 {
            case 0: q = i.box(x, y, s, s); o = pt(x + s, y + s); from = 180; y += s; h -= s
            case 1: q = i.box(x, y, s, s); o = pt(x + s, y); from = 90; x += s; w -= s
            case 2: q = i.box(x, y + h - s, s, s); o = pt(x, y + h - s); from = 0; h -= s
            default: q = i.box(x + w - s, y, s, s); o = pt(x + w - s, y + s); from = 270; w -= s
            }
            i.cut(q, k % 2 == 0 ? i.paper : i.c); i.cut([o] + i.disc(o.x, o.y, s, nil, from, from + 90), k % 2 == 0 ? cols[k] : k % 4 == 1 ? i.a : i.b)
        }
    }

    /// Clothes: one garment, close enough to feel the cloth.
    static func garment(_ i: Ink) {
        let s = i.dice.roll(1.15...1.5), dx = i.dice.roll(-120...120), dy = i.dice.roll(-30...90), turn = i.dice.roll(-11...11)
        func m(_ v: [P]) -> [P] { i.spin(v.map { pt(400 + ($0.x - 400) * s + dx, 500 + ($0.y - 500) * s + dy) }, turn, about: pt(400, 500)) }
        let long = i.dice.chance(0.45)
        let tee = [pt(318, 200), pt(215, 236), long ? pt(96, 700) : pt(92, 420), long ? pt(182, 722) : pt(196, 470), pt(248, 400), pt(236, 840), pt(564, 840), pt(552, 400), long ? pt(618, 722) : pt(604, 470), long ? pt(704, 700) : pt(708, 420), pt(585, 236), pt(482, 200)]
        let neck = i.bend(pt(482, 200), pt(455, 262), pt(345, 262), pt(318, 200))
        i.cut(m(tee + neck), i.a)
        i.cut(m([pt(552, 400), pt(564, 840), pt(455, 840)] + i.bend(pt(455, 840), pt(500, 700), pt(470, 560), pt(552, 400))), i.c)
        i.cut(m(i.bend(pt(318, 200), pt(345, 262), pt(455, 262), pt(482, 200)) + i.bend(pt(498, 206), pt(460, 292), pt(340, 292), pt(302, 206))), i.b)
        switch i.dice.int(0...2) {
        case 0: i.cut(m(i.disc(400, 520, 92)), i.b); i.cut(m(i.disc(400, 520, 92, nil, 0, 180)), i.paper)
        case 1: for k in 0..<4 { i.cut(m([pt(244, 440 + Double(k) * 92), pt(556, 440 + Double(k) * 92), pt(557, 476 + Double(k) * 92), pt(243, 476 + Double(k) * 92)]), i.b) }
        default: i.cut(m(i.box(424, 380, 88, 104)), i.b); i.cut(m(i.box(424, 380, 88, 22)), i.paper) }
    }

    /// Voices: loud and quiet, side by side.
    static func wave(_ i: Ink) {
        let n = i.dice.int(8...15), w = 860 / Double(n), mid = i.dice.roll(400...600), hot = i.dice.int(2...(n - 3)), f = i.dice.roll(0.35...0.8), ph = i.dice.roll(0...6)
        for k in 0..<n {
            let e = exp(-pow((Double(k) - Double(n) * 0.5) / (Double(n) * 0.33), 2)), h = 60 + 390 * e * (0.45 + 0.55 * abs(sin(Double(k) * f + ph))), x = -20 + Double(k) * w
            i.cut(i.box(x, mid - h, w * 0.7, h), k == hot ? i.a : i.b); i.cut(i.box(x, mid + 12, w * 0.7, h * i.dice.roll(0.35...0.8)), k == hot ? i.b : i.c)
        }
    }

    /// Design tools: a fat pencil halfway through a thought.
    static func pen(_ i: Ink) {
        let flip = i.dice.chance(0.5), t = i.dice.roll(28...50), x = i.dice.roll(230...400), y = i.dice.roll(720...830), w = i.dice.roll(74...104)
        func m(_ v: [P]) -> [P] { flip ? v.map { pt(800 - $0.x, $0.y) } : v }
        switch i.dice.int(0...2) {
        case 0: i.cut(m(i.disc(x + 40, y - 200, 270)), i.c)
        case 1: i.cut(m(i.box(-20, y - 60, 840, 400)), i.c)
        default: i.cut(m([pt(-10, 330), pt(620, 1010), pt(-10, 1010)]), i.c) }
        var line: [P] = []; let loops = i.dice.int(2...4)
        for k in 0...(loops * 16) { let q = Double(k) / 16 * 2 * .pi; line.append(pt(x - 20 - (Double(loops * 16 - k)) * 5.4 + sin(q) * 46, y + 8 + cos(q) * 58 - 58)) }
        i.cut(m(i.ribbon(line, 13, 17)), i.a)
        func r(_ v: [P]) -> [P] { m(i.spin(v, t, about: pt(x, y))) }
        i.cut(r([pt(x, y), pt(x - w, y - 210), pt(x + w, y - 210)]), i.paper); i.cut(r([pt(x, y), pt(x - w * 0.33, y - 70), pt(x + w * 0.33, y - 70)]), i.b)
        i.cut(r(i.box(x - w, y - 1300, w * 0.72, 1100)), i.b); i.cut(r(i.box(x - w * 0.3, y - 1300, w * 0.72, 1112)), i.a); i.cut(r(i.box(x + w * 0.4, y - 1300, w * 0.6, 1100)), i.b)
    }

    /// Rides: one road through town.
    static func road(_ i: Ink) {
        let t = i.dice.roll(-16...16), u = i.dice.roll(150...210)
        for r in -1..<8 { for q in -1..<7 where i.dice.chance(0.72) { i.cut(i.spin(i.box(Double(q) * u + 14, Double(r) * u * 0.82 + 14, u - 28, u * 0.82 - 28), t, about: pt(400, 500)), i.dice.chance(0.14) ? i.c : i.dice.chance(0.5) ? i.b : i.c) } }
        let way = i.bend(pt(i.dice.roll(60...380), 1060), pt(i.dice.roll(-140...300), 640), pt(i.dice.roll(560...1000), 520), pt(i.dice.roll(280...740), -60), 26)
        i.cut(i.ribbon(way, 210, 120), i.paper); i.cut(i.ribbon(way, 158, 84), i.a)
        for k in stride(from: 1, to: 25, by: 3) { i.cut(i.ribbon([way[k], way[k + 1]], 15, 13), i.paper) }
    }

    /// Finding places: land in layers of paper.
    static func pins(_ i: Ink) {
        let cols = [i.c, i.b, i.paper, i.a, i.b], x = i.dice.roll(260...540), y = i.dice.roll(380...620), ph = i.dice.roll(0...6)
        for (k, col) in cols.enumerated() {
            let r = 500 - Double(k) * 98
            i.cut((0..<26).map { z in let q = Double(z) / 26 * 2 * .pi, s = r * (1 + 0.2 * sin(q * 2 + ph + Double(k) * 0.3) + 0.09 * sin(q * 3 + ph * 2)); return pt(x + Double(k) * 13 + cos(q) * s, y + sin(q) * s * 0.9) }, col)
        }
        let p = pt(x + 80, y + 50); i.cut([p] + i.disc(p.x, p.y - 210, 104, nil, 152, 388), i.a); i.cut(i.disc(p.x, p.y - 210, 42), i.paper)
    }

    /// Seeing machines: an eye, very close.
    static func eye(_ i: Ink) {
        let x = i.dice.roll(270...530), y = i.dice.roll(400...600), w = i.dice.roll(470...640), h = w * i.dice.roll(0.5...0.66), t = i.dice.roll(-13...13)
        let lid = i.spin(i.bend(pt(x - w, y), pt(x - w * 0.4, y - h), pt(x + w * 0.4, y - h), pt(x + w, y)) + i.bend(pt(x + w, y), pt(x + w * 0.4, y + h), pt(x - w * 0.4, y + h), pt(x - w, y)), t, about: pt(x, y))
        i.cut(i.spin(i.bend(pt(x - w, y - 30), pt(x - w * 0.4, y - h * 1.5), pt(x + w * 0.5, y - h * 1.5), pt(x + w, y - 30)), t, about: pt(x, y)), i.c); i.cut(lid, i.b)
        let r = h * 0.62
        i.inside(lid) { i.cut(i.disc(x, y, r * 1.12), i.paper); i.cut(i.disc(x, y, r), i.a); i.cut([pt(x, y)] + i.disc(x, y, r, nil, 200, 200 + i.dice.roll(80...160)), i.c); i.cut(i.disc(x, y, r * 0.48), i.b); i.cut(i.box(x + r * 0.1, y - r * 0.5, r * 0.3, r * 0.26, turn: 12), i.paper) }
    }

    /// Assistants: two minds and what they share.
    static func mind(_ i: Ink) {
        let kind = i.dice.int(0...2)
        if kind == 0 {      // two circles, overlapping
            let r = i.dice.roll(230...300), t = i.dice.roll(-50...50) * .pi / 180, d = r * 0.62, p = pt(400 - cos(t) * d, 500 - sin(t) * d), q = pt(400 + cos(t) * d, 500 + sin(t) * d), A = i.disc(p.x, p.y, r), B = i.disc(q.x, q.y, r)
            i.cut(A, i.a); i.cut(B, i.c); i.inside(A) { i.cut(B, i.b) }; i.cut(i.disc(400, 500, 32), i.paper)
        } else if kind == 1 {   // heads in conversation
            for (k, col) in [i.b, i.a].enumerated() {
                let f = k == 0 ? 1.0 : -1.0, ox = k == 0 ? 190.0 : 610, oy = k == 0 ? 60.0 : 190
                func p(_ x: Double, _ y: Double) -> P { pt(ox + f * x, oy + y) }
                i.cut([p(-260, 1000), p(-230, 620)] + i.bend(p(-230, 620), p(-330, 300), p(-120, 60), p(50, 130)) + [p(118, 250), p(112, 320), p(176, 420), p(128, 446), p(140, 492), p(116, 520), p(126, 560), p(84, 606), p(10, 600), p(20, 720), p(120, 1000)], col)
            }
            for k in 0..<3 { i.cut(i.disc(400 + i.dice.roll(-16...16), 250 + Double(k) * 92, [44.0, 28, 16][k]), i.c) }
        } else {        // one idea splitting into many
            let y = i.dice.roll(420...580), n = i.dice.int(4...6)
            for k in 0..<n { let ty = 90 + 820 * Double(k) / Double(n - 1), col = [i.b, i.c, i.b][k % 3]
                i.cut(i.ribbon(i.bend(pt(190, y), pt(430, y), pt(360, ty), pt(840, ty)), 52, 26), col); i.cut(i.disc(i.dice.roll(560...720), ty, i.dice.roll(34...62)), k == n / 2 ? i.a : col) }
            i.cut(i.disc(160, y, 215), i.a); i.cut(i.disc(160, y, 86), i.paper)
        }
    }

    /// Events: the view from the back row.
    static func theatre(_ i: Ink) {
        let x = i.dice.roll(220...580), beams = i.dice.int(1...3)
        for k in 0..<beams { let o = (Double(k) - Double(beams - 1) / 2) * 250; i.cut([pt(x + o * 1.6 - 26, -10), pt(x + o * 1.6 + 26, -10), pt(x + o * 0.4 + 210, 640), pt(x + o * 0.4 - 210, 640)], k == 1 ? i.a : i.c) }
        i.cut(i.disc(x, 640, 330, 74), i.paper); i.cut(i.disc(x, 470, 34), i.b); i.cut([pt(x - 40, 516), pt(x + 40, 516), pt(x + 52, 650), pt(x - 52, 650)], i.b)
        for row in 0..<3 { let r = 62 + Double(row) * 27, y = 740 + Double(row) * 118, off = i.dice.roll(-90...0); var k = 0.0
            while off + k * r * 2.5 < 900 { let hx = off + k * r * 2.5 + i.dice.roll(-10...10), hy = y + i.dice.roll(-20...18), col = i.dice.chance(0.12) ? i.a : row == 1 ? i.c : i.b
                i.cut(i.disc(hx, hy, r * 0.62, r * 0.76), col); i.cut(i.disc(hx, hy + r * 1.75, r * 1.2, r * 1.15, 180, 360) + [pt(hx + r * 1.2, 1010), pt(hx - r * 1.2, 1010)], col); k += 1 } }
    }

    /// Law and contracts: a page and a promise.
    static func contract(_ i: Ink) {
        let t = i.dice.roll(-9...9), o = pt(400, 500)
        i.cut(i.spin(i.box(120, 120, 590, 820), t + 6, about: o), i.c); let sheet = i.spin([pt(100, 90), pt(560, 90), pt(690, 220), pt(690, 910), pt(100, 910)], t, about: o); i.cut(sheet, i.paper == i.a ? i.b : i.a)
        i.cut(i.spin([pt(560, 90), pt(690, 220), pt(560, 220)], t, about: o), i.b)
        for k in 0..<8 { i.cut(i.spin(i.box(160, 280 + Double(k) * 48, k % 4 == 3 ? 220 : i.dice.roll(400...460), 17), t, about: o), i.paper) }
        i.cut(i.disc(560, 790, 128), i.b); i.cut(i.disc(560, 790, 74), i.c)
    }

    /// Sign-in: the key, and only the key.
    static func key(_ i: Ink) {
        let t = i.dice.roll(-62...62), o = pt(400, 500), s = i.dice.roll(0.95...1.25), teeth = i.dice.int(2...4)
        func m(_ v: [P]) -> [P] { i.spin(v.map { pt(400 + ($0.x - 400) * s, 500 + ($0.y - 500) * s) }, t, about: o) }
        if i.dice.chance(0.5) { i.cut(i.box(-10, -10, 410, 1020), i.c) } else { i.cut(i.disc(400, 500, 350), i.c) }
        i.cut(m(i.box(362, 380, 76, 560)), i.a)
        for k in 0..<teeth { i.cut(m(i.box(430, 900 - Double(k) * 84, i.dice.roll(70...150), 48)), i.a) }
        if i.dice.chance(0.5) { i.cut(m(i.disc(400, 250, 205)), i.a); i.cut(m(i.disc(400, 230, 92)), i.b) } else { i.cut(m(i.box(215, 60, 370, 350)), i.a); i.cut(m(i.box(310, 150, 180, 160)), i.b) }
    }

    /// Selling: a striped awning and the day's fruit.
    static func market(_ i: Ink) {
        let n = i.dice.int(4...6), w = 800 / Double(n), h = i.dice.roll(230...330)
        i.cut(i.box(-10, h - 40, 820, 900), i.b)
        for k in 0..<n { let x = Double(k) * w; i.cut([pt(x, -10), pt(x + w, -10), pt(x + w, h)] + i.disc(x + w / 2, h, w / 2, w * 0.42, 0, 180), k % 2 == 0 ? i.a : i.paper) }
        let q = i.dice.int(4...5), r = 800 / Double(q) / 2
        for row in 0..<4 { for k in 0...q { let x = Double(k) * r * 2 + (row % 2 == 0 ? r : 0), y = 1010 - r * 0.5 - Double(row) * r * 1.62; if y < h + w * 0.42 + r { continue }
            i.cut(i.disc(x, y, r * 0.93), i.dice.chance(0.3) ? i.a : i.c); i.cut(i.box(x - 5, y - r * 1.02, 11, r * 0.32, turn: i.dice.roll(-24...24)), i.paper) } }
    }

    /// Learning: a shelf that is nearly full.
    static func books(_ i: Ink) {
        var x = i.dice.roll(-50...0); let base = i.dice.roll(800...900)
        i.cut(i.box(-10, base, 820, 44), i.b); var n = 0
        while x < 800 {
            let w = i.dice.roll(58...138), h = i.dice.roll(430...740), col = [i.a, i.c, i.b][(n + i.dice.int(0...1)) % 3], lean = i.dice.chance(0.16) ? 9.0 : 0
            let o = pt(x + w, base); func m(_ v: [P]) -> [P] { i.spin(v, lean, about: o) }
            i.cut(m(i.box(x, base - h, w, h)), col); let trim = col == i.b ? i.a : i.b
            switch i.dice.int(0...3) {
            case 0: i.cut(m(i.box(x, base - h + 60, w, 22)), trim); i.cut(m(i.box(x, base - 96, w, 22)), trim)
            case 1: i.cut(m(i.box(x + w * 0.28, base - h + 70, w * 0.44, h * 0.42)), i.paper)
            case 2: i.cut(m(i.disc(x + w / 2, base - h + 100, w * 0.27)), i.paper)
            default: i.cut(m(i.box(x + w * 0.42, base - h * 0.7, w * 0.16, h * 0.4)), trim) }
            x += w + (lean > 0 ? h * 0.16 : 5); n += 1
        }
    }

    /// Growing things: leaves cut in one go.
    static func plant(_ i: Ink) {
        func leaf(_ o: P, _ len: Double, _ turn: Double, _ col: CGColor) {
            func m(_ v: [P]) -> [P] { i.spin(v.map { pt(o.x + $0.x, o.y + $0.y) }, turn, about: o) }
            i.cut(m(i.ribbon(i.bend(pt(0, 0), pt(24, -len * 0.3), pt(-24, -len * 0.7), pt(0, -len)), 24, 9)), col)
            for k in 0..<5 { for s in [-1.0, 1] {      // pairs of leaves, smaller towards the tip
                let y = -len * (0.2 + 0.165 * Double(k)), l = len * (0.36 - 0.045 * Double(k)), tip = pt(s * l * 0.86, y - l * 0.6)
                i.cut(m(i.bend(pt(0, y), pt(s * l * 0.1, y - l * 0.52), pt(s * l * 0.5, y - l * 0.74), tip, 7) + i.bend(tip, pt(s * l * 0.86, y - l * 0.1), pt(s * l * 0.4, y + l * 0.08), pt(0, y), 7)), col)
            } }
            i.cut(m(i.bend(pt(0, -len * 0.94), pt(-len * 0.13, -len * 1.06), pt(-len * 0.05, -len * 1.2), pt(0, -len * 1.25), 6) + i.bend(pt(0, -len * 1.25), pt(len * 0.05, -len * 1.2), pt(len * 0.13, -len * 1.06), pt(0, -len * 0.94), 6)), col)
        }
        i.cut(i.box(i.dice.roll(-20...300), -10, i.dice.roll(300...480), 1020), i.c)
        leaf(pt(i.dice.roll(250...380), 990), i.dice.roll(720...850), i.dice.roll(-14...4), i.b); leaf(pt(i.dice.roll(480...640), 1010), i.dice.roll(520...640), i.dice.roll(10...26), i.a); leaf(pt(150, 640), i.dice.roll(300...420), i.dice.roll(-50...(-24)), i.a)
    }

    /// Messages: folded and thrown.
    static func plane(_ i: Ink) {
        i.cut(i.disc(250, 760, 330), i.c); i.cut([pt(740, 150), pt(60, 470), pt(330, 560)], i.a); i.cut([pt(740, 150), pt(330, 560), pt(392, 800)], i.b); i.cut([pt(740, 150), pt(430, 610), pt(640, 720)], i.a); i.cut([pt(392, 800), pt(430, 610), pt(500, 650)], i.paper)
    }

    /// Branches: syntax trees, activity graphs.
    static func tree(_ i: Ink) {
        let x = i.dice.roll(320...480)
        for _ in 0..<i.dice.int(6...9) { i.cut(i.disc(x + i.dice.roll(-250...250), i.dice.roll(170...480), i.dice.roll(100...190)), i.dice.chance(0.4) ? i.a : i.c) }
        i.cut(i.ribbon([pt(x, 1010), pt(x - 8, 700), pt(x + 6, 260)], 92, 16), i.b)
        for k in 0..<5 { let y = 640 - Double(k) * 82, s = k % 2 == 0 ? 1.0 : -1; i.cut(i.ribbon(i.bend(pt(x, y + 40), pt(x + s * 60, y - 20), pt(x + s * 130, y - 50), pt(x + s * i.dice.roll(170...260), y - 150)), 34 - Double(k) * 4, 8), i.b) }
    }

    /// People: a face from a few scraps of paper.
    static func portrait(_ i: Ink) {
        let x = i.dice.roll(330...470), y = i.dice.roll(400...470), s = i.dice.roll(1.1...1.45), t = i.dice.roll(-9...9), o = pt(x, y + 200), hair = i.dice.int(0...4)
        func m(_ v: [P]) -> [P] { i.spin(v.map { pt(x + $0.x * s, y + $0.y * s) }, t, about: o) }
        if i.dice.chance(0.5) { i.cut(i.disc(x + i.dice.roll(-150...150), y - 20, 330), i.c) } else { i.cut(i.box(i.dice.chance(0.5) ? -10 : 400, -10, 410, 1020), i.c) }
        if hair == 1 { i.cut(m(i.bend(pt(0, -245), pt(-330, -250), pt(-190, 200), pt(-215, 330)) + i.bend(pt(215, 330), pt(190, 200), pt(330, -250), pt(0, -245))), i.b) }
        if hair == 2 { i.cut(m(i.disc(0, -120, 215)), i.b) }
        if hair == 3 { i.cut(m(i.disc(50, -270, 74)), i.b) }
        let far = pt(0, 800); i.cut(m([pt(-300, 620), pt(-250, 320), pt(-70, 250), pt(70, 250), pt(250, 320), pt(300, 620), far]), i.b == i.paper ? i.c : i.b)
        i.cut(m([pt(-62, 90), pt(62, 90), pt(72, 262), pt(0, 330), pt(-72, 262)]), i.a)
        let face = m(i.bend(pt(0, -205), pt(-190, -205), pt(-165, 120), pt(0, 178)) + i.bend(pt(0, 178), pt(165, 120), pt(190, -205), pt(0, -205))); i.cut(face, i.a)
        i.inside(face) { i.cut(m([pt(14, -300), pt(6, -70), pt(44, 22), pt(8, 36), pt(22, 300), pt(300, 300), pt(300, -300)]), i.paper) }
        switch hair {
        case 0: i.cut(m(i.bend(pt(-150, -40), pt(-190, -300), pt(190, -300), pt(150, -40)) + i.bend(pt(150, -40), pt(110, -150), pt(-40, -110), pt(-150, -40))), i.b)
        case 1, 3: i.cut(m(i.bend(pt(-150, 10), pt(-170, -290), pt(170, -290), pt(150, 10)) + i.bend(pt(150, 10), pt(130, -110), pt(30, -150), pt(-20, -180)) + i.bend(pt(-20, -180), pt(-60, -140), pt(-130, -100), pt(-150, 10))), i.b)
        case 4: i.cut(m([pt(-156, -86), pt(-120, -238), pt(118, -246), pt(150, -96)]), i.b); i.cut(m(i.box(-190, -104, 300, 26)), i.b)
        default: i.cut(m([pt(-140, -96), pt(-80, -210), pt(90, -214), pt(140, -90), pt(60, -140), pt(-40, -120)]), i.b) }
        for e in [-62.0, 62] { i.cut(m(i.disc(e, -34, 23, 9)), i.b) }; i.cut(m([pt(-40, 98), pt(0, 88), pt(40, 98), pt(0, 114)]), i.b)
        if i.dice.chance(0.3) { for e in [-66.0, 66] { let q = m(i.disc(e, -30, 52, 46)); i.cut(q, i.b); i.cut(m(i.disc(e, -30, 38, 33)), i.c) }; i.cut(m(i.box(-20, -38, 40, 10)), i.b) }
    }
    static func person(_ i: Ink) { var d = Dice(i.name + "?"); d.chance(0.5) ? portrait(i) : letterform(i) }

    /// Servers: the stack, literally.
    static func database(_ i: Ink) {
        let n = i.dice.int(3...5), h = 900 / Double(n), x = i.dice.roll(330...470), w = i.dice.roll(250...330), hot = i.dice.int(0...(n - 1))
        for k in (0..<n).reversed() { let y = 90 + Double(k) * h, ox = x + i.dice.roll(-52...52), col = k == hot ? i.a : k % 2 == 0 ? i.b : i.c
            i.cut(i.disc(ox, y + h * 0.72, w, 86, 0, 180) + [pt(ox - w, y)] + [pt(ox + w, y)], col); i.cut(i.disc(ox, y, w, 86), k == hot ? i.b : i.a == col ? i.c : k % 2 == 0 ? i.c : i.b); i.cut(i.disc(ox - w * 0.62, y + h * 0.5, 20), i.paper) }
    }

    /// Websites: a front page.
    static func page(_ i: Ink) {
        let flip = i.dice.chance(0.5), top = i.dice.roll(90...150), ih = i.dice.roll(300...440), ix = flip ? 300.0 : 60, tx = flip ? 60.0 : 540
        for k in 0..<2 { i.cut(i.box(60, 60 + Double(k) * top * 0.72, k == 0 ? 680 : i.dice.roll(320...560), top * 0.52), i.b) }
        let y = 90 + top * 1.5, art = i.box(ix, y, 440, ih); i.cut(art, i.a)
        i.inside(art) { i.cut(i.disc(ix + i.dice.roll(80...360), y + ih * 0.4, i.dice.roll(60...120)), i.paper); i.cut([pt(ix - 10, y + ih * i.dice.roll(0.5...0.8)), pt(ix + 450, y + ih * i.dice.roll(0.4...0.9)), pt(ix + 450, y + ih + 10), pt(ix - 10, y + ih + 10)], i.c) }
        var r = y; while r < y + ih - 14 { i.cut(i.box(tx, r, i.dice.chance(0.15) ? 90 : 200, 16), i.b); r += 34 }
        let y2 = y + ih + 40
        for q in 0..<3 { let cx = 60 + Double(q) * 240; if i.dice.chance(0.35) { i.cut(i.box(cx, y2, 200, 150), q == 1 ? i.a : i.c); r = y2 + 180 } else { r = y2 }; while r < 940 { i.cut(i.box(cx, r, i.dice.chance(0.2) ? 110 : 200, 16), i.b); r += 34 } }
    }

    static func snake(_ i: Ink) {
        let u = 160.0, way = [(0, 5), (1, 5), (2, 5), (3, 5), (3, 4), (3, 3), (2, 3), (1, 3), (1, 2), (1, 1), (2, 1)]
        for (k, q) in way.enumerated() { i.cut(i.box(Double(q.0) * u + 6, Double(q.1) * u + 20, u - 10, u - 10, turn: i.dice.roll(-2...2)), k == way.count - 1 ? i.b : k % 2 == 0 ? i.a : i.c) }
        i.cut(i.disc(430, 236, 17), i.paper); i.cut(i.disc(656, 262, 62), i.b); i.cut(i.box(650, 172, 13, 44, turn: 18), i.b)
    }

    /// Cats and dogs: you are being watched.
    static func cat(_ i: Ink) {
        let x = i.dice.roll(320...480); i.cut(i.disc(x + 210, 210, 120), i.a)
        i.cut([pt(x - 330, 1010), pt(x - 330, 560), pt(x - 300, 270), pt(x - 130, 430), pt(x + 130, 430), pt(x + 300, 270), pt(x + 330, 560), pt(x + 330, 1010)], i.b)
        for s in [-1.0, 1] { i.cut(i.bend(pt(x + s * 60, 660), pt(x + s * 110, 560), pt(x + s * 210, 560), pt(x + s * 240, 640)) + i.bend(pt(x + s * 240, 640), pt(x + s * 200, 720), pt(x + s * 110, 720), pt(x + s * 60, 660)), i.c); i.cut(i.disc(x + s * 150, 642, 15, 56), i.paper) }
        i.cut([pt(x - 34, 790), pt(x + 34, 790), pt(x, 830)], i.a)
    }

    /// Everything else is known by its name, so the name becomes the picture.
    static func letterform(_ i: Ink) {
        let clean = i.name.replacing(/[^A-Za-z0-9]/, with: ""), first = String(clean.prefix(1)), face = ["Didot-Bold", "Baskerville-Bold", "BodoniSvtyTwoITCTT-Bold", "Georgia-BoldItalic", "Rockwell-Bold", "Futura-Bold", "Baskerville-SemiBoldItalic"][i.dice.int(0...6)]
        let text = i.dice.chance(0.5) ? first.uppercased() : first.lowercased(), h = i.dice.roll(780...1180), x = i.dice.roll(300...500), y = i.dice.roll(440...580), t = i.dice.chance(0.4) ? i.dice.roll(-24...24) : 0
        switch i.dice.int(0...3) {
        case 0: i.cut(i.disc(x + i.dice.roll(-200...200), y + i.dice.roll(-200...200), i.dice.roll(200...330)), i.c); i.letter(text, face, height: h, at: pt(x, y), turn: t, i.b)
        case 1: i.cut(i.box(-10, i.dice.roll(420...620), 820, 620), i.c); i.letter(text, face, height: h, at: pt(x, y), turn: t, i.a)
        case 2: i.letter(text, face, height: h, at: pt(x + 46, y + 40), turn: t, i.c); i.letter(text, face, height: h, at: pt(x, y), turn: t, i.a)
        default: i.cut([pt(-10, -10), pt(810, -10), pt(-10, 1010)], i.a); i.letter(text, face, height: h, at: pt(x, y), turn: t, i.b) }
        if i.dice.chance(0.5) { i.cut(i.disc(i.dice.roll(120...680), i.dice.roll(120...880), i.dice.roll(34...70)), i.a) }
    }
}
