import Foundation

enum Stone: Int {
    case empty = 0, black = 1, white = 2

    var opponent: Stone {
        switch self {
        case .black: return .white
        case .white: return .black
        case .empty: return .empty
        }
    }
    var name: String {
        switch self {
        case .black: return "Black"
        case .white: return "White"
        case .empty: return "None"
        }
    }
}

struct Point: Hashable {
    var r: Int
    var c: Int
}

struct Move: Identifiable {
    let id = UUID()
    let number: Int
    let player: Stone
    let point: Point?   // nil = pass
}

struct Board {
    let size: Int
    var cells: [Stone]

    init(size: Int) {
        self.size = size
        self.cells = Array(repeating: .empty, count: size * size)
    }

    func inBounds(_ p: Point) -> Bool {
        p.r >= 0 && p.r < size && p.c >= 0 && p.c < size
    }

    subscript(_ p: Point) -> Stone {
        get { cells[p.r * size + p.c] }
        set { cells[p.r * size + p.c] = newValue }
    }

    func neighbors(_ p: Point) -> [Point] {
        let cand: [Point] = [Point(r: p.r - 1, c: p.c), Point(r: p.r + 1, c: p.c),
                             Point(r: p.r, c: p.c - 1), Point(r: p.r, c: p.c + 1)]
        return cand.filter { inBounds($0) }
    }

    /// Returns the group containing p and its liberty count.
    func group(at p: Point) -> (stones: [Point], liberties: Int) {
        let color = self[p]
        var seen: Set<Point> = [p]
        var stack: [Point] = [p]
        var libs: Set<Point> = []
        while let cur = stack.popLast() {
            for n in neighbors(cur) {
                let v = self[n]
                if v == .empty {
                    libs.insert(n)
                } else if v == color && !seen.contains(n) {
                    seen.insert(n)
                    stack.append(n)
                }
            }
        }
        return (Array(seen), libs.count)
    }

    /// Attempts a move. Returns new board and captured count, or nil if illegal (occupied / suicide).
    func playing(_ p: Point, as color: Stone) -> (board: Board, captured: Int)? {
        guard inBounds(p), self[p] == .empty else { return nil }
        var b = self
        b[p] = color
        var captured = 0
        for n in b.neighbors(p) where b[n] == color.opponent {
            let g = b.group(at: n)
            if g.liberties == 0 {
                for s in g.stones { b[s] = .empty }
                captured += g.stones.count
            }
        }
        if b.group(at: p).liberties == 0 { return nil }
        return (b, captured)
    }

    /// Area scoring: stones + surrounded empty regions.
    func areaScore() -> (black: Int, white: Int) {
        var black = 0
        var white = 0
        var seen: Set<Point> = []
        for r in 0..<size {
            for c in 0..<size {
                let p = Point(r: r, c: c)
                switch self[p] {
                case .black: black += 1
                case .white: white += 1
                case .empty:
                    if seen.contains(p) { continue }
                    var region: [Point] = []
                    var stack: [Point] = [p]
                    seen.insert(p)
                    var touchB = false
                    var touchW = false
                    while let cur = stack.popLast() {
                        region.append(cur)
                        for n in neighbors(cur) {
                            switch self[n] {
                            case .black: touchB = true
                            case .white: touchW = true
                            case .empty:
                                if !seen.contains(n) {
                                    seen.insert(n)
                                    stack.append(n)
                                }
                            }
                        }
                    }
                    if touchB && !touchW { black += region.count }
                    if touchW && !touchB { white += region.count }
                }
            }
        }
        return (black, white)
    }

    /// Influence-based territory estimate: positive favors black.
    func influenceBalance() -> Double {
        var inf = Array(repeating: 0.0, count: cells.count)
        for r in 0..<size {
            for c in 0..<size {
                let s = self[Point(r: r, c: c)]
                if s == .empty { continue }
                let sign: Double = s == .black ? 1 : -1
                for dr in -3...3 {
                    for dc in -3...3 {
                        let rr = r + dr
                        let cc = c + dc
                        if rr < 0 || cc < 0 || rr >= size || cc >= size { continue }
                        let d = abs(dr) + abs(dc)
                        if d > 3 { continue }
                        inf[rr * size + cc] += sign * (d == 0 ? 2.0 : 1.0 / Double(d + 1) * 2.0)
                    }
                }
            }
        }
        var total = 0.0
        for i in 0..<cells.count {
            if inf[i] > 0.3 { total += 1 } else if inf[i] < -0.3 { total -= 1 }
        }
        return total
    }
}
