import SwiftUI

struct BoardMarker {
    var point: Point
    var color: Color
}

struct BoardView: View {
    let board: Board
    var lastMove: Point? = nil
    var markers: [BoardMarker] = []
    var onTap: ((Point) -> Void)? = nil

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let cell = side / CGFloat(board.size)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.boardGradient)
                    .shadow(color: .black.opacity(0.4), radius: 10, y: 6)
                Canvas { ctx, _ in
                    drawGrid(ctx: ctx, cell: cell)
                }
                stonesLayer(cell: cell)
                markersLayer(cell: cell)
            }
            .frame(width: side, height: side)
            .contentShape(Rectangle())
            .gesture(
                SpatialTapGesture().onEnded { value in
                    guard let onTap = onTap else { return }
                    let c = Int((value.location.x / cell).rounded(.down))
                    let r = Int((value.location.y / cell).rounded(.down))
                    let p = Point(r: r, c: c)
                    if board.inBounds(p) { onTap(p) }
                }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func drawGrid(ctx: GraphicsContext, cell: CGFloat) {
        let n = board.size
        var path = Path()
        for i in 0..<n {
            let pos = cell * (CGFloat(i) + 0.5)
            path.move(to: CGPoint(x: cell * 0.5, y: pos))
            path.addLine(to: CGPoint(x: cell * (CGFloat(n) - 0.5), y: pos))
            path.move(to: CGPoint(x: pos, y: cell * 0.5))
            path.addLine(to: CGPoint(x: pos, y: cell * (CGFloat(n) - 0.5)))
        }
        ctx.stroke(path, with: .color(Theme.ink.opacity(0.75)), lineWidth: 1)
        for p in starPoints() {
            let center = CGPoint(x: cell * (CGFloat(p.c) + 0.5), y: cell * (CGFloat(p.r) + 0.5))
            let dot = Path(ellipseIn: CGRect(x: center.x - 3, y: center.y - 3, width: 6, height: 6))
            ctx.fill(dot, with: .color(Theme.ink.opacity(0.8)))
        }
    }

    private func starPoints() -> [Point] {
        let n = board.size
        switch n {
        case 9: return [Point(r: 2, c: 2), Point(r: 2, c: 6), Point(r: 6, c: 2), Point(r: 6, c: 6), Point(r: 4, c: 4)]
        case 13: return [Point(r: 3, c: 3), Point(r: 3, c: 9), Point(r: 9, c: 3), Point(r: 9, c: 9), Point(r: 6, c: 6)]
        default: return [Point(r: 3, c: 3), Point(r: 3, c: 15), Point(r: 15, c: 3), Point(r: 15, c: 15),
                         Point(r: 9, c: 9), Point(r: 3, c: 9), Point(r: 9, c: 3), Point(r: 9, c: 15), Point(r: 15, c: 9)]
        }
    }

    private func stonesLayer(cell: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(0..<(board.size * board.size), id: \.self) { i in
                let p = Point(r: i / board.size, c: i % board.size)
                let s = board[p]
                if s != .empty {
                    StoneView(color: s, isLast: p == lastMove)
                        .frame(width: cell * 0.92, height: cell * 0.92)
                        .position(x: cell * (CGFloat(p.c) + 0.5), y: cell * (CGFloat(p.r) + 0.5))
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .animation(.spring(duration: 0.3), value: board.cells)
        .allowsHitTesting(false)
    }

    private func markersLayer(cell: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(0..<markers.count, id: \.self) { i in
                let m = markers[i]
                Circle()
                    .strokeBorder(m.color, lineWidth: 3)
                    .background(Circle().fill(m.color.opacity(0.25)))
                    .frame(width: cell * 0.7, height: cell * 0.7)
                    .position(x: cell * (CGFloat(m.point.c) + 0.5), y: cell * (CGFloat(m.point.r) + 0.5))
            }
        }
        .allowsHitTesting(false)
    }
}

struct StoneView: View {
    let color: Stone
    var isLast: Bool = false

    var body: some View {
        ZStack {
            Circle()
                .fill(fill)
                .shadow(color: .black.opacity(0.45), radius: 2, x: 1, y: 2)
            if isLast {
                Circle()
                    .fill(color == .black ? Color.white.opacity(0.9) : Theme.ink.opacity(0.8))
                    .frame(width: 8, height: 8)
            }
        }
    }

    private var fill: RadialGradient {
        if color == .black {
            return RadialGradient(colors: [Color(white: 0.38), Color(white: 0.05)],
                                  center: .topLeading, startRadius: 1, endRadius: 28)
        }
        return RadialGradient(colors: [Color.white, Color(white: 0.80)],
                              center: .topLeading, startRadius: 1, endRadius: 28)
    }
}
