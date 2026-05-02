import Foundation

public enum AIDifficulty: String, CaseIterable, Codable, Sendable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
}

public struct AIEngine: Sendable {
    private let difficulty: AIDifficulty

    public init(difficulty: AIDifficulty) {
        self.difficulty = difficulty
    }

    public func getBestMove(for round: Round, playerId: PlayerID) -> Intersection? {
        let color: StoneColor = round.playerColor(for: playerId)
        let moves: [Intersection] = round.legalMoves(for: color)
        guard moves.isEmpty == false else { return nil }

        if shouldPass(round: round, color: color, moves: moves) {
            return nil
        }

        switch difficulty {
        case .easy:
            return getEasyMove(moves: moves, round: round, color: color)
        case .medium:
            return getMediumMove(moves: moves, round: round, color: color)
        case .hard:
            return getHardMove(moves: moves, round: round, color: color)
        }
    }

    // MARK: - Pass logic

    private func shouldPass(round: Round, color: StoneColor, moves: [Intersection]) -> Bool {
        let totalStones: Int = round.stoneCount(for: .black) + round.stoneCount(for: .white)
        let boardArea: Int = round.boardSize.intersectionCount

        if totalStones < boardArea / 4 { return false }

        let hasCaptureMove: Bool = moves.contains { isCaptureMove($0, round: round, color: color) }
        if hasCaptureMove { return false }

        let hasContactMove: Bool = moves.contains { move in
            round.neighbors(of: move).contains { round.stone(at: $0) == color.opposite }
        }
        return hasContactMove == false
    }

    // MARK: - Easy: mostly random with slight capture preference

    private func getEasyMove(moves: [Intersection], round: Round, color: StoneColor) -> Intersection {
        let captureMoves: [Intersection] = moves.filter { isCaptureMove($0, round: round, color: color) }
        if captureMoves.isEmpty == false && Double.random(in: 0...1) < 0.4 {
            return captureMoves.randomElement()!
        }
        return moves.randomElement()!
    }

    // MARK: - Medium: heuristic scoring

    private func getMediumMove(moves: [Intersection], round: Round, color: StoneColor) -> Intersection {
        var bestScore: Double = -.infinity
        var bestMove: Intersection = moves[0]

        for move in moves {
            let score: Double = evaluateMove(move, round: round, color: color)
            if score > bestScore {
                bestScore = score
                bestMove = move
            }
        }

        return bestMove
    }

    // MARK: - Hard: deeper positional heuristics

    private func getHardMove(moves: [Intersection], round: Round, color: StoneColor) -> Intersection {
        var bestScore: Double = -.infinity
        var bestMove: Intersection = moves[0]

        for move in moves {
            var score: Double = evaluateMove(move, round: round, color: color)
            score += evaluateInfluence(move, round: round, color: color)
            if score > bestScore {
                bestScore = score
                bestMove = move
            }
        }

        return bestMove
    }

    // MARK: - Move evaluation

    private func evaluateMove(_ move: Intersection, round: Round, color: StoneColor) -> Double {
        var score: Double = 0.0
        let size: Int = round.boardSize.rawValue

        let capturedCount: Int = captureSize(move, round: round, color: color)
        if capturedCount > 0 {
            score += Double(capturedCount) * 5.0
        }

        let center: Double = Double(size - 1) / 2.0
        let distFromCenter: Double = abs(Double(move.row) - center) + abs(Double(move.col) - center)
        let maxDist: Double = center * 2.0
        score += (maxDist - distFromCenter) / maxDist * 2.0

        let isEdge: Bool = move.row == 0 || move.row == size - 1
            || move.col == 0 || move.col == size - 1
        if isEdge && round.log.count < size {
            score -= 2.0
        }

        var friendlyNeighbors: Int = 0
        for neighbor in round.neighbors(of: move) {
            if round.stone(at: neighbor) == color {
                friendlyNeighbors += 1
            }
        }
        score += Double(friendlyNeighbors) * 0.5

        if wouldBeSelfAtari(move, round: round, color: color) {
            score -= 4.0
        }

        if savesGroupInAtari(move, round: round, color: color) {
            score += 6.0
        }

        if putsOpponentInAtari(move, round: round, color: color) {
            score += 3.0
        }

        return score
    }

