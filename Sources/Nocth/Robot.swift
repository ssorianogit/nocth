import SwiftUI

private enum Palette {
    static let cyan = Color(red: 0.25, green: 0.91, blue: 1.0)
    static let cyanLight = Color(red: 0.66, green: 0.98, blue: 1.0)
    static let screenTop = Color(red: 0.07, green: 0.08, blue: 0.17)
    static let screenBottom = Color(red: 0.02, green: 0.03, blue: 0.09)
    static let purple = Color(red: 0.42, green: 0.35, blue: 0.72)
    static let purpleLight = Color(red: 0.56, green: 0.48, blue: 0.86)
    static let shellTop = Color(red: 0.36, green: 0.34, blue: 0.55)
    static let shellBottom = Color(red: 0.17, green: 0.16, blue: 0.29)
    static let blush = Color(red: 1.0, green: 0.5, blue: 0.6)
    static let tear = Color(red: 0.6, green: 0.84, blue: 1.0)
}

/// Pure function of time and mood, drawn in a 200x230 box with the feet at the bottom.
struct Robot: View {
    let t: TimeInterval
    let mood: Mood
    var grounded = true
    var perched = false
    var gaze: CGPoint?
    var hat: Hat = .none
    var costume: Costume = .none
    var poofAt: TimeInterval?

    private var bounce: CGFloat {
        var up: CGFloat = 0
        if mood == .happy { up += CGFloat(abs(sin(t * 6))) * 16 }
        if mood == .dancing { up += CGFloat(abs(sin(t * .pi * 2))) * 12 }
        if mood == .neutral {
            let phase = t.truncatingRemainder(dividingBy: 8)
            if phase < 0.5 { up += CGFloat(sin(phase / 0.5 * .pi)) * 10 }
        }
        return -up
    }

    private var squash: (x: CGFloat, y: CGFloat) {
        let breathe = CGFloat(sin(t * 2.2)) * 0.012
        switch mood {
        case .happy:
            let s = CGFloat(abs(sin(t * 6)))
            return (1.06 - 0.10 * s, 0.94 + 0.11 * s)
        case .dancing:
            let s = CGFloat(abs(sin(t * .pi * 2)))
            return (1.05 - 0.08 * s, 0.95 + 0.09 * s)
        case .surprised:
            return (0.96, 1.07)
        case .sad, .sleepy:
            let b = CGFloat(sin(t * 1.5)) * 0.01
            return (1.03 - b, 0.96 + b)
        case .asleep:
            let b = CGFloat(sin(t * 1.6)) * 0.02
            return (1.0 - b / 2, 0.97 + b)
        default:
            return (1 - breathe, 1 + breathe)
        }
    }

    private var headTilt: Double {
        switch mood {
        case .sleepy: return sin(t * 1.1) * 5
        case .asleep: return 6 + sin(t * 1.6)
        case .sad: return -3 + sin(t * 0.8) * 1.5
        case .curious: return sin(t * 3) * 3
        case .dizzy: return sin(t * 4.2) * 6
        case .dancing: return sin(t * .pi) * 8
        default: return Double(look.x) * 0.35
        }
    }

