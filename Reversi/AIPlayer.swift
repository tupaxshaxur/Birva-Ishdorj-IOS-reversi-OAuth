import Foundation

enum AIDifficulty: String, CaseIterable, Identifiable {
    case novice = "Новичок"
    case pro = "Профессионал"
    var id: String { rawValue }
}

struct AIPlayer {

    // Formula (1) style evaluation:
    // score = sum(si for flipped) + ss(for move square)
    // ss: corner 0.8, edge 0.4, else 0
    // si: flipped edge 2, else 1
    static func scoreMoveNovice(board: [[Disc]], player: Disc, move: Move) -> Double {
        let flips = ReversiEngine.allFlips(board: board, player: player, move: move)
        if flips.isEmpty { return -Double.infinity }

        var score: Double = 0

        // sum si
        for f in flips {
            score += ReversiEngine.isEdge(f.r, f.c) ? 2.0 : 1.0
        }

        // ss
        if ReversiEngine.isCorner(move.r, move.c) {
            score += 0.8
        } else if ReversiEngine.isEdge(move.r, move.c) {
            score += 0.4
        } else {
            score += 0.0
        }
        return score
    }

    // Choose best move for novice
    static func bestMoveNovice(board: [[Disc]], player: Disc) -> Move? {
        let moves = Array(ReversiEngine.legalMoves(board: board, player: player))
        guard !moves.isEmpty else { return nil }

        var best: Move? = nil
        var bestScore = -Double.infinity

        // "If several, take first encountered" – we keep stable order by sorting
        let sorted = moves.sorted { ($0.r, $0.c) < ($1.r, $1.c) }
        for m in sorted {
            let s = scoreMoveNovice(board: board, player: player, move: m)
            if s > bestScore {
                bestScore = s
                best = m
            }
        }
        return best
    }

    // Professional (2-ply):
    // score = (best for AI now) - (best for opponent after AI move)
    static func bestMovePro(board: [[Disc]], player: Disc) -> Move? {
        let myMoves = Array(ReversiEngine.legalMoves(board: board, player: player))
        guard !myMoves.isEmpty else { return nil }

        var best: Move? = nil
        var bestScore = -Double.infinity

        let sorted = myMoves.sorted { ($0.r, $0.c) < ($1.r, $1.c) }

        for myMove in sorted {
            let afterMy = ReversiEngine.apply(board: board, player: player, move: myMove)
            let myGain = scoreMoveNovice(board: board, player: player, move: myMove)

            // opponent reply (novice evaluation for opponent as in the pdf description)
            let opp = player.opponent
            let oppBestMove = bestMoveNovice(board: afterMy, player: opp)

            let oppGain: Double
            if let om = oppBestMove {
                oppGain = scoreMoveNovice(board: afterMy, player: opp, move: om)
            } else {
                oppGain = 0 // no reply move => no immediate "threat"
            }

            let total = myGain - oppGain
            if total > bestScore {
                bestScore = total
                best = myMove
            }
        }

        return best
    }

    static func chooseMove(board: [[Disc]], aiPlayer: Disc, difficulty: AIDifficulty) -> Move? {
        switch difficulty {
        case .novice:
            return bestMoveNovice(board: board, player: aiPlayer)
        case .pro:
            return bestMovePro(board: board, player: aiPlayer)
        }
    }
}