    private func evaluateInfluence(
        _ move: Intersection, round: Round, color: StoneColor
    ) -> Double {
        var score: Double = 0.0
        let size: Int = round.boardSize.rawValue
        let radius: Int = 3
        var friendlyCount: Int = 0
        var enemyCount: Int = 0
        var emptyCount: Int = 0

        for dr in -radius...radius {
            for dc in -radius...radius {
                let r: Int = move.row + dr
                let c: Int = move.col + dc
                guard r >= 0, r < size, c >= 0, c < size else { continue }
                let pos: Intersection = Intersection(row: r, col: c)
                if round.stone(at: pos) == color {
                    friendlyCount += 1
                } else if round.stone(at: pos) == color.opposite {
                    enemyCount += 1
                } else {
                    emptyCount += 1
                }
            }
        }

        score += Double(emptyCount) * 0.1
        score += Double(friendlyCount) * 0.3

        if enemyCount > friendlyCount * 2 {
            score -= 1.5
        }

        let thirdLine: Bool = move.row == 2 || move.row == size - 3
            || move.col == 2 || move.col == size - 3
        let fourthLine: Bool = move.row == 3 || move.row == size - 4
            || move.col == 3 || move.col == size - 4
        if round.log.count < size * 2 {
            if fourthLine { score += 1.0 }
            if thirdLine { score += 0.8 }
        }

        return score
    }

    // MARK: - Tactical helpers

    private func isCaptureMove(
        _ move: Intersection, round: Round, color: StoneColor
    ) -> Bool {
        captureSize(move, round: round, color: color) > 0
    }

    private func captureSize(
        _ move: Intersection, round: Round, color: StoneColor
    ) -> Int {
        var count: Int = 0
        var processed: Set<Intersection> = []
        for neighbor in round.neighbors(of: move) {
            guard processed.contains(neighbor) == false else { continue }
            guard let nColor: StoneColor = round.stone(at: neighbor),
                  nColor == color.opposite else { continue }
            let nGroup: Set<Intersection> = round.group(containing: neighbor)
            processed.formUnion(nGroup)
            let libs: Set<Intersection> = round.liberties(of: nGroup)
            if libs.count == 1 && libs.contains(move) {
                count += nGroup.count
            }
        }
        return count
    }

    private func wouldBeSelfAtari(
        _ move: Intersection, round: Round, color: StoneColor
    ) -> Bool {
        var testBoard: [StoneColor?] = round.board
        testBoard[round.indexFor(move)] = color

        for neighbor in round.neighbors(of: move) {
            let nIdx: Int = round.indexFor(neighbor)
            guard let nColor: StoneColor = testBoard[nIdx],
                  nColor == color.opposite else { continue }
            let nGroup: Set<Intersection> = round.findGroup(on: testBoard, containing: neighbor)
            if round.findLiberties(on: testBoard, of: nGroup).isEmpty {
                for pos in nGroup {
                    testBoard[round.indexFor(pos)] = nil
                }
            }
        }

        let placedGroup: Set<Intersection> = round.findGroup(on: testBoard, containing: move)
        let libs: Set<Intersection> = round.findLiberties(on: testBoard, of: placedGroup)
        return libs.count == 1 && placedGroup.count > 1
    }

    private func savesGroupInAtari(
        _ move: Intersection, round: Round, color: StoneColor
    ) -> Bool {
        for neighbor in round.neighbors(of: move) {
            guard round.stone(at: neighbor) == color else { continue }
            let friendlyGroup: Set<Intersection> = round.group(containing: neighbor)
            let libs: Set<Intersection> = round.liberties(of: friendlyGroup)
            if libs.count == 1 {
                return true
            }
        }
        return false
    }

    private func putsOpponentInAtari(
        _ move: Intersection, round: Round, color: StoneColor
    ) -> Bool {
        for neighbor in round.neighbors(of: move) {
            guard let nColor: StoneColor = round.stone(at: neighbor),
                  nColor == color.opposite else { continue }
            let nGroup: Set<Intersection> = round.group(containing: neighbor)
            let libs: Set<Intersection> = round.liberties(of: nGroup)
            if libs.count == 2 && libs.contains(move) {
                return true
            }
        }
        return false
    }
}

// MARK: - Round convenience for AI

extension Round {
    public mutating func makeAITurn(difficulty: AIDifficulty, playerId: PlayerID) throws {
        guard case .playing(let id) = state, id == playerId else {
            throw GoError.notPlayersTurn
        }
        let ai: AIEngine = AIEngine(difficulty: difficulty)
        if let move: Intersection = ai.getBestMove(for: self, playerId: playerId) {
            try placeStone(at: move)
        } else {
            try pass()
        }
    }

    mutating func makeAITurnUnchecked(difficulty: AIDifficulty, playerId: PlayerID) {
        guard case .playing(let id) = state, id == playerId else { return }
        let ai: AIEngine = AIEngine(difficulty: difficulty)
        if let move: Intersection = ai.getBestMove(for: self, playerId: playerId) {
            placeStoneUnchecked(at: move)
        } else {
            passUnchecked()
        }
    }
}
