import SwiftUI

extension Color {
    init(_ hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
    static let night = Color(0x1B1A18), panel = Color(0x232220), raised = Color(0x2F2D2A), rule = Color(0x3D3A36)
    static let ivory = Color(0xF5F1E8), quiet = Color(0xAAA396), clay = Color(0xE08A6B)
}

extension Font {
    /// New York, Apple's serif, which has separate drawings for headlines and for text.
    static func serif(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { .system(size: size, weight: weight, design: .serif) }
    static func code(_ size: CGFloat) -> Font { .system(size: size, design: .monospaced) }
}

/// A project's artwork, drawn away from the main thread so scrolling stays smooth.
struct Plate: View {
    let repo: Repo
    var width = 480
    @State private var image: CGImage?
    var body: some View {
        Color.raised.aspectRatio(0.8, contentMode: .fit)
            .overlay {
                if let image = image ?? Artwork.cached(repo, width: width) {
                    Image(decorative: image, scale: 2).resizable().interpolation(.high).scaledToFill()
                }
            }
            .clipShape(.rect(cornerRadius: 4))
            .task(id: repo.id) {
                guard Artwork.cached(repo, width: width) == nil else { return }
                let repo = repo, width = width
                image = await Task.detached(priority: .userInitiated) { Artwork.image(for: repo, width: width) }.value
            }
    }
}

struct Solid: ButtonStyle {
    @State private var hover = false
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.night)
            .padding(.horizontal, 16).frame(height: 32)
            .background(hover ? Color.ivory : Color.clay, in: .rect(cornerRadius: 7))
            .scaleEffect(c.isPressed ? 0.97 : 1).animation(.snappy(duration: 0.15), value: hover).onHover { hover = $0 }
    }
}
struct Outline: ButtonStyle {
    @State private var hover = false
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.system(size: 13)).foregroundStyle(Color.ivory)
            .padding(.horizontal, 13).frame(height: 32)
            .background(hover ? Color.raised : .clear, in: .rect(cornerRadius: 7))
            .overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(Color.rule) }
            .scaleEffect(c.isPressed ? 0.97 : 1).animation(.snappy(duration: 0.15), value: hover).onHover { hover = $0 }
    }
}
