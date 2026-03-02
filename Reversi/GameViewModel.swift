import Foundation
import SwiftUI
import Combine

enum GameMode: String, CaseIterable, Identifiable {
    case humanVsHuman = "Человек vs Человек"
    case humanVsAI = "Человек vs Компьютер"
    var id: String { rawValue }
}

@MainActor
final class GameViewModel: ObservableObject {

    @Published var board: [[Disc]] = ReversiEngine.newGameBoard()
    @Published var currentPlayer: Disc = .black

    @Published var mode: GameMode = .humanVsHuman
    @Published var difficulty: AIDifficulty = .novice

    let humanDisc: Disc = .black
    let aiDisc: Disc = .white

    @Published var statusText: String = ""
    @Published var gameOverText: String? = nil

    var legal: Set<Move> {
        ReversiEngine.legalMoves(board: board, player: currentPlayer)
    }

    var counts: (black: Int, white: Int, empty: Int) {
        ReversiEngine.count(board: board)
    }

    init() {
        updateStatus()
    }

    func newGame() {
        board = ReversiEngine.newGameBoard()
        currentPlayer = .black
        gameOverText = nil
        updateStatus()
        maybeMakeAIMoveIfNeeded()
    }

    func tapCell(r: Int, c: Int) {
        guard gameOverText == nil else { return }

        if mode == .humanVsAI, currentPlayer == aiDisc { return }

        let move = Move(r: r, c: c)
        guard ReversiEngine.isLegal(board: board, player: currentPlayer, move: move) else { return }

        board = ReversiEngine.apply(board: board, player: currentPlayer, move: move)
        advanceTurnAfterMove()
    }

    private func advanceTurnAfterMove() {
        currentPlayer = currentPlayer.opponent

        if ReversiEngine.legalMoves(board: board, player: currentPlayer).isEmpty {
            let other = currentPlayer.opponent
            if ReversiEngine.legalMoves(board: board, player: other).isEmpty {
                finishGame()
                return
            } else {
                // pass
                currentPlayer = other
                statusText = "Ход пропущен: нет допустимых ходов."
            }
        }

        if ReversiEngine.isGameOver(board: board) {
            finishGame()
            return
        }

        updateStatus()
        maybeMakeAIMoveIfNeeded()
    }

    private func maybeMakeAIMoveIfNeeded() {
        guard gameOverText == nil else { return }
        guard mode == .humanVsAI else { return }
        guard currentPlayer == aiDisc else { return }

        Task {
            try? await Task.sleep(nanoseconds: 200_000_000)

            let move = AIPlayer.chooseMove(board: board, aiPlayer: aiDisc, difficulty: difficulty)
            if let m = move {
                board = ReversiEngine.apply(board: board, player: aiDisc, move: m)
                advanceTurnAfterMove()
            } else {
                currentPlayer = humanDisc
                updateStatus()
            }
        }
    }

    private func finishGame() {
        let c = counts
        if c.black > c.white {
            gameOverText = "Игра окончена. Победили Чёрные: \(c.black) : \(c.white)"
        } else if c.white > c.black {
            gameOverText = "Игра окончена. Победили Белые: \(c.white) : \(c.black)"
        } else {
            gameOverText = "Игра окончена. Ничья: \(c.black) : \(c.white)"
        }
        updateStatus()
    }

    private func updateStatus() {
        let c = counts
        let playerName = (currentPlayer == .black) ? "Чёрные" : "Белые"
        var modeText = mode.rawValue
        if mode == .humanVsAI {
            modeText += " (\(difficulty.rawValue))"
        }
        statusText = "\(modeText) • Ход: \(playerName) • Чёрные \(c.black) / Белые \(c.white)"
    }
}
