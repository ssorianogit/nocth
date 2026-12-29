import ImageIO
import SwiftUI
import UniformTypeIdentifiers

@MainActor
enum Snapshot {
    private struct Cell {
        let label: String
        let mood: Mood
        var hat: Hat = .none
        var costume: Costume = .none
    }

    static func write(to path: String) {
        let cells = Mood.allCases.map { Cell(label: $0.rawValue, mood: $0) }
        render(cells, columns: 4, to: path)
    }

    static func writeBender(to path: String) {
        let cells = Mood.allCases.map { Cell(label: $0.rawValue, mood: $0, costume: .bender) }
        render(cells, columns: 4, to: path)
    }

    static func writeOutfits(to path: String) {
        let cells =
            Hat.allCases.filter { $0 != .none }.map { Cell(label: $0.title, mood: .neutral, hat: $0) }
            + Costume.allCases.filter { $0 != .none }.map { Cell(label: $0.title, mood: .neutral, costume: $0) }
        render(cells, columns: 5, to: path)
    }

    static func writeIcon(to path: String) {
        let icon = ZStack {
            RoundedRectangle(cornerRadius: 224, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.30, green: 0.27, blue: 0.52), Color(red: 0.10, green: 0.09, blue: 0.20)], startPoint: .top, endPoint: .bottom))
            Robot(t: 1, mood: .happy)
                .frame(width: 200, height: 230)
                .scaleEffect(3.9)
                .offset(y: 40)
        }
        .frame(width: 1024, height: 1024)
        .clipShape(RoundedRectangle(cornerRadius: 224, style: .continuous))
        write(icon, to: path)
    }

    static func writeMenus(to path: String) {
        let pet = Pet()
        pet.openMenu(.root)
        let root = pet.menu
        pet.openMenu(.dress)
        let dress = pet.menu
        pet.openMenu(.more)
        let more = pet.menu

        let row = HStack(spacing: 4) {
            ForEach(Array([root, dress, more].enumerated()), id: \.offset) { _, state in
                PetScene(t: 1, mood: .curious, hat: .wizard)
                    .overlay(alignment: .bottom) {
                        if let state { MenuCard(state: state).padding(.bottom, 234) }
                    }
            }
        }
        .padding(8)
        .background(Color(white: 0.4))
        write(row, to: path)
    }

    private static func write<V: View>(_ view: V, to path: String) {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        guard let image = renderer.cgImage,
              let dest = CGImageDestinationCreateWithURL(
                URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil)
        else {
            print("snapshot failed")
            return
        }
        CGImageDestinationAddImage(dest, image, nil)
        CGImageDestinationFinalize(dest)
        print("wrote \(path)")
    }

    private static func render(_ cells: [Cell], columns: Int, to path: String) {
        let t = 1.0
        let rows = (cells.count + columns - 1) / columns

        let grid = VStack(spacing: 4) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(0..<columns, id: \.self) { col in
                        let index = row * columns + col
                        if index < cells.count {
                            let cell = cells[index]
                            VStack(spacing: 0) {
                                PetScene(
                                    t: t,
                                    mood: cell.mood,
                                    grounded: cell.mood != .floating,
                                    chuteOpenedAt: cell.mood == .floating ? t - 1 : nil,
                                    hat: cell.hat,
                                    costume: cell.costume
                                )
                                Text(cell.label).font(.caption).foregroundStyle(.white)
                            }
                        } else {
                            Color.clear.frame(width: 240, height: 360)
                        }
                    }
                }
            }
        }
        .padding(8)
        .background(Color(white: 0.4))

        let renderer = ImageRenderer(content: grid)
        renderer.scale = 1
        guard let image = renderer.cgImage,
              let dest = CGImageDestinationCreateWithURL(
                URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil)
        else {
            print("snapshot failed")
            return
        }
        CGImageDestinationAddImage(dest, image, nil)
        CGImageDestinationFinalize(dest)
        print("wrote \(path)")
    }
}
