import SwiftUI

struct PlayView: View {
    @Bindable var game: GameModel
    var onFinish: () -> Void
    var onExit: () -> Void

    @State private var confirmResign = false
    @State private var tick = 0

    var body: some View {
        VStack(spacing: 16) {
            header
            playerBar
            BoardView(board: game.board, lastMove: lastPoint, onTap: handleTap)
                .padding(.horizontal, 8)
            Text(game.message.isEmpty ? " " : game.message)
                .font(.system(.footnote, design: .rounded))
                .foregroundStyle(Theme.warn)
            controls
            Spacer(minLength: 0)
        }
        .padding()
        .sensoryFeedback(.impact, trigger: tick)
        .confirmationDialog("Resign this game?", isPresented: $confirmResign, titleVisibility: .visible) {
            Button("Resign as \(game.toPlay.name)", role: .destructive) {
                game.resign()
                onFinish()
            }
        }
    }

    private var lastPoint: Point? { game.moves.last?.point }

    private func handleTap(_ p: Point) {
        if game.play(p) { tick += 1 }
    }

    private var header: some View {
        HStack {
            Button { onExit() } label: {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .frame(width: 44, height: 44)
            }
            Spacer()
            Text("Move \(game.moves.count + 1)")
                .font(.system(.headline, design: .rounded))
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .foregroundStyle(.white)
    }

    private var playerBar: some View {
        HStack(spacing: 12) {
            playerCard(.black, captures: game.blackCaptures)
            playerCard(.white, captures: game.whiteCaptures)
        }
    }

    private func playerCard(_ s: Stone, captures: Int) -> some View {
        let active = game.toPlay == s
        return HStack(spacing: 10) {
            StoneView(color: s).frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(s.name).font(.system(.subheadline, design: .rounded).weight(.semibold))
                Text("Captured \(captures)").font(.caption).opacity(0.7)
            }
            Spacer()
        }
        .foregroundStyle(.white)
        .padding(12)
        .background(Color.white.opacity(active ? 0.2 : 0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(active ? Theme.wood : .clear, lineWidth: 2)
        )
        .animation(.spring(duration: 0.3), value: active)
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button("Pass") {
                game.pass()
                tick += 1
                if game.isOver { onFinish() }
            }
            .buttonStyle(SecondaryButtonStyle())
            Button("Resign") { confirmResign = true }
                .buttonStyle(SecondaryButtonStyle())
            Button("Finish") {
                game.isOver = true
                onFinish()
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(game.moves.count < 2)
        }
    }
}