    var body: some View {
        let air = min(1.5, -bounce / 16)
        let tilt: Double = mood == .dizzy ? sin(t * 3.5) * 7 : 0
        let wobbleX: CGFloat = mood == .dizzy ? CGFloat(sin(t * 3.5)) * 4 : (mood == .stressed ? CGFloat(sin(t * 38)) * 1.4 : 0)

        ZStack {
            if grounded {
                Ellipse()
                    .fill(Color.black.opacity(0.22 - 0.08 * air))
                    .frame(width: 104 - 16 * air, height: 12)
                    .blur(radius: 2)
                    .position(x: 100, y: 220)
            }

            ZStack {
                if costume == .hero { Cape(t: t) }
                legs
                ZStack {
                    if costume == .cat || costume == .bunny { Ears(costume: costume, mood: mood, t: t) }
                    if costume == .bender {
                        BenderHead(mood: mood, t: t, look: look, showAntenna: hat == .none)
                    } else {
                        head
                        FaceCostume(costume: costume, look: look)
                        headphones
                    }
                    if costume == .astronaut { Helmet() }
                    HatView(hat: hat, t: t).offset(y: costume == .bender ? 16 : 0)
                }
                .frame(width: 200, height: 230)
                .rotationEffect(.degrees(headTilt), anchor: UnitPoint(x: 0.5, y: 0.7))
            }
            .frame(width: 200, height: 230)
            .scaleEffect(x: squash.x, y: squash.y, anchor: UnitPoint(x: 0.5, y: 0.96))
            .rotationEffect(.degrees(tilt), anchor: .bottom)
            .offset(x: wobbleX, y: bounce)

            if mood == .asleep { zzz }
            if mood == .happy { hearts }
            if mood == .dancing { notes }
            if mood == .dizzy { stars }
            if let poofAt { Poof(t: t, start: poofAt) }
        }
        .frame(width: 200, height: 230)
    }

    private var legs: some View {
        ZStack {
            ForEach(0..<2, id: \.self) { i in
                let phase = i == 0 ? 0.0 : Double.pi
                let lift: CGFloat = {
                    if mood == .dancing { return CGFloat(max(0, sin(t * .pi * 2 + phase))) * 6 }
                    if mood == .floating || perched { return CGFloat(sin(t * 3 + phase)) * 4 }
                    return 0
                }()
                let x: CGFloat = i == 0 ? 70 : 130
                let metal = costume == .bender
                Capsule()
                    .fill(LinearGradient(colors: metal ? [BenderHead.metalMid, BenderHead.metalDark] : [Palette.shellTop, Palette.shellBottom], startPoint: .top, endPoint: .bottom))
                    .frame(width: 28, height: 40)
                    .position(x: x, y: 184 - lift)
                ZStack {
                    Capsule()
                        .fill(LinearGradient(colors: metal ? [BenderHead.metalLight, BenderHead.metalMid] : [Palette.purpleLight, Palette.purple], startPoint: .top, endPoint: .bottom))
                        .frame(width: 50, height: 22)
                    Capsule()
                        .fill(Color.white.opacity(0.28))
                        .frame(width: 26, height: 5)
                        .offset(x: -6, y: -5)
                }
                .position(x: x, y: 209 - lift)
            }
        }
        .frame(width: 200, height: 230)
    }

