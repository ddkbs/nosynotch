import SwiftUI

/// The sharp, serious eye shape used inside the notch: slanted lid, pointed outer corner, flat top.
/// Drawn for the left eye (outer corner on the left); the right eye is mirrored.
struct NosyAnimeEyeShape: Shape {
    /// How far the inner end of the lid hangs below the outer one (0 = flat, 0.3 = angry).
    var slant: CGFloat = 0.22
    var mirrored = false

    func path(in rect: CGRect) -> Path {
        func pt(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + (mirrored ? 1 - u : u) * rect.width, y: rect.minY + v * rect.height)
        }
        var p = Path()
        p.move(to: pt(0, 0.12))
        p.addQuadCurve(to: pt(1, 0.12 + slant), control: pt(0.5, -0.1))
        p.addCurve(to: pt(0, 0.12), control1: pt(0.98, 0.95), control2: pt(0.4, 1.05))
        p.closeSubpath()
        return p
    }
}

/// A thin slanted stroke: the closed lid (blink, sleep).
struct NosyLidLine: Shape {
    var slant: CGFloat = 0.22
    var mirrored = false

    func path(in rect: CGRect) -> Path {
        func pt(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + (mirrored ? 1 - u : u) * rect.width, y: rect.minY + v * rect.height)
        }
        var p = Path()
        p.move(to: pt(0, 0.5 - slant / 2))
        p.addQuadCurve(to: pt(1, 0.5 + slant / 2), control: pt(0.5, 0.5 + slant / 2 + 0.16))
        return p
    }
}

/// A sharp ^ for happy eyes.
struct NosyPeakShape: Shape {
    var mirrored = false

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let flip: CGFloat = mirrored ? -1 : 1
        p.move(to: CGPoint(x: rect.midX - flip * rect.width / 2, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.midX + flip * rect.width * 0.08, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX + flip * rect.width / 2, y: rect.maxY - rect.height * 0.25))
        return p
    }
}

/// One anime eye for the notch wing. Same styles as `NosyEye`, different drawing.
struct NosyAnimeEye: View {
    var style: NosyEye.Style
    var look: CGSize = .zero
    var ink: Color = .white
    var tint: Color = NosyPalette.neon
    var mirrored = false
    var time: TimeInterval = 0

    var body: some View {
        GeometryReader { geo in
            ZStack { content(geo.size) }
                .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    @ViewBuilder
    private func content(_ size: CGSize) -> some View {
        let h = size.height
        let stroke = max(1.3, h * 0.16)
        switch style {
        case .open, .wide, .halfLid:
            openEye(size)
        case .closed:
            NosyLidLine(slant: 0.2, mirrored: mirrored)
                .stroke(ink, style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                .frame(width: size.width, height: h * 0.5)
                .offset(y: h * 0.12)
        case .happy:
            NosyPeakShape(mirrored: mirrored)
                .stroke(ink, style: StrokeStyle(lineWidth: stroke, lineCap: .round, lineJoin: .miter))
                .frame(width: size.width * 0.9, height: h * 0.55)
        case .cross:
            CrossShape().stroke(ink, style: StrokeStyle(lineWidth: stroke, lineCap: .butt))
                .frame(width: h * 0.6, height: h * 0.6)
        case .spiral:
            SpiralShape().stroke(ink, style: StrokeStyle(lineWidth: max(1, h * 0.11), lineCap: .round))
                .frame(width: h * 0.85, height: h * 0.85)
                .rotationEffect(.radians(time * (mirrored ? -5 : 5)))
        case .squint:
            ChevronShape(pointsRight: !mirrored)
                .stroke(ink, style: StrokeStyle(lineWidth: stroke, lineCap: .butt, lineJoin: .miter))
                .frame(width: h * 0.5, height: h * 0.62)
        }
    }

    private func openEye(_ size: CGSize) -> some View {
        let wide = style == .wide
        let slant: CGFloat = wide ? -0.04 : 0.0
        let shape = NosyAnimeEyeShape(slant: slant, mirrored: mirrored)
        let w = size.width, h = size.height
        // The iris is a tall capsule; the wide-eyed look shrinks it so more of the white shows.
        let irisW = w * (wide ? 0.34 : 0.44)
        let irisH = h * (wide ? 0.72 : 0.92)
        let travelX = w * 0.12
        let travelY = h * 0.05
        let dx = look.width * travelX + (mirrored ? -w * 0.03 : w * 0.03)
        let dy = look.height * travelY - h * 0.02
        return ZStack {
            shape.fill(Color.white)
            // Glowing round iris with a dark ring, a pupil and three tomoe, like a sharingan in blue.
            let d = h * 0.9
            ZStack {
                Circle().fill(RadialGradient(colors: [Color.white, tint, tint.opacity(0.55)],
                                             center: .center, startRadius: 0, endRadius: d * 0.5))
                Circle().stroke(Color.black.opacity(0.75), lineWidth: max(0.4, d * 0.05)).frame(width: d * 0.62)
                ForEach(0..<3, id: \.self) { i in
                    Circle().fill(Color.black.opacity(0.9))
                        .frame(width: d * 0.17, height: d * 0.17)
                        .offset(y: -d * 0.31)
                        .rotationEffect(.degrees(Double(i) * 120 + time * 40 * (mirrored ? -1 : 1)))
                }
                Circle().fill(Color.black).frame(width: d * 0.2)
            }
            .frame(width: d, height: d)
            .offset(x: dx, y: dy)
            // The lid casts a shadow, which is what makes the look hard.
            Rectangle()
                .fill(LinearGradient(colors: [.black.opacity(0.3), .clear], startPoint: .top, endPoint: .bottom))
                .frame(height: h * 0.34)
                .frame(maxHeight: .infinity, alignment: .top)
        }
        .frame(width: w, height: h)
        .clipShape(shape)
        .mask {
            if style == .halfLid {
                Rectangle().frame(height: h * 0.55).offset(y: h * 0.225)
            } else {
                Rectangle()
            }
        }
        .overlay {
            // A crisp lid line on top, running out to a pointed corner.
            NosyAnimeLid(slant: slant, mirrored: mirrored)
                .stroke(Color.white, style: StrokeStyle(lineWidth: max(1, h * 0.12), lineCap: .butt))
                .opacity(style == .halfLid ? 0 : 1)
        }
    }
}

/// The top edge of the eye shape, as a stroke.
struct NosyAnimeLid: Shape {
    var slant: CGFloat
    var mirrored: Bool

    func path(in rect: CGRect) -> Path {
        func pt(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + (mirrored ? 1 - u : u) * rect.width, y: rect.minY + v * rect.height)
        }
        var p = Path()
        p.move(to: pt(-0.02, 0.12))
        p.addQuadCurve(to: pt(1, 0.12 + slant), control: pt(0.5, -0.1))
        return p
    }
}
