import Foundation

extension Round {
    public mutating func placeStone(at position: Intersection) throws {
        guard case .playing(let currentId) = state else {
            throw GoError.gameAlreadyComplete
        }
        let color: StoneColor = playerColor(for: currentId)

        guard isOnBoard(position) else { throw GoError.outOfBounds }
        guard stone(at: position) == nil else { throw GoError.positionOccupied }

        let savedBoard: [StoneColor?] = board
        let savedBlackCaptures: Int = blackCaptures
        let savedWhiteCaptures: Int = whiteCaptures

        board[indexFor(position)] = color

        var totalCaptured: Int = 0
        var processedPositions: Set<Intersection> = []
        for neighbor in neighbors(of: position) {
            guard processedPositions.contains(neighbor) == false else { continue }
            guard let nColor: StoneColor = stone(at: neighbor), nColor == color.opposite else { continue }
            let nGroup: Set<Intersection> = group(containing: neighbor)
            processedPositions.formUnion(nGroup)
            if liberties(of: nGroup).isEmpty {
                totalCaptured += nGroup.count
                for pos in nGroup {
                    board[indexFor(pos)] = nil
                }
            }
        }

        addCaptures(for: color, count: totalCaptured)

        let placedGroup: Set<Intersection> = group(containing: position)
        if liberties(of: placedGroup).isEmpty {
            board = savedBoard
            blackCaptures = savedBlackCaptures
            whiteCaptures = savedWhiteCaptures
            throw GoError.suicide
        }

        if let previous: [StoneColor?] = previousBoardState, board == previous {
            board = savedBoard
            blackCaptures = savedBlackCaptures
            whiteCaptures = savedWhiteCaptures
            throw GoError.koViolation
        }

        previousBoardState = savedBoard
        consecutivePasses = 0

        logAction(playerId: currentId, kind: .placeStone(position))
        advanceTurn(currentPlayerId: currentId)
    }

    public mutating func pass() throws {
        guard case .playing(let currentId) = state else {
            throw GoError.gameAlreadyComplete
        }

        consecutivePasses += 1
        previousBoardState = nil

        logAction(playerId: currentId, kind: .pass)

        if consecutivePasses >= 2 {
            endGameByScoring()
        } else {
            advanceTurn(currentPlayerId: currentId)
        }
    }

    public mutating func resign() throws {
        guard case .playing(let currentId) = state else {
            throw GoError.gameAlreadyComplete
        }
        let opponentId: PlayerID = opponentPlayerId(for: currentId)
        logAction(playerId: currentId, kind: .resign)
        state = .complete(result: .resignation(winningPlayerId: opponentId))
        completed = .now
    }

    mutating func placeStoneUnchecked(at position: Intersection) {
        guard case .playing(let currentId) = state else { return }
        let color: StoneColor = playerColor(for: currentId)

        let savedBoard: [StoneColor?] = board
        board[indexFor(position)] = color

        var totalCaptured: Int = 0
        var processedPositions: Set<Intersection> = []
        for neighbor in neighbors(of: position) {
            guard processedPositions.contains(neighbor) == false else { continue }
            guard let nColor: StoneColor = stone(at: neighbor), nColor == color.opposite else { continue }
            let nGroup: Set<Intersection> = group(containing: neighbor)
            processedPositions.formUnion(nGroup)
            if liberties(of: nGroup).isEmpty {
                totalCaptured += nGroup.count
                for pos in nGroup {
                    board[indexFor(pos)] = nil
                }
            }
        }

        addCaptures(for: color, count: totalCaptured)
        previousBoardState = savedBoard
        consecutivePasses = 0

        logAction(playerId: currentId, kind: .placeStone(position))
        advanceTurn(currentPlayerId: currentId)
    }

    mutating func passUnchecked() {
        guard case .playing(let currentId) = state else { return }

        consecutivePasses += 1
        previousBoardState = nil

        logAction(playerId: currentId, kind: .pass)

        if consecutivePasses >= 2 {
            endGameByScoring()
        } else {
            advanceTurn(currentPlayerId: currentId)
        }
    }

    private mutating func addCaptures(for color: StoneColor, count: Int) {
        guard count > 0 else { return }
        switch color {
        case .black: blackCaptures += count
        case .white: whiteCaptures += count
        }
    }

    private mutating func logAction(playerId: PlayerID, kind: Action.Kind) {
        log.append(Action(playerId: playerId, kind: kind, timestamp: .now))
        trimLog()
    }

    private mutating func advanceTurn(currentPlayerId: PlayerID) {
        let opponentId: PlayerID = opponentPlayerId(for: currentPlayerId)
        state = .playing(playerId: opponentId)
    }

    private mutating func trimLog() {
        if log.count > Self.maxLogActions {
            log.removeFirst(log.count - Self.maxLogActions)
        }
    }

    private mutating func endGameByScoring() {
        let scores: (blackScore: Double, whiteScore: Double) = calculateScores()
        let winnerId: PlayerID
        if scores.blackScore > scores.whiteScore {
            winnerId = playerIdForColor(.black)
        } else {
            winnerId = playerIdForColor(.white)
        }
        state = .complete(result: .score(
            winningPlayerId: winnerId,
            blackScore: scores.blackScore,
            whiteScore: scores.whiteScore
        ))
        completed = .now
    }
}
