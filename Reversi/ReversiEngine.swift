import Foundation

enum Disc: Int, Codable {
    case empty = 0
    case black = 1
    case white = 2

    var opponent: Disc {
        switch self {
        case .black: return .white
        case .white: return .black
        case .empty: return .empty
        }
    }
}

struct Move: Hashable {
    let r: Int
    let c: Int
}

struct ReversiEngine {

    static let size = 8
    static let directions: [(Int, Int)] = [
        (-1,-1), (-1,0), (-1,1),
        (0,-1),          (0,1),
        (1,-1),  (1,0),  (1,1)
    ]

    static func newGameBoard() -> [[Disc]] {
        var b = Array(repeating: Array(repeating: Disc.empty, count: size), count: size)
        b[3][3] = .white
        b[4][4] = .white
        b[3][4] = .black
        b[4][3] = .black
        return b
    }

    static func inBounds(_ r: Int, _ c: Int) -> Bool {
        (0..<size).contains(r) && (0..<size).contains(c)
    }

    static func flipsInDirection(board: [[Disc]], player: Disc, from r: Int, _ c: Int, dir dr: Int, _ dc: Int) -> [Move] {
        guard inBounds(r, c), board[r][c] == .empty else { return [] }

        var rr = r + dr
        var cc = c + dc
        var captured: [Move] = []

        guard inBounds(rr, cc), board[rr][cc] == player.opponent else { return [] }

        while inBounds(rr, cc) {
            let cell = board[rr][cc]
            if cell == player.opponent {
                captured.append(Move(r: rr, c: cc))
            } else if cell == player {
                return captured
            } else {
                return []
            }
            rr += dr
            cc += dc
        }
        return []
    }

    static func allFlips(board: [[Disc]], player: Disc, move: Move) -> [Move] {
        var all: [Move] = []
        for (dr, dc) in directions {
            all.append(contentsOf: flipsInDirection(board: board, player: player, from: move.r, move.c, dir: dr, dc))
        }
        return all
    }

    static func isLegal(board: [[Disc]], player: Disc, move: Move) -> Bool {
        guard inBounds(move.r, move.c), board[move.r][move.c] == .empty else { return false }
        return !allFlips(board: board, player: player, move: move).isEmpty
    }

    static func legalMoves(board: [[Disc]], player: Disc) -> Set<Move> {
        var result: Set<Move> = []
        for r in 0..<size {
            for c in 0..<size {
                let m = Move(r: r, c: c)
                if isLegal(board: board, player: player, move: m) {
                    result.insert(m)
                }
            }
        }
        return result
    }

    static func apply(board: [[Disc]], player: Disc, move: Move) -> [[Disc]] {
        var b = board
        let flips = allFlips(board: board, player: player, move: move)
        b[move.r][move.c] = player
        for f in flips {
            b[f.r][f.c] = player
        }
        return b
    }

    static func count(board: [[Disc]]) -> (black: Int, white: Int, empty: Int) {
        var black = 0, white = 0, empty = 0
        for r in 0..<size {
            for c in 0..<size {
                switch board[r][c] {
                case .black: black += 1
                case .white: white += 1
                case .empty: empty += 1
                }
            }
        }
        return (black, white, empty)
    }

    static func isGameOver(board: [[Disc]]) -> Bool {
        let noMovesBlack = legalMoves(board: board, player: .black).isEmpty
        let noMovesWhite = legalMoves(board: board, player: .white).isEmpty
        let empties = count(board: board).empty
        return empties == 0 || (noMovesBlack && noMovesWhite)
    }

    static func isCorner(_ r: Int, _ c: Int) -> Bool {
        (r == 0 || r ==  size-1) && (c == 0 || c == size-1)
    }

    static func isEdge(_ r: Int, _ c: Int) -> Bool {
        r == 0 || r == size-1 || c == 0 || c == size-1
    }
}  
