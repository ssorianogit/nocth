import SwiftUI

enum Hat: String, CaseIterable {
    case none, party, top, wizard, beanie, crown, santa, chef, propeller

    var title: String {
        switch self {
        case .none: return "None"
        case .party: return "Party hat"
        case .top: return "Top hat"
        case .wizard: return "Wizard hat"
        case .beanie: return "Beanie"
        case .crown: return "Crown"
        case .santa: return "Santa hat"
        case .chef: return "Chef hat"
        case .propeller: return "Propeller cap"
        }
    }
}

enum Costume: String, CaseIterable {
    case none, cat, bunny, pirate, hero, astronaut, bender

    var title: String {
        switch self {
        case .none: return "None"
        case .cat: return "Cat"
        case .bunny: return "Bunny"
        case .pirate: return "Pirate"
        case .hero: return "Superhero"
        case .astronaut: return "Astronaut"
        case .bender: return "Bender"
        }
    }
}

// MARK: Hats

/// Drawn in the robot's 200x230 box. The headphone band peaks at y = 8, so hats sit around y = 12.
struct HatView: View {
    let hat: Hat
    let t: TimeInterval

    var body: some View {
        ZStack {
            switch hat {
            case .none: EmptyView()
            case .party: party
            case .top: top
            case .wizard: wizard
            case .beanie: beanie
            case .crown: crown
            case .santa: santa
            case .chef: chef
            case .propeller: propeller
            }
        }
        .frame(width: 200, height: 230)
    }

