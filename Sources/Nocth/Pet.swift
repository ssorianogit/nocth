import AppKit
import Network
import UniformTypeIdentifiers

enum Mood: String, CaseIterable {
    case neutral, happy, sad, sleepy, asleep, surprised, curious, busy, dizzy, floating, dancing, stressed
}

struct Chip: Identifiable {
    let id = UUID()
    let title: String
    let action: () -> Void
}

struct MenuState {
    let prompt: String
    let rows: [[Chip]]
}

enum MenuPage {
    case root, dress, timer, shot, more
}

@MainActor
final class Pet: NSObject, ObservableObject {
    /// Everything is laid out in a 240x380 logical space and shown at this scale.
    nonisolated static let scale: CGFloat = 0.85
    static let logicalSize = NSSize(width: 240, height: 380)
    static let windowSize = NSSize(width: logicalSize.width * scale, height: logicalSize.height * scale)
    /// Window y (bottom origin, logical units) above which clicks belong to the speech-bubble menu while it is open.
    static let menuBottom: CGFloat = 232

    @Published private(set) var mood: Mood = .neutral
    @Published private(set) var isAirborne = false
    @Published private(set) var isPerched = false
    @Published private(set) var bubble: String?
    @Published private(set) var chuteOpenedAt: TimeInterval?
    @Published private(set) var hat: Hat = .none
    @Published private(set) var costume: Costume = .none
    @Published private(set) var poofAt: TimeInterval?
    @Published private(set) var menu: MenuState?
    @Published private(set) var gaze: CGPoint?
    @Published private(set) var frameInterval = 1.0 / 30

    var debugLog: [String] = []
    var chipFrames: [UUID: CGRect] = [:]

    private enum Tuning {
        static let tick: CGFloat = 1.0 / 30
        static let footPadding: CGFloat = (8 * Pet.scale).rounded()
        static let sidePadding: CGFloat = (20 * Pet.scale).rounded()
        static let bodyHeight: CGFloat = (230 * Pet.scale).rounded()
        static let gravity: CGFloat = 2400
        static let chuteTrigger: CGFloat = -300
        static let chuteMinHeight: CGFloat = 140
        static let chuteFall: CGFloat = 110
        static let hardLanding: CGFloat = 650
        static let maxThrow: CGFloat = 2000
        static let shakeSpeed: CGFloat = 600
        static let dizzyGain = 0.6
        static let dizzyDecay = 0.2
        static let dizzyEnter = 1.0
        static let dizzyExit = 0.2
        static let drainPerSecond = 0.0012
        static let restPerSecond = 0.01
        static let sleepyBelow = 0.35
        static let asleepBelow = 0.08
        static let wakeAbove = 0.95
        static let groggyEnergy = 0.3
        static let mealEnergy = 0.15
        static let sadAfter: TimeInterval = 300
        static let minSavings = 0.03
        static let firstLookChange: ClosedRange<Double> = 45...90
        static let lookChange: ClosedRange<Double> = 90...240
        static let menuTimeout: TimeInterval = 10
        static let dropTimeout: TimeInterval = 8
        static let chatter: ClosedRange<Double> = 20...45
        static let activeFrame = 1.0 / 30
        static let calmFrame = 1.0 / 15
        static let calmPropellerFrame = 1.0 / 24
        static let sleepFrame = 1.0 / 8
        static let awayAfter: TimeInterval = 300
        static let gazeRange: CGFloat = 500
        static let perchWait: ClosedRange<Double> = 60...180
        static let perchStay: ClosedRange<Double> = 40...120
        static let perchCheck: TimeInterval = 0.25
        static let jumpDuration: TimeInterval = 0.9
        static let lowBattery = 20
        static let pomodoroWork = 25
        static let pomodoroRest = 5
        static let cpuHigh = 0.80
        static let cpuLow = 0.60
        static let cpuHighSeconds = 8
        static let cpuLowSeconds = 6
        static let diskLowBytes: Int64 = 10_000_000_000
        static let diskWarnEvery: TimeInterval = 6 * 3600
        static let offlineAnnounceAfter: TimeInterval = 5
    }

    private static let hatKey = "hat"
    private static let costumeKey = "costume"
    private static let rotateKey = "rotateLooks"
    private static let danceKey = "dance"
    private static let perchKey = "perch"
    private static let trashKey = "trashOriginals"
    private static let savedBytesKey = "savedBytes"
    private static let savedFilesKey = "savedFiles"
    private static let cityKey = "city"
    private static let shotKey = "shotClipboard"

    private struct Perch {
        var id: Int
        var supportY: CGFloat
        var offsetX: CGFloat
    }

    private struct Jump {
        let from: NSPoint
        let to: NSPoint
        let start: Date
        let duration: TimeInterval
        let arc: CGFloat
        let target: Perch?
    }

    private struct Job {
        let url: URL
        let action: Compressor.Action
    }

    private enum PomodoroPhase {
        case work, rest
    }

    private struct Countdown {
        var end: Date
        var label: String
        var phase: PomodoroPhase?
    }

    private weak var panel: NSPanel?
    private let timeScale: Double
    private var timer: Timer?

    private var energy = 1.0
    private var asleep = false
    private var away = false
    private var awaySince = Date()
    private var targeted = false
    private var compressing = false
    private var dragging = false
    private var dizzy = false
    private var dizzyMeter = 0.0
    private var lastInteraction = Date()
    private var reaction: (mood: Mood, until: Date)?
    private var bubbleUntil: Date?
    private var menuClosesAt = Date.distantFuture
    private var menuTimeoutAction: ((Pet) -> Void)?
    private var nextLookChange = Date.distantFuture
    private var nextChatter = Date.distantFuture
    private var lastLine = ""

    private var rotateLooks = true
    private var danceEnabled = true
    private var perchEnabled = true
    private var trashOriginals = false
    private var savedBytes: Int64 = 0
    private var savedFiles = 0

