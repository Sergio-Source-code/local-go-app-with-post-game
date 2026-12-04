import SwiftUI

struct ReviewView: View {
    let game: GameModel
    var onNewGame: () -> Void

    @State private var review: GameReview? = nil
    @State private var index: Int = 0
    @State private var tab: Int = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                resultCard
                if let review = review {
                    Picker("Section", selection: $tab) {
                        Text("Replay").tag(0)
                        Text("Summary").tag(1)
                        Text("Tradeoffs").tag(2)
                    }
                    .pickerStyle(.segmented)
                    if tab == 0 { replay(review) }
                    if tab == 1 { summary(review) }
                    if tab == 2 { tradeoffs(review) }
                } else {
                    VStack(spacing: 12) {
                        ProgressView().tint(.white)
                        Text("Analyzing every move...")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity, minHeight: 200)
                }
                Button("New Game") { onNewGame() }
                    .buttonStyle(PrimaryButtonStyle())
            }
            .padding()
        }
        .foregroundStyle(.white)
        .task {
            if review == nil {
                let g = game
                let r: GameReview = await Task.detached(priority: .userInitiated) {
                    Analyzer.review(g)
                }.value
                review = r
                index = max(0, r.analyses.count - 1)
            }
        }
    }

    // MARK: Result

    private var resultCard: some View {
        let s = game.score
        return VStack(spacing: 6) {
            Text(game.winnerText)
                .font(.system(.title2, design: .rounded).weight(.bold))
            Text("Black \(game.fmt(s.black))  ·  White \(game.fmt(s.white)) (incl. \(game.fmt(game.komi)) komi)")
                .font(.system(.footnote, design: .rounded))
                .opacity(0.7)
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    // MARK: Replay

    private func replay(_ r: GameReview) -> some View {
        let count = r.analyses.count
        return VStack(spacing: 12) {
            if count == 0 {
                Text("No moves were played.").opacity(0.7).card()
            } else {
                let a = r.analyses[min(index, count - 1)]
                let snapAfter = boardAfter(index)
                BoardView(board: snapAfter, lastMove: a.move.point, markers: markers(for: a))
                HStack {
                    stepButton("chevron.left") { index = max(0, index - 1) }
                    Spacer()
                    Text("Move \(a.move.number) of \(count)")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    Spacer()
                    stepButton("chevron.right") { index = min(count - 1, index + 1) }
                }
                analysisCard(a)
            }
        }
        .sensoryFeedback(.selection, trigger: index)
    }

    private func stepButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.headline)
                .frame(width: 48, height: 44)
                .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private func boardAfter(_ i: Int) -> Board {
        if i + 1 < game.snapshots.count { return game.snapshots[i + 1].board }
        return game.board
    }

    private func markers(for a: MoveAnalysis) -> [BoardMarker] {
        var out: [BoardMarker] = []
        if let b = a.bestPoint { out.append(BoardMarker(point: b, color: Theme.good)) }
        return out
    }

    private func analysisCard(_ a: MoveAnalysis) -> some View {
        let size = game.size
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: a.grade.symbol)
                    .foregroundStyle(color(a.grade))
                Text("\(a.move.player.name): \(a.move.point.map { Analyzer.coord($0, size: size) } ?? "Pass")")
                    .font(.system(.headline, design: .rounded))
                Spacer()
                Text(a.grade.rawValue)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(color(a.grade))
            }
            Text(a.explanation)
                .font(.system(.subheadline, design: .rounded))
                .opacity(0.85)
            if let b = a.bestPoint {
                Label("Best: \(Analyzer.coord(b, size: size)) (green ring on board)", systemImage: "scope")
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .foregroundStyle(Theme.good)
            }
            if !a.alternatives.isEmpty {
                Text("Alternatives")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .opacity(0.6)
                ForEach(0..<a.alternatives.count, id: \.self) { i in
                    let alt = a.alternatives[i]
                    HStack {
                        Text(Analyzer.coord(alt.point, size: size))
                            .font(.system(.footnote, design: .monospaced).weight(.semibold))
                        Spacer()
                        Text(String(format: "%+.1f vs played", alt.value - a.playedValue))
                            .font(.system(.footnote, design: .rounded))
                            .foregroundStyle(alt.value - a.playedValue > 0.05 ? Theme.good : .white.opacity(0.7))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func color(_ g: MoveGrade) -> Color {
        switch g {
        case .best, .good: return Theme.good
        case .inaccuracy: return Theme.warn
        case .mistake, .blunder: return Theme.bad
        case .pass: return .white.opacity(0.7)
        }
    }

    // MARK: Summary

    private func summary(_ r: GameReview) -> some View {
        VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                summaryCard(.black, r.black)
                summaryCard(.white, r.white)
            }
            movesList(title: "Best moves", symbol: "star.fill", tint: Theme.good, items: r.bestMoves)
            movesList(title: "Worst moves", symbol: "xmark.octagon.fill", tint: Theme.bad, items: r.swings)
        }
    }

    private func summaryCard(_ s: Stone, _ p: PlayerSummary) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                StoneView(color: s).frame(width: 24, height: 24)
                Text(s.name).font(.system(.headline, design: .rounded))
            }
            row("Best", p.best, Theme.good)
            row("Good", p.good, Theme.good)
            row("Inaccuracy", p.inaccuracy, Theme.warn)
            row("Mistake", p.mistake, Theme.bad)
            row("Blunder", p.blunder, Theme.bad)
            Text("Avg loss \(String(format: "%.1f", p.avgLoss)) pts")
                .font(.system(.caption, design: .rounded))
                .opacity(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func row(_ label: String, _ n: Int, _ tint: Color) -> some View {
        HStack {
            Circle().fill(tint).frame(width: 8, height: 8)
            Text(label).font(.system(.footnote, design: .rounded))
            Spacer()
            Text("\(n)").font(.system(.footnote, design: .rounded).weight(.bold))
        }
    }

    private func movesList(title: String, symbol: String, tint: Color, items: [MoveAnalysis]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol)
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(tint)
            if items.isEmpty {
                Text("None found in this game.")
                    .font(.system(.footnote, design: .rounded))
                    .opacity(0.6)
            }
            ForEach(items) { a in
                Button {
                    index = a.move.number - 1
                    tab = 0
                } label: {
                    HStack {
                        Text("#\(a.move.number) \(a.move.player.name) \(a.move.point.map { Analyzer.coord($0, size: game.size) } ?? "")")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        Spacer()
                        Text(a.loss > 0 ? String(format: "-%.1f", a.loss) : "Top pick")
                            .font(.system(.footnote, design: .rounded))
                            .foregroundStyle(tint)
                        Image(systemName: "chevron.right").font(.caption).opacity(0.5)
                    }
                    .frame(minHeight: 44)
                }
                .foregroundStyle(.white)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    // MARK: Tradeoffs

    private func tradeoffs(_ r: GameReview) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Where the game turned")
                .font(.system(.headline, design: .rounded))
            if r.swings.isEmpty {
                Text("No major swings. Both players kept the game balanced.")
                    .font(.system(.subheadline, design: .rounded))
                    .opacity(0.7)
            }
            ForEach(r.swings) { a in
                VStack(alignment: .leading, spacing: 6) {
                    Text("Move \(a.move.number) · \(a.move.player.name) · \(a.grade.rawValue)")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(color(a.grade))
                    Text(tradeoffText(a))
                        .font(.system(.footnote, design: .rounded))
                        .opacity(0.85)
                }
                .padding(.bottom, 4)
            }
            Text("Evaluations are a heuristic estimate (territory, influence, captures, atari) with one reply of lookahead, not a full engine.")
                .font(.system(.caption, design: .rounded))
                .opacity(0.5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func tradeoffText(_ a: MoveAnalysis) -> String {
        let size = game.size
        guard let p = a.move.point else { return a.explanation }
        var s = "Played \(Analyzer.coord(p, size: size)), giving up about \(String(format: "%.1f", a.loss)) points."
        if let b = a.bestPoint {
            let edgeP = min(p.r, p.c, size - 1 - p.r, size - 1 - p.c)
            let edgeB = min(b.r, b.c, size - 1 - b.r, size - 1 - b.c)
            if edgeB > edgeP {
                s += " \(Analyzer.coord(b, size: size)) was nearer the center: more influence and flexibility, less certain territory."
            } else if edgeB < edgeP {
                s += " \(Analyzer.coord(b, size: size)) was closer to the edge: more secure territory at the cost of influence."
            } else {
                s += " \(Analyzer.coord(b, size: size)) balanced territory and safety better."
            }
        }
        return s
    }
}