    private var party: some View {
        ZStack {
            RoundedTriangle(style: LinearGradient(colors: [Color(red: 1, green: 0.5, blue: 0.72), Color(red: 0.9, green: 0.25, blue: 0.55)], startPoint: .top, endPoint: .bottom))
                .frame(width: 40, height: 54)
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(Color.yellow.opacity(0.9))
                    .frame(width: 6, height: 6)
                    .offset(x: CGFloat(i - 1) * 9, y: i == 1 ? 2 : 10)
            }
            Circle().fill(Color.yellow).frame(width: 12, height: 12).offset(y: -29)
        }
        .rotationEffect(.degrees(12))
        .position(x: 108, y: -14)
    }

    private var top: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5)
                .fill(LinearGradient(colors: [Color(white: 0.24), Color(white: 0.08)], startPoint: .top, endPoint: .bottom))
                .frame(width: 40, height: 40)
                .offset(y: -20)
            Rectangle().fill(Color(red: 0.8, green: 0.2, blue: 0.3)).frame(width: 40, height: 8).offset(y: -6)
            Ellipse().fill(Color(white: 0.12)).frame(width: 68, height: 13)
        }
        .rotationEffect(.degrees(-6))
        .position(x: 100, y: 12)
    }

    private var wizard: some View {
        ZStack {
            RoundedTriangle(style: LinearGradient(colors: [Color(red: 0.45, green: 0.32, blue: 0.84), Color(red: 0.25, green: 0.18, blue: 0.55)], startPoint: .top, endPoint: .bottom))
                .frame(width: 52, height: 68)
                .offset(y: -36)
            Text("★").font(.system(size: 11)).foregroundStyle(.yellow).offset(x: -6, y: -20)
            Text("✦").font(.system(size: 8)).foregroundStyle(.yellow).offset(x: 8, y: -40)
            Ellipse().fill(Color(red: 0.3, green: 0.22, blue: 0.62)).frame(width: 86, height: 14)
        }
        .rotationEffect(.degrees(8))
        .position(x: 102, y: 12)
    }

    private var beanie: some View {
        ZStack {
            DomeShape()
                .fill(LinearGradient(colors: [Color(red: 0.3, green: 0.82, blue: 0.78), Color(red: 0.18, green: 0.6, blue: 0.62)], startPoint: .top, endPoint: .bottom))
                .frame(width: 72, height: 30)
                .offset(y: -15)
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(red: 0.45, green: 0.9, blue: 0.85))
                .frame(width: 80, height: 13)
            Circle().fill(Color.white).frame(width: 15, height: 15).offset(y: -32)
        }
        .position(x: 100, y: 16)
    }

    private var crown: some View {
        ZStack {
            CrownShape()
                .fill(LinearGradient(colors: [Color(red: 1, green: 0.88, blue: 0.35), Color(red: 0.9, green: 0.65, blue: 0.15)], startPoint: .top, endPoint: .bottom))
            CrownShape().stroke(Color(red: 0.7, green: 0.5, blue: 0.1), style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))
            Circle().fill(Color(red: 0.95, green: 0.2, blue: 0.3)).frame(width: 6, height: 6).offset(y: 8)
            Circle().fill(Color(red: 0.3, green: 0.8, blue: 1)).frame(width: 5, height: 5).offset(x: -16, y: 9)
            Circle().fill(Color(red: 0.3, green: 0.8, blue: 1)).frame(width: 5, height: 5).offset(x: 16, y: 9)
        }
        .frame(width: 56, height: 32)
        .rotationEffect(.degrees(-5))
        .position(x: 100, y: -2)
    }

    private var santa: some View {
        ZStack {
            SantaCone()
                .fill(LinearGradient(colors: [Color(red: 0.95, green: 0.25, blue: 0.3), Color(red: 0.75, green: 0.12, blue: 0.2)], startPoint: .top, endPoint: .bottom))
                .frame(width: 66, height: 52)
            RoundedRectangle(cornerRadius: 7).fill(Color.white).frame(width: 74, height: 14).offset(y: 22)
            Circle().fill(Color.white).frame(width: 15, height: 15).offset(x: 31, y: -16)
        }
        .rotationEffect(.degrees(-4))
        .position(x: 100, y: -6)
    }

    private var chef: some View {
        ZStack {
            Circle().fill(Color.white).frame(width: 32, height: 32).offset(x: -17, y: -14)
            Circle().fill(Color.white).frame(width: 36, height: 36).offset(x: 0, y: -24)
            Circle().fill(Color.white).frame(width: 32, height: 32).offset(x: 17, y: -14)
            RoundedRectangle(cornerRadius: 5).fill(Color.white).frame(width: 54, height: 24).offset(y: -2)
        }
        .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
        .position(x: 100, y: 14)
    }

    private var propeller: some View {
        ZStack {
            DomeShape()
                .fill(LinearGradient(colors: [Color(red: 0.95, green: 0.3, blue: 0.3), Color(red: 0.78, green: 0.18, blue: 0.22)], startPoint: .top, endPoint: .bottom))
                .frame(width: 60, height: 28)
                .offset(y: -12)
            Capsule().fill(Color(red: 0.25, green: 0.5, blue: 0.95)).frame(width: 66, height: 8).offset(y: 3)
            Rectangle().fill(Color(white: 0.7)).frame(width: 3, height: 10).offset(y: -30)
            Capsule()
                .fill(Color(red: 1, green: 0.85, blue: 0.25))
                .frame(width: 46, height: 6)
                .scaleEffect(x: CGFloat(cos(t * 14)), y: 1)
                .offset(y: -36)
            Circle().fill(Color(red: 0.95, green: 0.3, blue: 0.3)).frame(width: 6, height: 6).offset(y: -36)
        }
        .position(x: 100, y: 15)
    }
}

// MARK: Costumes

/// Ears sit behind the head so their base is hidden, and droop when the pet is down.
struct Ears: View {
    let costume: Costume
    let mood: Mood
    let t: TimeInterval

