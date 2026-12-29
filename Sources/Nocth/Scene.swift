import SwiftUI

/// Robot plus the parachute drawn above it, in a 240x340 box with the feet at the bottom.
struct PetScene: View {
    let t: TimeInterval
    let mood: Mood
    var grounded = true
    var perched = false
    var gaze: CGPoint?
    var chuteOpenedAt: TimeInterval?
    var hat: Hat = .none
    var costume: Costume = .none
    var poofAt: TimeInterval?

    var body: some View {
        let sway: Double = chuteOpenedAt == nil ? 0 : sin(t * 2) * 4
        ZStack(alignment: .bottom) {
            if let opened = chuteOpenedAt {
                Parachute(progress: min(1, max(0, (t - opened) / 0.35)))
                    .frame(width: 200, height: 340)
            }
            Robot(t: t, mood: mood, grounded: grounded, perched: perched, gaze: gaze, hat: hat, costume: costume, poofAt: poofAt)
                .frame(width: 200, height: 230)
        }
        .frame(width: 200, height: 340, alignment: .bottom)
        .rotationEffect(.degrees(sway), anchor: UnitPoint(x: 0.5, y: 80.0 / 340.0))
        .frame(width: 240, height: 340)
    }
}

struct Parachute: View {
    let progress: Double

    private static let anchors: [CGFloat] = [10, 55, 100, 145, 190]
    private let coral = Color(red: 1.0, green: 0.48, blue: 0.52)
    private let cream = Color(red: 1.0, green: 0.94, blue: 0.82)

    var body: some View {
        let k = CGFloat(progress)
        let sx = 0.25 + 0.75 * k
        ZStack {
            strings(sx).opacity(progress)
            canopy
                .scaleEffect(x: sx, y: 0.1 + 0.9 * k, anchor: UnitPoint(x: 0.5, y: 80.0 / 340.0))
        }
        .frame(width: 200, height: 340)
    }

    private var canopy: some View {
        ZStack {
            ForEach(0..<4, id: \.self) { i in
                Gore(x0: Self.anchors[i], x1: Self.anchors[i + 1])
                    .fill(i % 2 == 0 ? coral : cream)
                Gore(x0: Self.anchors[i], x1: Self.anchors[i + 1])
                    .stroke(coral, lineWidth: 1.2)
            }
        }
        .frame(width: 200, height: 340)
        .shadow(color: .black.opacity(0.2), radius: 3, y: 2)
    }

    private func strings(_ sx: CGFloat) -> some View {
        let a = Self.anchors.map { 100 + ($0 - 100) * sx }
        return Path { p in
            for x in [a[0], a[1]] {
                p.move(to: CGPoint(x: x, y: 84))
                p.addLine(to: CGPoint(x: 17, y: 184))
            }
            for x in [a[3], a[4]] {
                p.move(to: CGPoint(x: x, y: 84))
                p.addLine(to: CGPoint(x: 183, y: 184))
            }
            p.move(to: CGPoint(x: a[2], y: 84))
            p.addLine(to: CGPoint(x: 100, y: 119))
        }
        .stroke(Color.white.opacity(0.85), lineWidth: 1.3)
        .frame(width: 200, height: 340)
    }
}

/// One panel of the canopy, from two points on the lower edge up to the apex.
struct Gore: Shape {
    let x0: CGFloat
    let x1: CGFloat

    func path(in r: CGRect) -> Path {
        func control(_ x: CGFloat) -> CGPoint { CGPoint(x: 100 + (x - 100) * 1.25, y: 14) }
        var p = Path()
        p.move(to: CGPoint(x: x0, y: 80))
        p.addQuadCurve(to: CGPoint(x: 100, y: 4), control: control(x0))
        p.addQuadCurve(to: CGPoint(x: x1, y: 80), control: control(x1))
        p.addQuadCurve(to: CGPoint(x: x0, y: 80), control: CGPoint(x: (x0 + x1) / 2, y: 90))
        p.closeSubpath()
        return p
    }
}
