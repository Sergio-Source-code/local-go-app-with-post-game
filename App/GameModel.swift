import SwiftUI
import Observation

struct Snapshot {
    let board: Board
    let toPlay: Stone
    let blackCaptures: Int
    let whiteCaptures: Int
}

@Observable
final class GameModel {
    var size: Int = 9
    var komi: Double = 6.5
    var board: Board = Board(size: 9)
    var toPlay: Stone = .black
    var moves: [Move] = []
    var snapshots: [Snapshot] = []      // state BEFORE each move
    var history: [[Stone]] = []         // previous board cell arrays for ko
    var blackCaptures = 0
    var whiteCaptures = 0
    var consecutivePasses = 0
    var isOver = false
    var message: String = ""

    func start(size: Int, komi: Double) {
        self.size = size
        self.komi = komi
        board = Board(size: size)
        toPlay = .black
        moves = []
        snapshots = []
        history = [board.cells]
        blackCaptures = 0
        whiteCaptures = 0
        consecutivePasses = 0
        isOver = false
        message = ""
    }

    private func record() {
        snapshots.append(Snapshot(board: board, toPlay: toPlay,
                                  blackCaptures: blackCaptures, whiteCaptures: whiteCaptures))
    }

    @discardableResult
    func play(_ p: Point) -> Bool {
        guard !isOver else { return false }
        guard let result = board.playing(p, as: toPlay) else {
            message = "Illegal move"
            return false
        }
        // simple ko: cannot recreate the position before the previous move
        if history.count >= 2, result.board.cells == history[history.count - 2] {
            message = "Ko: that repeats the previous position"
            return false
        }
        record()
        board = result.board
        if toPlay == .black { blackCaptures += result.captured } else { whiteCaptures += result.captured }
        moves.append(Move(number: moves.count + 1, player: toPlay, point: p))
        history.append(board.cells)
        toPlay = toPlay.opponent
        consecutivePasses = 0
        message = ""
        return true
    }

    func pass() {
        guard !isOver else { return }
        record()
        moves.append(Move(number: moves.count + 1, player: toPlay, point: nil))
        history.append(board.cells)
        toPlay = toPlay.opponent
        consecutivePasses += 1
        message = ""
        if consecutivePasses >= 2 { isOver = true }
    }

    func resign() {
        isOver = true
    }

    var score: (black: Double, white: Double) {
        let s = board.areaScore()
        return (Double(s.black), Double(s.white) + komi)
    }

    var winnerText: String {
        let s = score
        let diff = abs(s.black - s.white)
        if s.black > s.white { return "Black wins by \(fmt(diff))" }
        return "White wins by \(fmt(diff))"
    }

    func fmt(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
    }
}