    var body: some View {
        let droop = mood == .sad || mood == .sleepy || mood == .asleep
        let flop: Double = droop ? 30 : sin(t * 1.8) * 3
        let lean: Double = costume == .bunny ? 8 : 18
        ZStack {
            ear.rotationEffect(.degrees(-(lean + flop)), anchor: .bottom).position(x: costume == .bunny ? 70 : 54, y: centerY)
            ear.rotationEffect(.degrees(lean + flop), anchor: .bottom).position(x: costume == .bunny ? 130 : 146, y: centerY)
        }
        .frame(width: 200, height: 230)
    }

    private var centerY: CGFloat { costume == .bunny ? 6 : 10 }

    @ViewBuilder
    private var ear: some View {
        if costume == .bunny {
            ZStack {
                Capsule().fill(Color(white: 0.95)).frame(width: 24, height: 76)
                Capsule().fill(Color(red: 1, green: 0.72, blue: 0.8)).frame(width: 11, height: 54).offset(y: 4)
            }
        } else {
            ZStack {
                RoundedTriangle(style: LinearGradient(colors: [Color(red: 0.4, green: 0.38, blue: 0.6), Color(red: 0.28, green: 0.26, blue: 0.45)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 34, height: 40)
                RoundedTriangle(style: Color(red: 1, green: 0.62, blue: 0.72))
                    .frame(width: 16, height: 20)
                    .offset(y: 7)
            }
        }
    }
}

/// Things drawn on the face, in head coordinates (screen center is 100, 98).
struct FaceCostume: View {
    let costume: Costume
    let look: CGPoint

    var body: some View {
        ZStack {
            switch costume {
            case .pirate: patch
            case .cat: whiskers
            default: EmptyView()
            }
        }
        .frame(width: 200, height: 230)
    }

    private var patch: some View {
        ZStack {
            Path { p in
                p.move(to: CGPoint(x: 75 + look.x, y: 91 + look.y))
                p.addLine(to: CGPoint(x: 30, y: 52))
            }
            .stroke(Color(white: 0.1), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            Ellipse()
                .fill(Color(white: 0.1))
                .overlay(Ellipse().stroke(Color(white: 0.55), lineWidth: 1.5))
                .frame(width: 36, height: 32)
                .position(x: 75 + look.x, y: 91 + look.y)
        }
    }

    private var whiskers: some View {
        let color = Color(red: 0.25, green: 0.91, blue: 1.0).opacity(0.8)
        return Path { p in
            for side in [CGFloat(-1), 1] {
                let x0 = 100 + side * 40
                let x1 = 100 + side * 56
                p.move(to: CGPoint(x: x0, y: 114)); p.addLine(to: CGPoint(x: x1, y: 110))
                p.move(to: CGPoint(x: x0, y: 119)); p.addLine(to: CGPoint(x: x1, y: 120))
                p.move(to: CGPoint(x: x0, y: 124)); p.addLine(to: CGPoint(x: x1, y: 130))
            }
        }
        .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round))
    }
}

/// Replaces the whole head: a metal cylinder with a visor, a mouth grille, an antenna and a cigar.
struct BenderHead: View {
    let mood: Mood
    let t: TimeInterval
    let look: CGPoint
    let showAntenna: Bool

    static let metalLight = Color(red: 0.88, green: 0.9, blue: 0.94)
    static let metalMid = Color(red: 0.66, green: 0.68, blue: 0.74)
    static let metalDark = Color(red: 0.4, green: 0.42, blue: 0.48)

    /// Fraction of the eye covered from the top.
    private var lid: CGFloat {
        switch mood {
        case .asleep: return 1
        case .sleepy: return 0.55 + CGFloat(sin(t * 1.1)) * 0.1
        case .sad: return 0.3
        case .happy, .dancing: return 0.2
        default: return t.truncatingRemainder(dividingBy: 4.3) < 0.12 ? 1 : 0
        }
    }

    private var pupilOffset: CGPoint {
        if mood == .dizzy { return CGPoint(x: CGFloat(cos(t * 6)) * 6, y: CGFloat(sin(t * 6)) * 6) }
        return CGPoint(x: look.x * 0.9, y: look.y * 0.9)
    }

