import SwiftUI

enum Theme {
    static let wood = Color(red: 0.86, green: 0.67, blue: 0.38)
    static let woodDark = Color(red: 0.66, green: 0.41, blue: 0.16)
    static let ink = Color(red: 0.13, green: 0.10, blue: 0.08)
    static let good = Color(red: 0.25, green: 0.65, blue: 0.40)
    static let bad = Color(red: 0.85, green: 0.30, blue: 0.28)
    static let warn = Color(red: 0.93, green: 0.65, blue: 0.20)

    static let background = LinearGradient(
        colors: [Color(red: 0.16, green: 0.12, blue: 0.09), Color(red: 0.28, green: 0.19, blue: 0.11)],
        startPoint: .top, endPoint: .bottom)

    static let boardGradient = LinearGradient(
        colors: [wood, Color(red: 0.78, green: 0.56, blue: 0.28)],
        startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

extension View {
    func card() -> some View { modifier(CardStyle()) }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded))
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(Theme.boardGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}
