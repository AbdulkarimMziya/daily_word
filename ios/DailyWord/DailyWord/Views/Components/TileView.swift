import SwiftUI

/// One board square: picks its TileStyle from the cell's state and draws it.
struct TileView: View {
    let cell: BoardCell
    var size: CGFloat = 56

    var body: some View {
        let style = Self.style(for: cell.state)
        let shape = RoundedRectangle(cornerRadius: size * 0.21, style: .continuous)

        Text(cell.letter.map { String($0).uppercased() } ?? "")
            .font(.system(size: size * 0.46, weight: .bold))
            .foregroundStyle(style.letter)
            .frame(width: size, height: size)
            .background(style.fill, in: shape)
            .overlay {
                if let border = style.border {
                    shape.strokeBorder(border, lineWidth: style.borderWidth)
                }
            }
            .glow(style.glow)
            .accessibilityLabel(accessibilityText)
    }

    static func style(for state: BoardCell.State) -> TileStyle {
        switch state {
        case .empty: .empty
        case .typed: .typed
        case .active: .active
        case .scored(let tile): .board(tile)
        }
    }

    private var accessibilityText: String {
        guard let letter = cell.letter else { return "Empty" }
        switch cell.state {
        case .scored(.green): return "\(letter), correct"
        case .scored(.yellow): return "\(letter), in the word"
        case .scored(.grey): return "\(letter), not in the word"
        default: return String(letter)
        }
    }
}

/// The 6×5 grid.
struct BoardView: View {
    let rows: [[BoardCell]]

    var body: some View {
        VStack(spacing: 8) {
            ForEach(rows.indices, id: \.self) { r in
                HStack(spacing: 8) {
                    ForEach(rows[r].indices, id: \.self) { c in
                        TileView(cell: rows[r][c])
                    }
                }
            }
        }
    }
}