    private var head: some View {
        let l = look
        return ZStack {
            RoundedRectangle(cornerRadius: 60, style: .continuous)
                .fill(LinearGradient(colors: [Palette.shellTop, Palette.shellBottom], startPoint: .top, endPoint: .bottom))
                .frame(width: 154, height: 140)
            Ellipse()
                .fill(Color.white.opacity(0.16))
                .frame(width: 56, height: 22)
                .rotationEffect(.degrees(-24))
                .offset(x: -42, y: -52)
            RoundedRectangle(cornerRadius: 48, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.98), Color(white: 0.76)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 126, height: 106)
            RoundedRectangle(cornerRadius: 42, style: .continuous)
                .fill(LinearGradient(colors: [Palette.screenTop, Palette.screenBottom], startPoint: .top, endPoint: .bottom))
                .frame(width: 112, height: 92)
            Capsule()
                .fill(Color.white.opacity(0.07))
                .frame(width: 34, height: 9)
                .rotationEffect(.degrees(-24))
                .offset(x: -30, y: -34)

            cheeks
            EyeView(mood: mood, isLeft: true, t: t).offset(x: -25 + l.x, y: -7 + l.y)
            EyeView(mood: mood, isLeft: false, t: t).offset(x: 25 + l.x, y: -7 + l.y)
            MouthView(mood: mood, t: t).offset(x: l.x * 0.5, y: 24 + l.y * 0.5)
            if mood == .sad { tear(l) }
            if mood == .stressed { sweat }
        }
        .position(x: 100, y: 98)
    }

    private var cheeks: some View {
        let strength: Double = (mood == .happy || mood == .dancing) ? 0.55 : (mood == .sad ? 0.1 : 0.25)
        return ZStack {
            Ellipse().fill(Palette.blush.opacity(strength)).frame(width: 18, height: 10).offset(x: -42, y: 17)
            Ellipse().fill(Palette.blush.opacity(strength)).frame(width: 18, height: 10).offset(x: 42, y: 17)
        }
    }

    private func tear(_ l: CGPoint) -> some View {
        let p = (t * 0.6).truncatingRemainder(dividingBy: 1)
        return Capsule()
            .fill(Palette.tear)
            .frame(width: 7, height: 11)
            .opacity(1 - p * p)
            .offset(x: -36 + l.x, y: 14 + p * 22 + l.y)
    }

    private var sweat: some View {
        ZStack {
            ForEach(0..<2, id: \.self) { i in
                let p = CGFloat((t * 0.7 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1))
                Capsule()
                    .fill(Palette.tear)
                    .frame(width: 7, height: 11)
                    .opacity(1 - p * p)
                    .offset(x: i == 0 ? 62 : -62, y: -50 + p * 34)
            }
        }
    }

    private var headphones: some View {
        ZStack {
            Circle()
                .trim(from: 0.5, to: 1)
                .stroke(
                    LinearGradient(colors: [Palette.purpleLight, Palette.purple], startPoint: .top, endPoint: .bottom),
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .frame(width: 172, height: 172)
                .position(x: 100, y: 94)
            cup.position(x: 15, y: 102)
            cup.position(x: 185, y: 102)
        }
        .frame(width: 200, height: 230)
    }

    private var cup: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(LinearGradient(colors: [Palette.purpleLight, Palette.purple], startPoint: .top, endPoint: .bottom))
                .frame(width: 24, height: 60)
            Capsule()
                .stroke(Palette.cyan, lineWidth: 3)
                .frame(width: 10, height: 38)
                .shadow(color: Palette.cyan.opacity(0.9), radius: 5)
        }
    }

    private var zzz: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                let p = (t * 0.45 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                Text("z")
                    .font(.system(size: 11 + 11 * p, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .opacity(1 - p)
                    .shadow(color: .black.opacity(0.5), radius: 2)
                    .position(x: 150 + p * 22, y: 30 - p * 24)
            }
        }
        .frame(width: 200, height: 230)
    }

    private var stars: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                let a = t * 4 + Double(i) * 2 * .pi / 3
                Text("★")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color(red: 1.0, green: 0.85, blue: 0.3))
                    .shadow(color: .black.opacity(0.3), radius: 1.5)
                    .position(x: 100 + CGFloat(cos(a)) * 40, y: 18 + CGFloat(sin(a)) * 9)
            }
        }
        .frame(width: 200, height: 230)
    }

    private var notes: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                let p = CGFloat((t * 0.8 + Double(i) / 3).truncatingRemainder(dividingBy: 1))
                let sway = CGFloat(sin(t * 4 + Double(i) * 2)) * 6
                let baseX: CGFloat = i == 0 ? 22 : (i == 1 ? 178 : 150)
                Text(i == 1 ? "♫" : "♪")
                    .font(.system(size: 14 + 4 * CGFloat(sin(p * .pi)), weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.cyan)
                    .opacity(1 - p)
                    .shadow(color: .black.opacity(0.3), radius: 1.5)
                    .position(x: baseX + sway, y: 70 - p * 50)
            }
        }
        .frame(width: 200, height: 230)
    }

    private var hearts: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                let p = CGFloat((t * 0.7 + Double(i) / 3).truncatingRemainder(dividingBy: 1))
                let sway = CGFloat(sin(t * 3 + Double(i) * 2)) * 6
                Text("♥")
                    .font(.system(size: 10 + 6 * CGFloat(sin(p * .pi)), design: .rounded))
                    .foregroundStyle(Palette.blush)
                    .opacity(1 - p)
                    .shadow(color: .black.opacity(0.3), radius: 1.5)
                    .position(x: CGFloat(76 + i * 24) + sway, y: 26 - p * 22)
            }
        }
        .frame(width: 200, height: 230)
    }

    private var look: CGPoint {
        switch mood {
        case .busy: return CGPoint(x: sin(t * 5) * 8, y: 0)
        case .asleep, .happy, .dizzy, .dancing: return .zero
        case .stressed: return CGPoint(x: CGFloat(sin(t * 8)) * 7, y: 0)
        case .floating: return CGPoint(x: CGFloat(sin(t * 0.8)) * 4, y: -4)
        case .curious, .surprised: return CGPoint(x: 0, y: -3)
        case .sad: return CGPoint(x: sin(t * 0.5) * 3, y: 6)
        default:
            if let gaze { return CGPoint(x: gaze.x * 8, y: gaze.y * 5) }
            return CGPoint(x: sin(t * 0.7) * 6, y: sin(t * 0.43) * 2)
        }
    }
}

