import SwiftUI

/// How a tile or key looks. `Tile` says what happened in the game; this says what
/// colour that is, so views never choose colours themselves.
struct TileStyle: Equatable {
    let fill: Color
    let letter: Color
    var border: Color? = nil
    var borderWidth: CGFloat = 1.5
    var glow: Color? = nil
}

extension TileStyle {
    /// A board square with no letter yet.
    static let empty = TileStyle(fill: Color.tileEmpty, letter: Color.textPrimary, border: Color.outline)
    /// A letter typed but not yet submitted.
    static let typed = TileStyle(fill: Color.surface, letter: Color.textPrimary, border: Color.outlineFocus)
    /// The square the next letter will go in.
    static let active = TileStyle(fill: Color.surface, letter: Color.textPrimary, border: Color.textPrimary,
                                  borderWidth: 2, glow: Color.focusGlow)

    /// A scored square on the board.
    static func board(_ tile: Tile) -> TileStyle {
        switch tile {
        case .green: TileStyle(fill: Color.correct, letter: Color.onCorrect, glow: Color.correctGlow)
        case .yellow: TileStyle(fill: Color.present, letter: Color.onPresent, glow: Color.presentGlow)
        case .grey: TileStyle(fill: Color.absent, letter: Color.onAbsent)
        }
    }

    /// A keyboard key, from `GameViewModel.keyColours[letter]`; nil means not used yet.
    /// Keys have no glow, so the board stays the brightest thing on screen.
    static func key(_ tile: Tile?) -> TileStyle {
        switch tile {
        case nil: TileStyle(fill: Color.surface, letter: Color.textPrimary, border: Color.outlineStrong, borderWidth: 1)
        case .green: TileStyle(fill: Color.correct, letter: Color.onCorrect)
        case .yellow: TileStyle(fill: Color.present, letter: Color.onPresent)
        case .grey: TileStyle(fill: Color.keyAbsent, letter: Color.onKeyAbsent)
        }
    }
}

extension View {
    /// A soft halo in the element's own colour. Does nothing when `color` is nil.
    func glow(_ color: Color?, radius: CGFloat = 18) -> some View {
        shadow(color: color ?? .clear, radius: color == nil ? 0 : radius / 2)
    }
}

/// The base colours live in Assets.xcassets/Colors (Xcode generates `Color.surface` etc.).
/// Glows and tints are those colours at a lower opacity, so they're defined here.
extension Color {
    static var correctGlow: Color { .correct.opacity(0.45) }
    static var presentGlow: Color { .present.opacity(0.40) }
    static var buttonGlow: Color { .correct.opacity(0.35) }
    static var focusGlow: Color { .textPrimary.opacity(0.18) }
    /// Status chips (3/6, X/6) use their colour at this opacity as the background.
    static let chipOpacity = 0.14
}
