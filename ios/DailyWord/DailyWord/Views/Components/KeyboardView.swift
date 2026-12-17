import SwiftUI

/// The on-screen keyboard. Keys are coloured by the best result seen for each letter.
struct KeyboardView: View {
    let keys: [Character: Tile]
    let onType: (Character) -> Void
    let onDelete: () -> Void
    let onSubmit: () -> Void

    private let rows: [[Character]] = [
        Array("qwertyuiop"),
        Array("asdfghjkl"),
        Array("zxcvbnm"),
    ]

    var body: some View {
        VStack(spacing: 8) {
            row(rows[0])
            row(rows[1])
            HStack(spacing: 4) {
                actionKey(systemImage: "return", label: "Enter", action: onSubmit)
                ForEach(rows[2], id: \.self, content: letterKey)
                actionKey(systemImage: "delete.left", label: "Delete", action: onDelete)
            }
        }
    }

    private func row(_ letters: [Character]) -> some View {
        HStack(spacing: 4) {
            ForEach(letters, id: \.self, content: letterKey)
        }
    }

    private func letterKey(_ letter: Character) -> some View {
        let style = TileStyle.key(keys[letter])
        return Button { onType(letter) } label: {
            Text(String(letter).uppercased())
                .font(.system(size: 15, weight: keys[letter] == nil ? .semibold : .bold))
                .foregroundStyle(style.letter)
                .frame(width: 32, height: 50)
                .background(style.fill, in: keyShape)
                .overlay { if let border = style.border { keyShape.strokeBorder(border, lineWidth: style.borderWidth) } }
        }
        .buttonStyle(KeyPressStyle())
    }

    private func actionKey(systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.textPrimary)
                .frame(width: 52, height: 50)
                .background(Color.surfaceRaised, in: keyShape)
                .overlay { keyShape.strokeBorder(Color.outlineFocus.opacity(0.8), lineWidth: 1) }
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel(label)
    }

    private var keyShape: RoundedRectangle { RoundedRectangle(cornerRadius: 10, style: .continuous) }
}

/// Keys dip slightly when pressed, like the system keyboard.
private struct KeyPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
