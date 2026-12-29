import SwiftUI

struct PetView: View {
    @ObservedObject var pet: Pet

    var body: some View {
        TimelineView(.animation(minimumInterval: pet.frameInterval)) { context in
            PetScene(
                t: context.date.timeIntervalSinceReferenceDate,
                mood: pet.mood,
                grounded: !pet.isAirborne,
                perched: pet.isPerched,
                gaze: pet.gaze,
                chuteOpenedAt: pet.chuteOpenedAt,
                hat: pet.hat,
                costume: pet.costume,
                poofAt: pet.poofAt
            )
            .overlay(alignment: .bottom) { topOverlay.padding(.bottom, 234) }
        }
        .frame(width: Pet.logicalSize.width, height: Pet.logicalSize.height, alignment: .bottom)
        .coordinateSpace(name: "pet")
        .onPreferenceChange(ChipFramesKey.self) { frames in
            MainActor.assumeIsolated { pet.chipFrames = frames }
        }
        .scaleEffect(Pet.scale, anchor: .bottom)
        .frame(width: Pet.windowSize.width, height: Pet.windowSize.height, alignment: .bottom)
    }

    @ViewBuilder
    private var topOverlay: some View {
        if let state = pet.menu {
            MenuCard(state: state)
        } else if let text = pet.bubble, pet.chuteOpenedAt == nil {
            Text(text)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(.black)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(.white))
                .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
        }
    }
}

struct MenuCard: View {
    let state: MenuState

    var body: some View {
        VStack(spacing: 7) {
            Text(state.prompt)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.black.opacity(0.75))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            ForEach(Array(state.rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 5) {
                    ForEach(row) { chip in
                        Text(chip.title)
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .fixedSize()
                            .padding(.horizontal, 6)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Color(red: 0.42, green: 0.35, blue: 0.72)))
                            .background(
                                GeometryReader { geo in
                                    Color.clear.preference(
                                        key: ChipFramesKey.self,
                                        value: [chip.id: geo.frame(in: .named("pet"))]
                                    )
                                }
                            )
                    }
                }
            }
        }
        .padding(8)
        .frame(maxWidth: 236)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white))
        .shadow(color: .black.opacity(0.25), radius: 4, y: 1)
    }
}

/// Chip frames in the 240x340 window space (top-left origin), used to resolve clicks without SwiftUI buttons.
struct ChipFramesKey: PreferenceKey {
    static var defaultValue: [UUID: CGRect] = [:]

    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue()) { $1 }
    }
}