    var body: some View {
        ZStack {
            if showAntenna { antenna }
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(LinearGradient(
                    stops: [
                        .init(color: Self.metalDark, location: 0),
                        .init(color: Self.metalLight, location: 0.3),
                        .init(color: Self.metalMid, location: 0.7),
                        .init(color: Self.metalDark, location: 1),
                    ],
                    startPoint: .leading, endPoint: .trailing))
                .frame(width: 112, height: 134)
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .stroke(Color.black.opacity(0.25), lineWidth: 1.5)
                .frame(width: 112, height: 134)
            Capsule().fill(Color.white.opacity(0.35)).frame(width: 7, height: 64).offset(x: -30, y: -4)
            Capsule().fill(Color.black.opacity(0.18)).frame(width: 96, height: 2).offset(y: -44)
            visor.offset(y: -22)
            grille.offset(y: 30)
            cigar
        }
        .offset(y: -17)
        .frame(width: 200, height: 230)
    }

    private var antenna: some View {
        ZStack {
            Capsule().fill(Self.metalMid).frame(width: 4, height: 18).position(x: 10, y: 22)
            Circle()
                .fill(RadialGradient(colors: [Color.white, Self.metalMid], center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: 8))
                .frame(width: 13, height: 13)
                .position(x: 10, y: 7)
        }
        .frame(width: 20, height: 30)
        .rotationEffect(.degrees(sin(t * 2.4) * 4), anchor: .bottom)
        .offset(y: -80)
    }

    private var visor: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .fill(Color(red: 0.08, green: 0.08, blue: 0.1))
                .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).stroke(Self.metalDark, lineWidth: 2))
                .frame(width: 100, height: 38)
            eye.offset(x: -23)
            eye.offset(x: 23)
        }
    }

    private var eye: some View {
        let small = mood == .surprised
        return ZStack {
            Circle().fill(Color.white).frame(width: 32, height: 32)
            Circle()
                .fill(Color.black)
                .frame(width: small ? 5 : 9, height: small ? 5 : 9)
                .offset(x: pupilOffset.x, y: pupilOffset.y)
        }
        .overlay(alignment: .top) {
            Rectangle().fill(Self.metalMid).frame(width: 32, height: 32 * lid)
        }
        .clipShape(Circle())
    }

    private var grille: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color(red: 0.1, green: 0.1, blue: 0.12))
                .frame(width: 64, height: 26)
            HStack(spacing: 5) {
                ForEach(0..<8, id: \.self) { _ in
                    Rectangle().fill(Self.metalLight).frame(width: 2, height: 20)
                }
            }
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(Self.metalDark, lineWidth: 2)
                .frame(width: 64, height: 26)
        }
    }

    private var cigar: some View {
        let glow = 0.75 + 0.25 * sin(t * 3)
        return ZStack {
            ZStack {
                Capsule().fill(Color(red: 0.55, green: 0.34, blue: 0.18)).frame(width: 34, height: 8)
                Circle().fill(Color(red: 1, green: 0.5, blue: 0.15).opacity(glow)).frame(width: 7, height: 7).offset(x: 16)
            }
            .rotationEffect(.degrees(-10))
            .offset(x: 42, y: 36)
            if mood != .asleep {
                ForEach(0..<2, id: \.self) { i in
                    let p = CGFloat((t * 0.5 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1))
                    Circle()
                        .fill(Color.white.opacity(0.4 * Double(1 - p)))
                        .frame(width: 6 + 8 * p, height: 6 + 8 * p)
                        .offset(x: 58 + CGFloat(sin(t * 2 + Double(i) * 3)) * 3, y: 30 - p * 28)
                }
            }
        }
    }
}

