import Foundation

enum MoveGrade: String {
    case best = "Best"
    case good = "Good"
    case inaccuracy = "Inaccuracy"
    case mistake = "Mistake"
    case blunder = "Blunder"
    case pass = "Pass"

    var symbol: String {
        switch self {
        case .best: return "star.fill"
        case .good: return "checkmark.circle.fill"
        case .inaccuracy: return "questionmark.circle.fill"
        case .mistake: return "exclamationmark.circle.fill"
        case .blunder: return "xmark.octagon.fill"
        case .pass: return "forward.fill"
        }
    }
}

struct MoveAnalysis: Identifiable {
    let id = UUID()
    let move: Move
    let grade: MoveGrade
    let loss: Double              // points lost vs best (from mover's view)
    let playedValue: Double
    let bestPoint: Point?
    let bestValue: Double
    let alternatives: [(point: Point, value: Double)]
    let explanation: String
}

struct PlayerSummary {
    var best = 0
    var good = 0
    var inaccuracy = 0
    var mistake = 0
    var blunder = 0
    var avgLoss = 0.0
}

struct GameReview {
    let analyses: [MoveAnalysis]
    let black: PlayerSummary
    let white: PlayerSummary
    let swings: [MoveAnalysis]      // biggest swings
    let bestMoves: [MoveAnalysis]
}

enum Analyzer {
    /// Value of a position from `color`'s perspective (positive = good for color).
    static func evaluate(_ b: Board, captures: (Int, Int), for color: Stone) -> Double {
        let area = b.areaScore()
        var v = b.influenceBalance() * 1.0 + Double(area.black - area.white) * 0.5
        v += Double(captures.0 - captures.1) * 1.5
        // penalize groups in atari
        var seen: Set<Point> = []
        for r in 0..<b.size {
            for c in 0..<b.size {
                let p = Point(r: r, c: c)
                let s = b[p]
                if s == .empty || seen.contains(p) { continue }
                let g = b.group(at: p)
                for st in g.stones { seen.insert(st) }
                if g.liberties == 1 {
                    let pen = Double(g.stones.count) * 2.0
                    v += s == .black ? -pen : pen
                }
            }
        }
        return color == .black ? v : -v
    }

    static func candidates(_ b: Board) -> [Point] {
        var out: [Point] = []
        var any = false
        for r in 0..<b.size {
            for c in 0..<b.size {
                let p = Point(r: r, c: c)
                if b[p] != .empty { any = true; continue }
            }
        }
        for r in 0..<b.size {
            for c in 0..<b.size {
                let p = Point(r: r, c: c)
                if b[p] != .empty { continue }
                if !any { out.append(p); continue }
                // keep points within distance 2 of any stone, or on the 3rd/4th line
                var near = false
                for dr in -2...2 {
                    for dc in -2...2 {
                        let q = Point(r: r + dr, c: c + dc)
                        if b.inBounds(q) && b[q] != .empty { near = true }
                    }
                }
                if near { out.append(p) }
            }
        }
        return out
    }

    static func valueAfter(_ p: Point, board: Board, color: Stone, captures: (Int, Int)) -> Double? {
        guard let res = board.playing(p, as: color) else { return nil }
        let caps = color == .black ? (captures.0 + res.captured, captures.1)
                                   : (captures.0, captures.1 + res.captured)
        let base = evaluate(res.board, captures: caps, for: color)
        // 1-ply opponent reply: assume opponent picks the move best for them
        var worstForUs = base
        let opp = color.opponent
        let replies = candidates(res.board)
        for q in replies {
            guard let r2 = res.board.playing(q, as: opp) else { continue }
            let caps2 = opp == .black ? (caps.0 + r2.captured, caps.1) : (caps.0, caps.1 + r2.captured)
            let v = evaluate(r2.board, captures: caps2, for: color)
            if v < worstForUs { worstForUs = v }
        }
        return worstForUs
    }