    private var probeTicks = 0
    private var nextProbe = Date()
    private var audioPlaying = false
    private var battery: SystemProbe.Battery?
    private var nextBatteryWarning = Date()

    private var perch: Perch?
    private var jump: Jump?
    private var nextPerch = Date.distantFuture
    private var perchUntil = Date.distantFuture
    private var nextPerchCheck = Date.distantFuture

    private var countdown: Countdown?

    private var stressed = false
    private var highSeconds = 0
    private var calmSeconds = 0
    private var lastCPUTicks: (busy: UInt64, total: UInt64)?
    private var nextDiskWarning = Date()
    private var offlineSince: Date?
    private var offlineAnnounced = false
    private var networkMonitor: NWPathMonitor?

    private var capturing = false
    private var shotClipboard = false

    private var vx: CGFloat = 0
    private var vy: CGFloat = 0
    private var downPoint = NSPoint.zero
    private var grab = NSPoint.zero
    private var lastSample: (point: NSPoint, time: Date)?
    private var velocity = CGPoint.zero

    private var pending: [Job] = []
    private var worker: Task<Void, Never>?

    override init() {
        timeScale = Double(ProcessInfo.processInfo.environment["NOCTH_TIMESCALE"] ?? "") ?? 1
        super.init()
        let defaults = UserDefaults.standard
        hat = Hat(rawValue: defaults.string(forKey: Self.hatKey) ?? "") ?? .none
        costume = Costume(rawValue: defaults.string(forKey: Self.costumeKey) ?? "") ?? .none
        rotateLooks = defaults.object(forKey: Self.rotateKey) as? Bool ?? true
        danceEnabled = defaults.object(forKey: Self.danceKey) as? Bool ?? true
        perchEnabled = defaults.object(forKey: Self.perchKey) as? Bool ?? true
        trashOriginals = defaults.bool(forKey: Self.trashKey)
        shotClipboard = defaults.bool(forKey: Self.shotKey)
        savedBytes = Int64(defaults.integer(forKey: Self.savedBytesKey))
        savedFiles = defaults.integer(forKey: Self.savedFilesKey)
        scheduleLookChange(first: true)
        scheduleChatter()
        schedulePerch()
        startNetworkMonitor()
    }

