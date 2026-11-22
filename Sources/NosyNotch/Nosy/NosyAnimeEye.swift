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
        p.move(to: pt(0, 0.06))
        p.addLine(to: pt(1, 0.06 + slant))
        p.addLine(to: pt(0.95, 0.6))
        p.addLine(to: pt(0.7, 1))
        p.addQuadCurve(to: pt(0, 0.06), control: pt(0.22, 0.86))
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
    var tint: Color = NosyPalette.spark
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
        let slant: CGFloat = wide ? 0.08 : 0.22
        let shape = NosyAnimeEyeShape(slant: slant, mirrored: mirrored)
        let w = size.width, h = size.height
        // The iris is a tall capsule; the wide-eyed look shrinks it so more of the white shows.
        let irisW = w * (wide ? 0.34 : 0.44)
        let irisH = h * (wide ? 0.72 : 0.92)
        let travelX = (w - irisW) / 2 * 0.62
        let travelY = h * 0.1
        let dx = look.width * travelX + (mirrored ? -w * 0.03 : w * 0.03)
        let dy = look.height * travelY + h * 0.06
        return ZStack {
            shape.fill(Color.white)
            // Iris in the agent's colour, a darker slit pupil, one hard highlight.
            Capsule()
                .fill(LinearGradient(colors: [tint.opacity(0.85), tint], startPoint: .top, endPoint: .bottom))
                .frame(width: irisW, height: irisH)
                .offset(x: dx, y: dy)
            Capsule().fill(Color.black.opacity(0.85))
                .frame(width: irisW * 0.38, height: irisH * 0.62)
                .offset(x: dx, y: dy + irisH * 0.04)
            Rectangle().fill(Color.white)
                .frame(width: irisW * 0.3, height: irisW * 0.3)
                .offset(x: dx + (mirrored ? 1 : -1) * irisW * 0.18, y: dy - irisH * 0.26)
            // The lid casts a shadow, which is what makes the look hard.
            Rectangle()
                .fill(LinearGradient(colors: [.black.opacity(0.65), .clear], startPoint: .top, endPoint: .bottom))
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
        p.move(to: pt(-0.04, 0.04))
        p.addLine(to: pt(1, 0.06 + slant))
        return p
    }
}
