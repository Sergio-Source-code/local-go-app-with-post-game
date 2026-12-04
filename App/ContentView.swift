import SwiftUI

enum Screen {
    case menu, play, review
}

struct ContentView: View {
    @State private var game = GameModel()
    @State private var screen: Screen = .menu
    @State private var size: Int = 9
    @State private var komi: Double = 6.5

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            switch screen {
            case .menu:
                menu.transition(.opacity)
            case .play:
                PlayView(game: game,
                         onFinish: { withAnimation(.spring(duration: 0.4)) { screen = .review } },
                         onExit: { withAnimation(.spring(duration: 0.4)) { screen = .menu } })
                    .transition(.move(edge: .trailing))
            case .review:
                ReviewView(game: game,
                           onNewGame: { withAnimation(.spring(duration: 0.4)) { screen = .menu } })
                    .transition(.move(edge: .trailing))
            }
        }
        .preferredColorScheme(.dark)
    }

    private var menu: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "circle.grid.cross.fill")
                .font(.system(size: 64))
                .foregroundStyle(Theme.boardGradient)
            Text("Stonewise")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text("Two players, one board. Review every move afterward.")
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)

            VStack(alignment: .leading, spacing: 12) {
                Text("Board size")
                    .font(.system(.footnote, design: .rounded).weight(.bold))
                    .foregroundStyle(.white.opacity(0.6))
                Picker("Board size", selection: $size) {
                    Text("9x9").tag(9)
                    Text("13x13").tag(13)
                    Text("19x19").tag(19)
                }
                .pickerStyle(.segmented)
                Text("Komi")
                    .font(.system(.footnote, design: .rounded).weight(.bold))
                    .foregroundStyle(.white.opacity(0.6))
                Picker("Komi", selection: $komi) {
                    Text("0").tag(0.0)
                    Text("5.5").tag(5.5)
                    Text("6.5").tag(6.5)
                    Text("7.5").tag(7.5)
                }
                .pickerStyle(.segmented)
            }
            .card()

            Button("Start Game") {
                game.start(size: size, komi: komi)
                withAnimation(.spring(duration: 0.4)) { screen = .play }
            }
            .buttonStyle(PrimaryButtonStyle())
            Spacer()
        }
        .padding(24)
    }
}
