import SwiftUI

/// The four action buttons from the design. Views write `.buttonStyle(.dwPrimary)`
/// and never pick button colours themselves.
private struct DWButton: ButtonStyle {
    let fill: Color
    let label: Color
    var border: Color? = nil
    var glow: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        configuration.label
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(label)
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
            .background(fill, in: shape)
            .overlay { if let border { shape.strokeBorder(border, lineWidth: 1) } }
            .glow(glow, radius: 20)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// The one main action on a screen: Share.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        DWButton(fill: Color.correct, label: Color.onCorrect, glow: Color.buttonGlow).makeBody(configuration: configuration)
    }
}

/// A quieter action beside the primary one: Copy.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        DWButton(fill: Color.surfaceRaised, label: Color.textPrimary, border: Color.outlineStrong).makeBody(configuration: configuration)
    }
}

/// A plain call to action in a list: Play.
struct NeutralButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        DWButton(fill: Color.textPrimary, label: Color.background).makeBody(configuration: configuration)
    }
}

/// Something half-finished to come back to: Resume.
struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        DWButton(fill: .clear, label: Color.present, border: Color.present).makeBody(configuration: configuration)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle { static var dwPrimary: Self { .init() } }
extension ButtonStyle where Self == SecondaryButtonStyle { static var dwSecondary: Self { .init() } }
extension ButtonStyle where Self == NeutralButtonStyle { static var dwNeutral: Self { .init() } }
extension ButtonStyle where Self == OutlineButtonStyle { static var dwOutline: Self { .init() } }