    static func review(_ game: GameModel) -> GameReview {
        var analyses: [MoveAnalysis] = []
        for (i, m) in game.moves.enumerated() {
            let snap = game.snapshots[i]
            let caps = (snap.blackCaptures, snap.whiteCaptures)
            guard let p = m.point else {
                analyses.append(MoveAnalysis(move: m, grade: .pass, loss: 0, playedValue: 0,
                                             bestPoint: nil, bestValue: 0, alternatives: [],
                                             explanation: "\(m.player.name) passed."))
                continue
            }
            var scored: [(point: Point, value: Double)] = []
            for q in candidates(snap.board) {
                if let v = valueAfter(q, board: snap.board, color: m.player, captures: caps) {
                    scored.append((q, v))
                }
            }
            let played = valueAfter(p, board: snap.board, color: m.player, captures: caps) ?? 0
            scored.sort { $0.value > $1.value }
            let best = scored.first
            let bestVal = max(best?.value ?? played, played)
            let loss = max(0, bestVal - played)
            let grade = gradeFor(loss: loss, isBest: best?.point == p || loss < 0.01)
            let alts = Array(scored.filter { $0.point != p }.prefix(3))
            let bestPt: Point? = (best?.point == p) ? nil : best?.point
            analyses.append(MoveAnalysis(
                move: m, grade: grade, loss: loss, playedValue: played,
                bestPoint: bestPt, bestValue: bestVal, alternatives: alts,
                explanation: explain(m: m, grade: grade, loss: loss, snap: snap, best: best, game: game)))
        }
        return summarize(analyses)
    }

    static func gradeFor(loss: Double, isBest: Bool) -> MoveGrade {
        if isBest { return .best }
        if loss < 1.5 { return .good }
        if loss < 3.5 { return .inaccuracy }
        if loss < 7 { return .mistake }
        return .blunder
    }

    static func coord(_ p: Point, size: Int) -> String {
        let letters = Array("ABCDEFGHJKLMNOPQRST")
        return "\(letters[p.c])\(size - p.r)"
    }

    static func explain(m: Move, grade: MoveGrade, loss: Double, snap: Snapshot, best: (point: Point, value: Double)?, game: GameModel) -> String {
        guard let p = m.point else { return "Pass." }
        let size = snap.board.size
        let here = coord(p, size: size)
        var parts: [String] = []
        if let res = snap.board.playing(p, as: m.player) {
            if res.captured > 0 { parts.append("Captures \(res.captured) stone\(res.captured == 1 ? "" : "s").") }
            let g = res.board.group(at: p)
            if g.liberties == 1 { parts.append("Leaves this group in atari with a single liberty.") }
            else if g.liberties >= 5 { parts.append("Builds a flexible group with \(g.liberties) liberties.") }
            let edge = min(p.r, p.c, size - 1 - p.r, size - 1 - p.c)
            if edge == 0 { parts.append("First-line play is low in value early on.") }
            else if edge == 2 || edge == 3 { parts.append("Good balance of territory and influence.") }
        }
        switch grade {
        case .best: parts.append("Matches the strongest option found.")
        case .good: parts.append("Close to the best choice.")
        case .inaccuracy, .mistake, .blunder:
            if let b = best {
                parts.append("\(coord(b.point, size: size)) was about \(String(format: "%.1f", loss)) points better than \(here).")
            }
        case .pass: break
        }
        return parts.joined(separator: " ")
    }

    static func summarize(_ analyses: [MoveAnalysis]) -> GameReview {
        var b = PlayerSummary()
        var w = PlayerSummary()
        var bLoss = 0.0, wLoss = 0.0, bN = 0.0, wN = 0.0
        for a in analyses where a.grade != .pass {
            if a.move.player == .black {
                bump(&b, a.grade); bLoss += a.loss; bN += 1
            } else {
                bump(&w, a.grade); wLoss += a.loss; wN += 1
            }
        }
        b.avgLoss = bN > 0 ? bLoss / bN : 0
        w.avgLoss = wN > 0 ? wLoss / wN : 0
        let swings = analyses.filter { $0.loss >= 3.5 }.sorted { $0.loss > $1.loss }
        let bests = analyses.filter { $0.grade == .best && $0.move.point != nil }
            .sorted { $0.playedValue > $1.playedValue }
        return GameReview(analyses: analyses, black: b, white: w,
                          swings: Array(swings.prefix(5)), bestMoves: Array(bests.prefix(5)))
    }

    static func bump(_ s: inout PlayerSummary, _ g: MoveGrade) {
        switch g {
        case .best: s.best += 1
        case .good: s.good += 1
        case .inaccuracy: s.inaccuracy += 1
        case .mistake: s.mistake += 1
        case .blunder: s.blunder += 1
        case .pass: break
        }
    }
}
