import SwiftUI

/// Nosy's dance while music plays: a 16-beat routine at 120 BPM (8 seconds), then it starts over.
///
/// Hanging from the notch: kick the legs → let go with one hand and wave → let go, salto, catch the edge again →
/// bounce in the knees → pirouette → big swing. Standing (settings preview): bounce → side steps → backflip →
/// groove → pirouette → "yeah" jump. Every move eases in and out, so the figure never jumps between poses.
struct NosyDance {
    static let bpm: Double = 120
    static let beats: Double = 16

    /// Rotation around the anchor (top when hanging, feet when standing), degrees.
    var tilt: Double = 0
    /// Rotation around Nosy's own centre (the salto), degrees.
    var flip: Double = 0
    /// Horizontal scale: -1…1 turns Nosy around (pirouette).
    var spin: Double = 1
    var dx: CGFloat = 0
    var dy: CGFloat = 0
    var squash = CGSize(width: 1, height: 1)
    var arms: (left: Double, right: Double) = (24, -24)
    /// Leg rotation around the hip, degrees.
    var legs: (left: Double, right: Double) = (0, 0)
    /// Little notes pop out (on the salto and the jump).
    var notes = false
    /// Head bob for the eyes and antenna, -1…1.
    var bob: Double = 0

    init(t: TimeInterval, hanging: Bool) {
        let beat = NosyTime.fract(t * Self.bpm / 60 / Self.beats) * Self.beats   // 0 ..< 16
        let onBeat = sin(beat * .pi)            // + on even beats, - on odd ones
        let pulse = abs(sin(beat * .pi))        // 0 on every beat, 1 between
        bob = onBeat
        if hanging { self.hanging(beat: beat, onBeat: onBeat, pulse: pulse) } else { standing(beat: beat, onBeat: onBeat, pulse: pulse) }
    }

    // MARK: Hanging

    private mutating func hanging(beat: Double, onBeat: Double, pulse: Double) {
        arms = (172, -172)
        switch beat {
        case ..<4:
            // Kick the legs in turn, body sways with them.
            tilt = onBeat * 10
            dx = CGFloat(onBeat) * 2
            legs = (max(0, onBeat) * 55, -max(0, -onBeat) * 55)
        case ..<6:
            // One hand off: hang from the left, wave the right arm out.
            let p = Self.window(beat, 4, 6)
            tilt = -14 * p
            arms = (172, -172 + (172 - 95 + sin(beat * .pi * 2) * 22) * p)
            legs = (12 * p, 24 * p)
        case ..<8:
            // Let go, drop a bit, flip once and catch the edge again.
            let p = Self.ease(Self.window(beat, 6, 8, edge: 0))
            let air = sin(p * .pi)
            dy = 10 * air
            flip = -360 * p
            squash = CGSize(width: 1 - 0.08 * air, height: 1 - 0.1 * air)
            arms = (172 - 120 * air, -172 + 120 * air)     // tuck the arms in mid-air
            legs = (-30 * air, 30 * air)                   // pull the knees up
            notes = p > 0.55
        case ..<12:
            // Bounce in the knees on every beat.
            dy = -CGFloat(pulse) * 5
            legs = (-40 * pulse, 40 * pulse)
            squash = CGSize(width: 1 + 0.04 * (1 - pulse), height: 1 - 0.05 * (1 - pulse))
            tilt = sin(beat * .pi / 2) * 5
        case ..<14:
            // Pirouette under the edge.
            spin = cos(Self.ease(Self.window(beat, 12, 14, edge: 0)) * .pi * 2)
            legs = (14 * onBeat, 14 * onBeat)
        default:
            // A big swing, then back to the start.
            let p = Self.window(beat, 14, 16)
            tilt = sin((beat - 14) * .pi) * 24 * p
            legs = (-tilt * 0.8, -tilt * 0.8)
        }
    }

    // MARK: Standing

    private mutating func standing(beat: Double, onBeat: Double, pulse: Double) {
        arms = (30, -30)
        switch beat {
        case ..<4:
            // Bounce and pump the arms.
            dy = -CGFloat(pulse) * 4
            arms = (30 + 70 * pulse, -30 - 70 * pulse)
            squash = CGSize(width: 1 + 0.05 * (1 - pulse), height: 1 - 0.06 * (1 - pulse))
        case ..<6:
            // Side steps.
            let p = Self.window(beat, 4, 6)
            dx = CGFloat(onBeat) * 6 * p
            tilt = -onBeat * 8 * p
            arms = (40 + max(0, onBeat) * 90, -40 - max(0, -onBeat) * 90)
            legs = (onBeat * 18, onBeat * 18)
        case ..<8:
            // Backflip.
            let p = Self.ease(Self.window(beat, 6, 8, edge: 0))
            let air = sin(p * .pi)
            dy = -26 * air
            flip = -360 * p
            arms = (30 + 110 * air, -30 - 110 * air)
            legs = (-28 * air, 28 * air)
            squash = p < 0.12 || p > 0.88 ? CGSize(width: 1.08, height: 0.9) : CGSize(width: 1, height: 1)
            notes = p > 0.55
        case ..<12:
            // Groove: hips left/right, head bob.
            tilt = onBeat * 7
            dy = -CGFloat(pulse) * 2
            arms = (30 + onBeat * 14, -30 + onBeat * 14)
        case ..<14:
            // Pirouette.
            spin = cos(Self.ease(Self.window(beat, 12, 14, edge: 0)) * .pi * 2)
            dy = -CGFloat(pulse) * 3
            arms = (100, -100)
        default:
            // "Yeah!" – jump with both arms up.
            let p = Self.window(beat, 14, 16, edge: 0)
            let air = sin(p * .pi)
            dy = -14 * air
            arms = (30 + 140 * air, -30 - 140 * air)
            notes = p > 0.3 && p < 0.9
        }
    }

    // MARK: Helpers

    /// 0 → 1 → 0 across `from ..< to`, with soft edges (`edge` beats to blend in and out).
    private static func window(_ beat: Double, _ from: Double, _ to: Double, edge: Double = 0.35) -> Double {
        guard edge > 0 else { return min(1, max(0, (beat - from) / (to - from))) }
        let rise = min(1, max(0, (beat - from) / edge))
        let fall = min(1, max(0, (to - beat) / edge))
        return ease(min(rise, fall))
    }

    private static func ease(_ x: Double) -> Double { x * x * (3 - 2 * x) }
}

/// ♪ ♫ popping out while Nosy flips or jumps.
struct NosyNotes: View {
    let t: TimeInterval
    var color: Color

    var body: some View {
        ZStack {
            ForEach(0..<2, id: \.self) { i in
                let phase = NosyTime.fract(t / 0.9 + Double(i) / 2)
                Text(i == 0 ? "♪" : "♫")
                    .font(.system(size: 9 + phase * 3, weight: .bold))
                    .foregroundStyle(color.opacity(0.9 * (1 - phase)))
                    .offset(x: (i == 0 ? -1 : 1) * (14 + phase * 8), y: -10 - phase * 14)
            }
        }
        .allowsHitTesting(false)
    }
}