    func attach(to panel: NSPanel) {
        self.panel = panel
        if let vis = (panel.screen ?? NSScreen.main)?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: vis.midX - panel.frame.width / 2, y: vis.minY - Tuning.footPadding))
        }
        let timer = Timer(timeInterval: Double(Tuning.tick), repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    // MARK: Simulation

    private func tick() {
        guard let panel else { return }
        let now = Date()
        let scaled = Double(Tuning.tick) * timeScale

        probe(now)

        if asleep {
            energy = min(1, energy + Tuning.restPerSecond * scaled)
            if energy >= Tuning.wakeAbove && !away { wake(energy: energy, greeting: "Morning!") }
        } else if !compressing {
            energy = max(0, energy - Tuning.drainPerSecond * scaled)
            if energy <= Tuning.asleepBelow { fallAsleep() }
        }

        dizzyMeter = max(0, dizzyMeter - Tuning.dizzyDecay * Double(Tuning.tick))
        if !dizzy && dizzyMeter >= Tuning.dizzyEnter {
            dizzy = true
            say("So dizzy...", for: 3)
        } else if dizzy && dizzyMeter <= Tuning.dizzyExit {
            dizzy = false
            say("Better now", for: 1.5)
        }

        if menu != nil && (now >= menuClosesAt || dragging || isAirborne) {
            let action = now >= menuClosesAt ? menuTimeoutAction : nil
            closeMenu()
            action?(self)
        }

        if let c = countdown, now >= c.end { fire(c, now: now) }

        let quiet = !dragging && !compressing && !isAirborne && menu == nil && chuteOpenedAt == nil && jump == nil
        let idle = quiet && !asleep && !away
        if rotateLooks && idle && now >= nextLookChange {
            rotateLook(manual: false)
        }

        if idle && !dizzy && !targeted {
            if perch == nil {
                if perchEnabled && now >= nextPerch { startPerch() }
            } else if !perchEnabled || now >= perchUntil {
                hopDown()
            }
        }

        if now >= nextChatter {
            if quiet && !away && bubble == nil && !dizzy && !targeted { chatter() }
            scheduleChatter()
        }

        followPerch(panel, now: now)
        updateGaze(panel)
        move(panel, now: now)
        updateMood(now)
        if let until = bubbleUntil, now >= until {
            bubble = nil
            bubbleUntil = nil
        }
    }

    // MARK: Probes

    private func probe(_ now: Date) {
        guard now >= nextProbe else { return }
        nextProbe = now.addingTimeInterval(1)
        probeTicks += 1
        if probeTicks % 2 == 0 { audioPlaying = SystemProbe.audioIsPlaying() }
        if probeTicks == 1 || probeTicks % 60 == 0 { checkBattery(now) }
        if probeTicks % 2 == 0 { checkLoad() }
        if probeTicks == 3 || probeTicks % 300 == 0 { checkDisk(now) }
        checkNetwork(now)
        checkPresence(now)
    }

    private func checkPresence(_ now: Date) {
        let idle = SystemProbe.idleSeconds()
        if !away {
            if idle * timeScale > Tuning.awayAfter && !audioPlaying && !dragging && !compressing {
                away = true
                awaySince = now
                closeMenu()
                if !asleep { fallAsleep() }
            }
        } else if idle < 2 {
            away = false
            let gone = now.timeIntervalSince(awaySince)
            wake(energy: 0.8, greeting: gone > 3600 ? "There you are! I missed you." : "Welcome back!")
        }
    }

    private func checkBattery(_ now: Date) {
        let previous = battery
        battery = SystemProbe.battery()
        guard let current = battery else { return }
        if let previous, previous.charging != current.charging {
            react(.happy, for: 3, say: current.charging ? "Ahh, power!" : "Unplugged!")
        } else if current.percent <= Tuning.lowBattery && !current.charging && now >= nextBatteryWarning {
            nextBatteryWarning = now.addingTimeInterval(600)
            react(.sad, for: 5, say: "Battery at \(current.percent)%. Plug me in?")
        }
    }

    private func updateGaze(_ panel: NSPanel) {
        var next: CGPoint?
        if !asleep && !dragging && menu == nil && !dizzy {
            let mouse = NSEvent.mouseLocation
            let head = CGPoint(x: panel.frame.minX + 120 * Pet.scale, y: panel.frame.minY + 132 * Pet.scale)
            let dx = mouse.x - head.x
            let dy = mouse.y - head.y
            if hypot(dx, dy) < Tuning.gazeRange {
                let x = max(-1, min(1, dx / 250))
                let y = max(-1, min(1, -dy / 250))
                next = CGPoint(x: (x * 10).rounded() / 10, y: (y * 10).rounded() / 10)
            }
        }
        if next != gaze { gaze = next }
    }

    // MARK: Movement

    private func floorY(of panel: NSPanel) -> CGFloat? {
        (panel.screen ?? NSScreen.main).map { $0.visibleFrame.minY - Tuning.footPadding }
    }

    private func place(_ panel: NSPanel, _ origin: NSPoint) {
        let current = panel.frame.origin
        if abs(origin.x - current.x) > 0.01 || abs(origin.y - current.y) > 0.01 { panel.setFrameOrigin(origin) }
    }

    private func move(_ panel: NSPanel, now: Date) {
        if dragging {
            setAirborne(true)
            return
        }
        guard let screen = panel.screen ?? NSScreen.main else { return }
        let vis = screen.visibleFrame
        let screenFloor = vis.minY - Tuning.footPadding
        let minX = vis.minX - Tuning.sidePadding
        let maxX = vis.maxX - panel.frame.width + Tuning.sidePadding
        let ceilingY = vis.maxY - Tuning.bodyHeight
        var origin = panel.frame.origin
        let dt = Tuning.tick

        if let j = jump {
            let p = CGFloat(min(1, now.timeIntervalSince(j.start) / j.duration))
            origin = NSPoint(
                x: j.from.x + (j.to.x - j.from.x) * p,
                y: j.from.y + (j.to.y - j.from.y) * p + j.arc * 4 * p * (1 - p)
            )
            if p >= 1 { endJump(j, now: now) }
            place(panel, origin)
            setAirborne(true)
            setPerched(perch != nil)
            return
        }

        let floorY = perch?.supportY ?? screenFloor

        if origin.y > floorY + 0.5 || vy > 0 {
            vy -= Tuning.gravity * dt
            if chuteOpenedAt != nil {
                vy = max(vy, -Tuning.chuteFall)
                vx *= 0.9
                origin.x += CGFloat(sin(now.timeIntervalSinceReferenceDate * 1.5)) * 18 * dt
            } else {
                vx *= 0.995
                if vy < Tuning.chuteTrigger && origin.y - floorY > Tuning.chuteMinHeight { openChute() }
            }
            origin.x += vx * dt
            origin.y += vy * dt
            if origin.y > ceilingY {
                origin.y = ceilingY
                vy = -abs(vy) * 0.3
            }
            if origin.y <= floorY {
                origin.y = floorY
                land()
            }
        } else {
            origin.y = floorY
            if vx != 0 {
                origin.x += vx * dt
                vx *= 0.8
                if abs(vx) < 5 { vx = 0 }
            }
        }

        if origin.x < minX {
            origin.x = minX
            vx = abs(vx) * 0.5
        } else if origin.x > maxX {
            origin.x = maxX
            vx = -abs(vx) * 0.5
        }

        place(panel, origin)
        setAirborne(origin.y > floorY + 0.5)
        setPerched(perch != nil)
    }

    private func openChute() {
        chuteOpenedAt = Date().timeIntervalSinceReferenceDate
    }

    private func land() {
        let impact = -vy
        vy = 0
        if chuteOpenedAt != nil {
            chuteOpenedAt = nil
            vx = 0
            react(.happy, for: 1.5, say: "Phew!")
        } else if impact > Tuning.hardLanding {
            vx *= 0.5
            react(.sad, for: 1.4, say: "Oof!")
        } else {
            react(.happy, for: 0.8)
        }
    }

    // MARK: Perching on windows

    private func schedulePerch() {
        nextPerch = Date().addingTimeInterval(Double.random(in: Tuning.perchWait) / timeScale)
    }

    /// Jumps onto the top edge of a random on-screen window that leaves room above it.
    @discardableResult
    func startPerch() -> Bool {
        schedulePerch()
        guard let panel, jump == nil, perch == nil, let screen = panel.screen ?? NSScreen.main else { return false }
        let vis = screen.visibleFrame
        let width = panel.frame.width
        let candidates = SystemProbe.windowTops().filter {
            $0.maxX - $0.minX >= width + 40
                && $0.minX >= vis.minX - 50 && $0.maxX <= vis.maxX + 50
                && $0.topY >= vis.minY + 80 && $0.topY <= vis.maxY - Tuning.bodyHeight
        }
        guard let target = candidates.randomElement() else { return false }

        let x = CGFloat.random(in: target.minX...(target.maxX - width))
        let support = target.topY - Tuning.footPadding
        let from = panel.frame.origin
        let to = NSPoint(x: x, y: support)
        jump = Jump(
            from: from, to: to, start: Date(), duration: Tuning.jumpDuration,
            arc: max(60, abs(to.y - from.y) * 0.25 + 50),
            target: Perch(id: target.id, supportY: support, offsetX: x - target.minX)
        )
        react(.happy, for: Tuning.jumpDuration, say: "Hup!")
        return true
    }

    private func hopDown() {
        guard let panel, jump == nil, let floor = floorY(of: panel) else { return }
        let from = panel.frame.origin
        jump = Jump(
            from: from, to: NSPoint(x: from.x, y: floor), start: Date(),
            duration: Tuning.jumpDuration, arc: 40, target: nil
        )
        perch = nil
        schedulePerch()
        react(.happy, for: Tuning.jumpDuration)
    }

    private func endJump(_ j: Jump, now: Date) {
        jump = nil
        vx = 0
        vy = 0
        perch = j.target
        if j.target != nil {
            perchUntil = now.addingTimeInterval(Double.random(in: Tuning.perchStay))
            nextPerchCheck = now
            react(.happy, for: 1.2, say: choose(["Made it!", "Nice view up here!", "Top of the world!"]))
        }
    }

    /// Keeps the pet riding its window and drops it when the window leaves or moves far.
    private func followPerch(_ panel: NSPanel, now: Date) {
        guard let current = perch, jump == nil, now >= nextPerchCheck else { return }
        nextPerchCheck = now.addingTimeInterval(Tuning.perchCheck)
        guard let screen = panel.screen ?? NSScreen.main,
              let window = SystemProbe.windowTops().first(where: { $0.id == current.id })
        else {
            perch = nil
            return
        }
        let support = window.topY - Tuning.footPadding
        guard abs(support - current.supportY) < 80, window.topY <= screen.visibleFrame.maxY - Tuning.bodyHeight else {
            perch = nil
            return
        }
        perch = Perch(id: current.id, supportY: support, offsetX: current.offsetX)
        let x = min(max(window.minX + current.offsetX, window.minX - Tuning.sidePadding),
                    window.maxX - panel.frame.width + Tuning.sidePadding)
        place(panel, NSPoint(x: x, y: support))
    }

    // MARK: Mood

    private func updateMood(_ now: Date) {
        let next: Mood
        if dizzy {
            next = .dizzy
        } else if dragging {
            next = .surprised
        } else if chuteOpenedAt != nil {
            next = .floating
        } else if isAirborne && vy < -400 {
            next = .surprised
        } else if compressing {
            next = .busy
        } else if targeted || menu != nil {
            next = .curious
        } else if stressed && !asleep {
            next = .stressed
        } else if danceEnabled && audioPlaying && !asleep && !away {
            next = .dancing
        } else if let r = reaction, now < r.until {
            next = r.mood
        } else if asleep {
            next = .asleep
        } else if energy < Tuning.sleepyBelow {
            next = .sleepy
        } else if now.timeIntervalSince(lastInteraction) * timeScale > Tuning.sadAfter {
            next = .sad
        } else {
            next = .neutral
        }
        if next != mood { mood = next }

        let calmMood = [Mood.neutral, .sad, .sleepy, .asleep].contains(next)
        let justChanged = poofAt.map { now.timeIntervalSinceReferenceDate - $0 < 1 } ?? false
        let calm = calmMood && !isAirborne && chuteOpenedAt == nil && !justChanged
        let interval: Double
        if !calm {
            interval = Tuning.activeFrame
        } else if next == .asleep {
            interval = Tuning.sleepFrame
        } else {
            interval = hat == .propeller ? Tuning.calmPropellerFrame : Tuning.calmFrame
        }
        if interval != frameInterval { frameInterval = interval }
    }

    private func setAirborne(_ value: Bool) {
        if isAirborne != value { isAirborne = value }
    }

    private func setPerched(_ value: Bool) {
        if isPerched != value { isPerched = value }
    }

    private func fallAsleep() {
        asleep = true
        bubble = nil
        bubbleUntil = nil
    }

    private func wake(energy newEnergy: Double, greeting: String?) {
        asleep = false
        energy = max(energy, newEnergy)
        if let greeting { say(greeting, for: 2) }
    }

    private func react(_ mood: Mood, for seconds: TimeInterval, say text: String? = nil) {
        reaction = (mood, Date().addingTimeInterval(seconds))
        if let text { say(text, for: seconds) }
    }

    private func say(_ text: String, for seconds: TimeInterval) {
        bubble = text
        bubbleUntil = seconds.isFinite ? Date().addingTimeInterval(seconds) : .distantFuture
    }

    // MARK: Input

    func mouseDown() {
        downPoint = NSEvent.mouseLocation
    }

    func mouseDragged() {
        guard let panel else { return }
        let m = NSEvent.mouseLocation
        let now = Date()
        if !dragging {
            guard hypot(m.x - downPoint.x, m.y - downPoint.y) > 3 else { return }
            dragging = true
            closeMenu()
            say(choose(["Whoa!", "Hey!", "Up we go!"]), for: 1.5)
            grab = NSPoint(x: downPoint.x - panel.frame.origin.x, y: downPoint.y - panel.frame.origin.y)
            perch = nil
            jump = nil
            chuteOpenedAt = nil
            vx = 0
            vy = 0
            velocity = .zero
            lastSample = (m, now)
            if asleep { wake(energy: Tuning.groggyEnergy, greeting: nil) }
        }
        panel.setFrameOrigin(NSPoint(x: m.x - grab.x, y: m.y - grab.y))
        trackMotion(to: m, at: now)
    }

    private func trackMotion(to point: NSPoint, at now: Date) {
        guard let last = lastSample else {
            lastSample = (point, now)
            return
        }
        let dt = now.timeIntervalSince(last.time)
        guard dt > 0.004 else { return }
        let dx = point.x - last.point.x
        let dy = point.y - last.point.y
        let speed = hypot(dx, dy) / dt
        velocity = CGPoint(
            x: velocity.x * 0.5 + (dx / dt) * 0.5,
            y: velocity.y * 0.5 + (dy / dt) * 0.5
        )
        if speed > Tuning.shakeSpeed {
            let gain = Double(speed - Tuning.shakeSpeed) / 1000 * Tuning.dizzyGain * dt
            dizzyMeter = min(1.2, dizzyMeter + gain)
        }
        lastSample = (point, now)
    }

    func mouseUp(clickCount: Int) {
        lastInteraction = Date()
        guard dragging else {
            if clickCount >= 2 {
                openMenu()
            } else if menu != nil {
                closeMenu()
            } else {
                poke()
            }
            return
        }
        dragging = false
        let now = Date()
        if let sample = lastSample, now.timeIntervalSince(sample.time) < 0.08 {
            vx = max(-Tuning.maxThrow, min(Tuning.maxThrow, velocity.x))
            vy = max(-Tuning.maxThrow, min(Tuning.maxThrow, velocity.y))
            if hypot(vx, vy) > 900 { say(choose(["Wheee!", "Flyyyy!", "Weeeee!"]), for: 1.5) }
        } else {
            vx = 0
            vy = 0
        }
        lastSample = nil
        schedulePerch()
        if let panel, let floor = floorY(of: panel), panel.frame.origin.y <= floor + 0.5 {
            react(.happy, for: 1)
        }
    }

    private func poke() {
        lastInteraction = Date()
        if asleep {
            away = false
            wake(energy: Tuning.groggyEnergy, greeting: nil)
            react(.surprised, for: 1)
        } else {
            react(.happy, for: 1.2, say: choose(["Hehe!", "That tickles!", "Boop!", "Hi there!", "Again!"]))
        }
    }

    func setTargeted(_ value: Bool) {
        guard targeted != value else { return }
        targeted = value
        if value {
            closeMenu()
            if asleep { wake(energy: 0.4, greeting: nil) }
            say("Ooh, a file!", for: .infinity)
        } else if !compressing {
            bubble = nil
            bubbleUntil = nil
        }
    }

    // MARK: Files

    /// Asks what to do with dropped files. If nobody answers, the default action runs.
    func handleDrop(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        lastInteraction = Date()
        if asleep { wake(energy: 0.4, greeting: nil) }
        bubble = nil
        bubbleUntil = nil

        let allZips = urls.allSatisfy { $0.pathExtension.lowercased() == "zip" }
        let convertible = urls.allSatisfy { isImage($0) && !isJPEG($0) }
        let name = urls.count == 1 ? shortened(urls[0].lastPathComponent) : "\(urls.count) files"

        var actions: [Chip]
        let fallback: Compressor.Action
        if allZips {
            actions = [chip("Unzip") { $0.runDrop(urls, .unzip) }]
            fallback = .unzip
        } else {
            actions = [chip("Squish") { $0.runDrop(urls, .squish) }]
            if convertible { actions.append(chip("To JPG") { $0.runDrop(urls, .jpeg) }) }
            actions.append(chip("Zip") { $0.runDrop(urls, .zip) })
            fallback = .squish
        }
        show(
            MenuState(prompt: "\(name): what now?", rows: [actions, [chip("Cancel") { $0.closeMenu() }]]),
            timeout: Tuning.dropTimeout,
            onTimeout: { $0.runDrop(urls, fallback) }
        )
    }

    private func runDrop(_ urls: [URL], _ action: Compressor.Action) {
        closeMenu()
        lastInteraction = Date()
        pending.append(contentsOf: urls.map { Job(url: $0, action: action) })
        if worker == nil {
            worker = Task { await drain() }
        }
    }

    private func contentType(_ url: URL) -> UTType? {
        (try? url.resourceValues(forKeys: [.contentTypeKey]))?.contentType
    }

    private func isImage(_ url: URL) -> Bool { contentType(url)?.conforms(to: .image) == true }

    private func isJPEG(_ url: URL) -> Bool { contentType(url)?.conforms(to: .jpeg) == true }

    private func shortened(_ name: String) -> String {
        name.count > 22 ? String(name.prefix(19)) + "..." : name
    }

    private func drain() async {
        while !pending.isEmpty {
            let job = pending.removeFirst()
            compressing = true
            say("Nom nom...", for: .infinity)
            let result: Result<Compressor.Outcome, Error>
            do {
                result = .success(try await Compressor.compress(job.url, action: job.action))
            } catch {
                result = .failure(error)
            }
            compressing = false
            finish(job, result)
            if !pending.isEmpty { try? await Task.sleep(nanoseconds: 1_500_000_000) }
        }
        worker = nil
    }

    private func finish(_ job: Job, _ result: Result<Compressor.Outcome, Error>) {
        lastInteraction = Date()
        switch result {
        case .success(let outcome):
            let saved = 1 - Double(outcome.after) / Double(max(outcome.before, 1))
            switch outcome.action {
            case .squish:
                if saved < Tuning.minSavings {
                    try? FileManager.default.removeItem(at: outcome.output)
                    react(.sad, for: 3.5, say: choose(["Already as small as it gets", "Nothing to squeeze here", "That one's already tiny"]))
                } else {
                    eat(outcome, original: job.url)
                    react(.happy, for: 4, say: "\(choose(["Yum!", "Squished!", "Nom!", "Tasty!"])) -\(Int(saved * 100))%")
                }
            case .zip:
                if saved > 0 { eat(outcome, original: job.url) } else { trashIfWanted(job.url) }
                react(.happy, for: 3.5, say: saved > 0 ? "Zipped! -\(Int(saved * 100))%" : "Zipped!")
            case .jpeg:
                trashIfWanted(job.url)
                react(.happy, for: 3.5, say: "Converted to JPG!")
            case .unzip:
                react(.happy, for: 3.5, say: "Unpacked!")
            }
        case .failure:
            react(.sad, for: 4, say: choose(["Couldn't squish that", "Ouch, that didn't work", "Too tough to chew"]))
        }
    }

    private func eat(_ outcome: Compressor.Outcome, original: URL) {
        energy = min(1, energy + Tuning.mealEnergy)
        savedBytes += max(0, outcome.before - outcome.after)
        savedFiles += 1
        UserDefaults.standard.set(Int(savedBytes), forKey: Self.savedBytesKey)
        UserDefaults.standard.set(savedFiles, forKey: Self.savedFilesKey)
        trashIfWanted(original)
    }

    private func trashIfWanted(_ url: URL) {
        guard trashOriginals else { return }
        try? FileManager.default.trashItem(at: url, resultingItemURL: nil)
    }

    private var statsLine: String {
        guard savedFiles > 0 else { return "Nothing squished yet. Feed me!" }
        let size = ByteCountFormatter.string(fromByteCount: savedBytes, countStyle: .file)
        return "Saved \(size) across \(savedFiles) file\(savedFiles == 1 ? "" : "s")"
    }

    // MARK: Menu

    func openMenu(_ page: MenuPage = .root) {
        lastInteraction = Date()
        if asleep {
            away = false
            wake(energy: 0.4, greeting: nil)
        }
        bubble = nil
        bubbleUntil = nil

        switch page {
        case .root:
            show(MenuState(prompt: "What do you want?", rows: [
                [
                    chip("Weather") { $0.closeMenu(); $0.askWeather() },
                    chip("Time") { $0.closeMenu(); $0.askTime() },
                    chip("Dress up") { $0.openMenu(.dress) },
                ],
                [
                    chip("Timer") { $0.openMenu(.timer) },
                    chip("Screenshot") { $0.openMenu(.shot) },
                    chip("Nap") { $0.closeMenu(); $0.nap() },
                ],
                [
                    chip("More") { $0.openMenu(.more) },
                    chip("Close") { $0.closeMenu() },
                ],
            ]))
        case .dress:
            show(MenuState(prompt: "Hat: \(hat.title), costume: \(costume.title)", rows: [
                [
                    chip("Surprise") { $0.rotateLook(manual: true); $0.openMenu(.dress) },
                    chip("Hat >") { $0.cycleHat(); $0.openMenu(.dress) },
                    chip("Costume >") { $0.cycleCostume(); $0.openMenu(.dress) },
                ],
                [
                    chip("No hat") { $0.apply(hat: .none, costume: $0.costume, manual: true); $0.openMenu(.dress) },
                    chip("No costume") { $0.apply(hat: $0.hat, costume: .none, manual: true); $0.openMenu(.dress) },
                    chip("Back") { $0.openMenu(.root) },
                ],
            ]))
        case .timer:
            if let c = countdown {
                show(MenuState(prompt: "\(c.label): \(remaining(c)) left", rows: [[
                    chip("Cancel timer") { $0.countdown = nil; $0.closeMenu(); $0.say("Timer cancelled", for: 2) },
                    chip("Back") { $0.openMenu(.root) },
                ]]))
            } else {
                show(MenuState(prompt: "Set a timer", rows: [
                    [
                        chip("5 min") { $0.startTimer(seconds: 300, label: "5 min") },
                        chip("15 min") { $0.startTimer(seconds: 900, label: "15 min") },
                        chip("25 min") { $0.startTimer(seconds: 1500, label: "25 min") },
                    ],
                    [
                        chip("Pomodoro") { $0.startPomodoro() },
                        chip("Back") { $0.openMenu(.root) },
                    ],
                ]))
            }
        case .shot:
            show(MenuState(prompt: "Screenshot", rows: [
                [
                    chip("Area") { $0.takeScreenshot(.area) },
                    chip("Window") { $0.takeScreenshot(.window) },
                    chip("Screen") { $0.takeScreenshot(.screen) },
                ],
                [
                    chip("Copy only: \(shotClipboard ? "on" : "off")") { $0.setFlag(Self.shotKey, !$0.shotClipboard); $0.openMenu(.shot) },
                    chip("Back") { $0.openMenu(.root) },
                ],
            ]))
        case .more:
            show(MenuState(prompt: "Anything else?", rows: [
                [
                    chip("City") { $0.closeMenu(); $0.changeCity() },
                    chip("Stats") { $0.closeMenu(); $0.say($0.statsLine, for: 5) },
                    chip("Quit") { _ in NSApp.terminate(nil) },
                ],
                [
                    chip("Looks: \(rotateLooks ? "on" : "off")") { $0.setRotate(!$0.rotateLooks); $0.openMenu(.more) },
                    chip("Dance: \(danceEnabled ? "on" : "off")") { $0.setFlag(Self.danceKey, !$0.danceEnabled); $0.openMenu(.more) },
                    chip("Perch: \(perchEnabled ? "on" : "off")") { $0.setFlag(Self.perchKey, !$0.perchEnabled); $0.openMenu(.more) },
                ],
                [
                    chip("Trash orig: \(trashOriginals ? "on" : "off")") { $0.setFlag(Self.trashKey, !$0.trashOriginals); $0.openMenu(.more) },
                    chip("Back") { $0.openMenu(.root) },
                ],
            ]))
        }
    }

    private func show(_ state: MenuState, timeout: TimeInterval = Tuning.menuTimeout, onTimeout: ((Pet) -> Void)? = nil) {
        menu = state
        menuClosesAt = Date().addingTimeInterval(timeout)
        menuTimeoutAction = onTimeout
    }

    func closeMenu() {
        menuTimeoutAction = nil
        if menu != nil { menu = nil }
    }

    /// Runs the chip under a point given in window space with a top-left origin.
    func menuClick(at point: CGPoint) {
        guard let menu else { return }
        for chip in menu.rows.flatMap({ $0 }) where chipFrames[chip.id]?.contains(point) == true {
            chip.action()
            return
        }
    }

    private func chip(_ title: String, _ action: @escaping (Pet) -> Void) -> Chip {
        Chip(title: title) { [weak self] in
            guard let self else { return }
            self.debugLog.append(title)
            action(self)
        }
    }

    private func setFlag(_ key: String, _ value: Bool) {
        UserDefaults.standard.set(value, forKey: key)
        switch key {
        case Self.danceKey: danceEnabled = value
        case Self.perchKey: perchEnabled = value
        case Self.trashKey: trashOriginals = value
        case Self.shotKey: shotClipboard = value
        default: break
        }
    }

    private func nap() {
        energy = Tuning.asleepBelow
        fallAsleep()
    }

    // MARK: Machine health

    private func checkLoad() {
        let ticks = SystemProbe.cpuTicks()
        defer { lastCPUTicks = ticks }
        guard let ticks, let last = lastCPUTicks, ticks.total > last.total else { return }

        let usage = Double(ticks.busy - last.busy) / Double(ticks.total - last.total)
        let hot = ProcessInfo.processInfo.thermalState.rawValue >= ProcessInfo.ThermalState.serious.rawValue
        if usage > Tuning.cpuHigh || hot {
            highSeconds += 2
            calmSeconds = 0
        } else {
            highSeconds = 0
            calmSeconds = usage < Tuning.cpuLow ? calmSeconds + 2 : 0
        }

        if !stressed && highSeconds >= Tuning.cpuHighSeconds && !compressing {
            stressed = true
            announceLoad(usage)
        } else if stressed && calmSeconds >= Tuning.cpuLowSeconds {
            stressed = false
        }
    }

    private func announceLoad(_ usage: Double) {
        say("Hot in here! CPU at \(Int((usage * 100).rounded()))%", for: 4)
        Task {
            let culprit = await Task.detached { SystemProbe.topProcess() }.value
            if let culprit, stressed { say("\(culprit) is hogging the CPU", for: 5) }
        }
    }

    private func checkDisk(_ now: Date) {
        guard let free = SystemProbe.freeDiskBytes(), free < Tuning.diskLowBytes, now >= nextDiskWarning else { return }
        nextDiskWarning = now.addingTimeInterval(Tuning.diskWarnEvery)
        let size = ByteCountFormatter.string(fromByteCount: free, countStyle: .file)
        react(.sad, for: 6, say: "Disk almost full: \(size) left")
    }

    private func startNetworkMonitor() {
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            let online = path.status == .satisfied
            Task { @MainActor in self?.networkChanged(online: online) }
        }
        monitor.start(queue: DispatchQueue(label: "nocth.network"))
        networkMonitor = monitor
    }

    private func networkChanged(online: Bool) {
        if online {
            if offlineAnnounced { react(.happy, for: 3, say: "We're back online!") }
            offlineSince = nil
            offlineAnnounced = false
        } else if offlineSince == nil {
            offlineSince = Date()
        }
    }

    private func checkNetwork(_ now: Date) {
        guard let since = offlineSince, !offlineAnnounced,
              now.timeIntervalSince(since) > Tuning.offlineAnnounceAfter else { return }
        offlineAnnounced = true
        react(.sad, for: 5, say: "No internet...")
    }

    // MARK: Screenshots

    func takeScreenshot(_ mode: Screenshot.Mode) {
        guard !capturing else { return }
        closeMenu()
        guard CGPreflightScreenCaptureAccess() else {
            _ = CGRequestScreenCaptureAccess()
            react(.sad, for: 7, say: "Allow Screen Recording for me, then try again")
            return
        }
        capturing = true
        react(.happy, for: 1, say: "Say cheese!")
        Task {
            try? await Task.sleep(nanoseconds: 700_000_000)
            panel?.orderOut(nil)
            try? await Task.sleep(nanoseconds: 250_000_000)
            let result = await Screenshot.capture(mode, toClipboard: shotClipboard)
            panel?.orderFrontRegardless()
            capturing = false
            switch result {
            case .saved(let url):
                react(.happy, for: 4, say: "Saved to \(url.deletingLastPathComponent().lastPathComponent)!")
            case .copied:
                react(.happy, for: 3, say: "Copied to clipboard!")
            case .cancelled:
                react(.sad, for: 3, say: "No screenshot taken")
            }
        }
    }

    // MARK: Timers

    func startTimer(seconds: TimeInterval, label: String) {
        countdown = Countdown(end: Date().addingTimeInterval(seconds), label: label, phase: nil)
        closeMenu()
        react(.happy, for: 2, say: "Timer set: \(label)")
    }

    private func startPomodoro() {
        countdown = Countdown(
            end: Date().addingTimeInterval(Double(Tuning.pomodoroWork) * 60),
            label: "Focus", phase: .work
        )
        closeMenu()
        react(.happy, for: 3, say: "Focus for \(Tuning.pomodoroWork) min!")
    }

    private func remaining(_ c: Countdown) -> String {
        let seconds = max(0, Int(c.end.timeIntervalSinceNow.rounded(.up)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    private func fire(_ c: Countdown, now: Date) {
        if asleep {
            away = false
            wake(energy: 0.5, greeting: nil)
        }
        (NSSound(named: "Glass") ?? NSSound(named: "Ping"))?.play()
        switch c.phase {
        case nil:
            countdown = nil
            react(.happy, for: 10, say: "Time's up!")
        case .work?:
            countdown = Countdown(end: now.addingTimeInterval(Double(Tuning.pomodoroRest) * 60), label: "Break", phase: .rest)
            react(.happy, for: 8, say: "Break time! \(Tuning.pomodoroRest) min")
        case .rest?:
            countdown = Countdown(end: now.addingTimeInterval(Double(Tuning.pomodoroWork) * 60), label: "Focus", phase: .work)
            react(.happy, for: 6, say: "Back to work!")
        }
    }

    // MARK: Chatter

    private func scheduleChatter() {
        nextChatter = Date().addingTimeInterval(Double.random(in: Tuning.chatter) / timeScale)
    }

    /// Random pick that avoids repeating the previous line.
    private func choose(_ lines: [String]) -> String {
        let options = lines.filter { $0 != lastLine }
        let choice = options.randomElement() ?? lines[0]
        lastLine = choice
        return choice
    }

    private func chatter() {
        let now = Date()
        let hour = Calendar.current.component(.hour, from: now)
        let weekday = Calendar.current.component(.weekday, from: now)

        var lines: [String]
        if asleep {
            lines = ["zzz...", "mm... cookies...", "five more minutes..."]
        } else if mood == .sad {
            lines = ["Nobody plays with me...", "Hello? Anyone there?", "I could use a file or a hug."]
        } else if mood == .sleepy {
            lines = ["So sleepy...", "*yawn*", "Is it nap time yet?"]
        } else {
            lines = [
                "Drop a file on me, I'm hungry.", "Double-click me if you need something.", "La la la~",
                "Did you drink some water?", "Stretch your legs a bit!", "Compressed files taste like chips.",
                "I wonder what's in that folder...", "Nice desktop you have.", "I can check the weather, you know.",
            ]
            if (6..<12).contains(hour) { lines += ["Good morning!", "Coffee time?"] }
            if (13..<16).contains(hour) { lines.append("Lunch break?") }
            if hour >= 22 || hour < 5 { lines += ["It's getting late...", "Shouldn't you be sleeping?"] }
            if weekday == 6 { lines.append("Almost the weekend!") }
            if hat != .none { lines.append("Do I look good in this hat?") }
            if savedFiles > 0 { lines.append(statsLine + ".") }
            if isPerched { lines += ["I can see your whole desktop from here.", "Don't close this window, please!"] }
            if let battery, battery.percent <= 30, !battery.charging { lines.append("Battery's getting low...") }
            switch costume {
            case .cat: lines.append("Meow.")
            case .bunny: lines.append("Hop hop!")
            case .pirate: lines.append("Arr!")
            case .hero: lines.append("Up, up and away!")
            case .astronaut: lines.append("Houston, we have a desktop.")
            case .bender: lines += ["Bite my shiny metal app!", "Compress this, meatbag."]
            case .none: break
            }
        }

        let text = choose(lines)
        say(text, for: max(2.5, 1.5 + Double(text.count) * 0.06))
        if mood == .neutral { react(.happy, for: 1) }
    }

    // MARK: Looks

    private func scheduleLookChange(first: Bool = false) {
        let seconds = Double.random(in: first ? Tuning.firstLookChange : Tuning.lookChange) / timeScale
        nextLookChange = Date().addingTimeInterval(seconds)
    }

    private func setRotate(_ value: Bool) {
        rotateLooks = value
        UserDefaults.standard.set(value, forKey: Self.rotateKey)
        if value { scheduleLookChange() }
    }

    private func apply(hat newHat: Hat, costume newCostume: Costume, manual: Bool) {
        hat = newHat
        costume = newCostume
        UserDefaults.standard.set(newHat.rawValue, forKey: Self.hatKey)
        UserDefaults.standard.set(newCostume.rawValue, forKey: Self.costumeKey)
        poofAt = Date().timeIntervalSinceReferenceDate
        if manual && rotateLooks { setRotate(false) }
    }

    private func rotateLook(manual: Bool) {
        let hats = Hat.allCases.filter { $0 != .none }
        let costumes = Costume.allCases.filter { $0 != .none }
        var newHat = hat
        var newCostume = costume
        repeat {
            newHat = Double.random(in: 0..<1) < 0.2 ? .none : hats.randomElement() ?? .none
            newCostume = Double.random(in: 0..<1) < 0.6 ? .none : costumes.randomElement() ?? .none
        } while newHat == hat && newCostume == costume
        apply(hat: newHat, costume: newCostume, manual: manual)
        scheduleLookChange()
        react(.happy, for: 1.5, say: choose(["New look!", "Ta-da!", "Do I look good?", "Fashion time!"]))
    }

    private func cycleHat() {
        let all = Hat.allCases
        let next = all[((all.firstIndex(of: hat) ?? 0) + 1) % all.count]
        apply(hat: next, costume: costume, manual: true)
    }

    private func cycleCostume() {
        let all = Costume.allCases
        let next = all[((all.firstIndex(of: costume) ?? 0) + 1) % all.count]
        apply(hat: hat, costume: next, manual: true)
    }

    // MARK: Questions

    func askWeather() {
        lastInteraction = Date()
        if asleep { wake(energy: 0.4, greeting: nil) }
        guard let city = UserDefaults.standard.string(forKey: Self.cityKey) ?? promptCity() else { return }
        react(.curious, for: 20, say: "Let me look...")
        Task {
            do {
                let report = try await Weather.fetch(city: city)
                react(report.mood, for: 8, say: report.summary)
            } catch Weather.Failure.cityNotFound {
                UserDefaults.standard.removeObject(forKey: Self.cityKey)
                react(.sad, for: 4, say: "Don't know that city")
            } catch {
                react(.sad, for: 4, say: "Can't reach the weather")
            }
        }
    }

    func askTime() {
        lastInteraction = Date()
        if asleep { wake(energy: 0.4, greeting: nil) }
        let now = Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let text = formatter.string(from: now)
        let hour = Calendar.current.component(.hour, from: now)
        if hour >= 23 || hour < 6 {
            react(.sleepy, for: 6, say: "It's \(text). Bedtime?")
        } else {
            react(.happy, for: 5, say: "It's \(text)")
        }
    }

    private func changeCity() {
        if promptCity() != nil { askWeather() }
    }

    private func promptCity() -> String? {
        let alert = NSAlert()
        alert.messageText = "Which city should I check?"
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 220, height: 24))
        alert.accessoryView = field
        alert.window.initialFirstResponder = field
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        let city = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !city.isEmpty else { return nil }
        UserDefaults.standard.set(city, forKey: Self.cityKey)
        return city
    }
}