struct EyeView: View {
    let mood: Mood
    let isLeft: Bool
    let t: TimeInterval

    var body: some View {
        eye
            .frame(width: 40, height: 50)
    }

    @ViewBuilder
    private var eye: some View {
        switch mood {
        case .happy, .dancing:
            HappyArc(up: true)
                .stroke(Palette.cyan, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .frame(width: 28, height: 14)
                .offset(y: 3)
                .shadow(color: Palette.cyan.opacity(0.75), radius: 7)
        case .dizzy:
            SpiralShape()
                .stroke(Palette.cyan, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .frame(width: 28, height: 28)
                .rotationEffect(.degrees(t * 360))
                .shadow(color: Palette.cyan.opacity(0.7), radius: 6)
        case .asleep:
            HappyArc(up: false)
                .stroke(Palette.cyan, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .frame(width: 24, height: 8)
                .offset(y: 2)
                .shadow(color: Palette.cyan.opacity(0.6), radius: 5)
        default:
            roundEye
        }
    }

    private var roundEye: some View {
        let s = spec
        let h = max(4, s.h * blink)
        return ZStack {
            RoundedRectangle(cornerRadius: s.w / 2, style: .continuous)
                .fill(LinearGradient(colors: [Palette.cyanLight, Palette.cyan], startPoint: .top, endPoint: .bottom))
            Circle()
                .fill(Color.white.opacity(0.95))
                .frame(width: s.w * s.shine)
                .offset(x: -s.w * 0.17, y: -h * 0.2)
            Circle()
                .fill(Color.white.opacity(0.6))
                .frame(width: s.w * s.shine * 0.45)
                .offset(x: s.w * 0.2, y: h * 0.2)
        }
        .frame(width: s.w, height: h)
        .mask {
            LidShape(coverage: s.lid, tilt: isLeft ? s.tilt : -s.tilt)
                .fill(Color.black)
                .frame(width: s.w, height: h)
        }
        .shadow(color: Palette.cyan.opacity(0.7), radius: 8)
    }

    private var spec: (w: CGFloat, h: CGFloat, lid: CGFloat, tilt: CGFloat, shine: CGFloat) {
        switch mood {
        case .sad: return (28, 36, 0.08, 0.5, 0.42)
        case .sleepy: return (28, 34, 0.4 + 0.1 * CGFloat(sin(t * 1.3)), 0, 0.3)
        case .surprised: return (30, 44, 0, 0, 0.4)
        case .curious: return (32, 42, 0, 0, 0.4)
        case .busy: return (24, 24, 0, 0, 0.36)
        default: return (28, 36, 0, 0, 0.36)
        }
    }

    private var blink: CGFloat {
        let period = mood == .sleepy ? 3.1 : 4.6
        let duration = mood == .sleepy ? 0.45 : 0.16
        let phase = t.truncatingRemainder(dividingBy: period)
        guard phase < duration else { return 1 }
        return 1 - 0.92 * CGFloat(sin(phase / duration * .pi))
    }
}

struct MouthView: View {
    let mood: Mood
    let t: TimeInterval

    var body: some View {
        mouth
            .shadow(color: Palette.cyan.opacity(0.6), radius: 4)
    }

    @ViewBuilder
    private var mouth: some View {
        switch mood {
        case .happy, .dancing:
            OpenSmile()
                .fill(Palette.cyan)
                .frame(width: 20, height: 11)
        case .dizzy, .stressed:
            WavyLine(phase: t * 8)
                .stroke(Palette.cyan, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 18, height: 6)
        case .neutral, .curious, .floating:
            SmileShape(up: false)
                .stroke(Palette.cyan, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .frame(width: 14, height: 5)
        case .sad:
            SmileShape(up: true)
                .stroke(Palette.cyan, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .frame(width: 12, height: 5)
                .offset(y: 2)
        case .sleepy:
            Ellipse()
                .fill(Palette.cyan.opacity(0.8))
                .frame(width: 6 + 1.5 * CGFloat(sin(t * 1.3)), height: 5)
        case .asleep:
            let b = CGFloat(sin(t * 1.6))
            Ellipse()
                .fill(Palette.cyan.opacity(0.8))
                .frame(width: 7 + 2 * b, height: 6 + 2 * b)
        case .surprised:
            Ellipse()
                .stroke(Palette.cyan, lineWidth: 3)
                .frame(width: 10, height: 13)
        case .busy:
            Ellipse()
                .fill(Palette.cyan)
                .frame(width: 14, height: 4 + 7 * CGFloat(abs(sin(t * 10))))
        }
    }
}

/// Curve through the top (up) or bottom (down) of the rect.
struct HappyArc: Shape {
    var up: Bool

    func path(in r: CGRect) -> Path {
        var p = Path()
        if up {
            p.move(to: CGPoint(x: r.minX, y: r.maxY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY), control: CGPoint(x: r.midX, y: r.minY - r.height))
        } else {
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.midX, y: r.maxY + r.height))
        }
        return p
    }
}

struct SmileShape: Shape {
    var up: Bool

    func path(in r: CGRect) -> Path {
        var p = Path()
        if up {
            p.move(to: CGPoint(x: r.minX, y: r.maxY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY), control: CGPoint(x: r.midX, y: 2 * r.minY - r.maxY))
        } else {
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.midX, y: 2 * r.maxY - r.minY))
        }
        return p
    }
}

struct OpenSmile: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.minY), control: CGPoint(x: r.midX, y: 2 * r.maxY - r.minY))
        p.closeSubpath()
        return p
    }
}