struct Helmet: View {
    var body: some View {
        ZStack {
            Ellipse()
                .fill(LinearGradient(colors: [Color.white.opacity(0.2), Color.white.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing))
            Ellipse().stroke(Color.white.opacity(0.6), lineWidth: 3)
            Capsule().fill(Color.white.opacity(0.55)).frame(width: 40, height: 7)
                .rotationEffect(.degrees(-35)).offset(x: -56, y: -52)
            Capsule().fill(Color.white.opacity(0.35)).frame(width: 12, height: 6)
                .rotationEffect(.degrees(-35)).offset(x: -34, y: -68)
        }
        .frame(width: 194, height: 180)
        .position(x: 100, y: 98)
    }
}

/// Hangs behind the legs and sways gently.
struct Cape: View {
    let t: TimeInterval

    var body: some View {
        let sway = CGFloat(sin(t * 2)) * 3
        ZStack {
            CapeShape(sway: sway)
                .fill(LinearGradient(colors: [Color(red: 0.95, green: 0.25, blue: 0.35), Color(red: 0.65, green: 0.1, blue: 0.25)], startPoint: .top, endPoint: .bottom))
            Circle().fill(Color(red: 1, green: 0.85, blue: 0.3)).frame(width: 9, height: 9).position(x: 100, y: 171)
        }
        .frame(width: 200, height: 230)
    }
}

/// Ring of puffs around the head, shown briefly when the outfit changes.
struct Poof: View {
    let t: TimeInterval
    let start: TimeInterval

    var body: some View {
        let p = CGFloat((t - start) / 0.7)
        ZStack {
            if p >= 0 && p < 1 {
                ForEach(0..<8, id: \.self) { i in
                    let angle = Double(i) / 8 * 2 * .pi
                    let radius = 36 + 56 * p
                    Circle()
                        .fill(Color.white.opacity(0.9 * Double(1 - p)))
                        .frame(width: 24 * (1 - 0.4 * p), height: 24 * (1 - 0.4 * p))
                        .position(x: 100 + CGFloat(cos(angle)) * radius * 1.2, y: 98 + CGFloat(sin(angle)) * radius)
                }
            }
        }
        .frame(width: 200, height: 230)
    }
}

// MARK: Shapes

struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// Filled triangle with a same-colored round-joined stroke so the corners are soft.
struct RoundedTriangle<S: ShapeStyle>: View {
    let style: S

    var body: some View {
        ZStack {
            Triangle().fill(style)
            Triangle().stroke(style, style: StrokeStyle(lineWidth: 6, lineJoin: .round))
        }
    }
}

struct DomeShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY), control: CGPoint(x: r.midX, y: r.minY - r.height))
        p.closeSubpath()
        return p
    }
}

struct CrownShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.height * 0.25))
        p.addLine(to: CGPoint(x: r.width * 0.25, y: r.height * 0.6))
        p.addLine(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.width * 0.75, y: r.height * 0.6))
        p.addLine(to: CGPoint(x: r.maxX, y: r.height * 0.25))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

struct SantaCone: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.width * 0.04, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.width * 0.95, y: r.height * 0.18), control: CGPoint(x: r.width * 0.3, y: -r.height * 0.1))
        p.addQuadCurve(to: CGPoint(x: r.width * 0.96, y: r.maxY), control: CGPoint(x: r.width * 0.75, y: r.height * 0.55))
        p.closeSubpath()
        return p
    }
}

struct CapeShape: Shape {
    var sway: CGFloat

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 66, y: 150))
        p.addLine(to: CGPoint(x: 134, y: 150))
        p.addQuadCurve(to: CGPoint(x: 166 + sway, y: 212), control: CGPoint(x: 150 + sway * 0.5, y: 190))
        p.addQuadCurve(to: CGPoint(x: 34 + sway, y: 212), control: CGPoint(x: 100 + sway, y: 222))
        p.addQuadCurve(to: CGPoint(x: 66, y: 150), control: CGPoint(x: 50 + sway * 0.5, y: 190))
        p.closeSubpath()
        return p
    }
}