struct SpiralShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let center = CGPoint(x: r.midX, y: r.midY)
        let maxRadius = min(r.width, r.height) / 2
        let steps = 80
        for i in 0...steps {
            let f = Double(i) / Double(steps)
            let angle = f * 2.4 * 2 * .pi
            let radius = maxRadius * CGFloat(f)
            let point = CGPoint(x: center.x + radius * CGFloat(cos(angle)), y: center.y + radius * CGFloat(sin(angle)))
            if i == 0 { p.move(to: point) } else { p.addLine(to: point) }
        }
        return p
    }
}

struct WavyLine: Shape {
    var phase: Double

    func path(in r: CGRect) -> Path {
        var p = Path()
        let steps = 24
        for i in 0...steps {
            let f = Double(i) / Double(steps)
            let y = r.midY + CGFloat(sin(f * 3 * 2 * .pi + phase)) * r.height / 2
            let point = CGPoint(x: r.minX + r.width * CGFloat(f), y: y)
            if i == 0 { p.move(to: point) } else { p.addLine(to: point) }
        }
        return p
    }
}

/// Visible region is everything below a line whose end heights are set by coverage and tilt.
struct LidShape: Shape {
    var coverage: CGFloat
    var tilt: CGFloat

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: r.height * (coverage + tilt / 2)))
        p.addLine(to: CGPoint(x: r.width, y: r.height * (coverage - tilt / 2)))
        p.addLine(to: CGPoint(x: r.width, y: r.height))
        p.addLine(to: CGPoint(x: 0, y: r.height))
        p.closeSubpath()
        return p
    }
}
