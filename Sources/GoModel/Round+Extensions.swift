import Foundation

// MARK: - Player helpers

extension Round {
    public func playerColor(for playerId: PlayerID) -> StoneColor {
        players.first(where: { $0.id == playerId })!.stoneColor
    }

    func opponentPlayerId(for playerId: PlayerID) -> PlayerID {
        players.first(where: { $0.id != playerId })!.id
    }

    public func player(byID id: PlayerID) -> Player? {
        players.first(where: { $0.id == id })
    }

    public func playerIdForColor(_ color: StoneColor) -> PlayerID {
        players.first(where: { $0.stoneColor == color })!.id
    }

    public func isPlayersTurn(playerID: PlayerID) -> Bool {
        switch state {
        case .playing(let id):
            return playerID == id
        case .complete:
            return false
        }
    }

    public var currentPlayer: Player? {
        switch state {
        case .playing(let playerID):
            player(byID: playerID)
        case .complete:
            nil
        }
    }
}

// MARK: - Board geometry

extension Round {
    public func indexFor(_ position: Intersection) -> Int {
        position.row * boardSize.rawValue + position.col
    }

    public func intersectionFor(index: Int) -> Intersection {
        let size: Int = boardSize.rawValue
        return Intersection(row: index / size, col: index % size)
    }

    public func isOnBoard(_ position: Intersection) -> Bool {
        let size: Int = boardSize.rawValue
        return position.row >= 0 && position.row < size
            && position.col >= 0 && position.col < size
    }

    public func neighbors(of position: Intersection) -> [Intersection] {
        let offsets: [(Int, Int)] = [(-1, 0), (1, 0), (0, -1), (0, 1)]
        var result: [Intersection] = []
        for (dr, dc) in offsets {
            let neighbor: Intersection = Intersection(row: position.row + dr, col: position.col + dc)
            if isOnBoard(neighbor) {
                result.append(neighbor)
            }
        }
        return result
    }
}

// MARK: - Board state queries

extension Round {
    public func stone(at position: Intersection) -> StoneColor? {
        board[indexFor(position)]
    }

    public func group(containing position: Intersection) -> Set<Intersection> {
        guard let color: StoneColor = stone(at: position) else { return [] }
        var visited: Set<Intersection> = []
        var queue: [Intersection] = [position]
        while queue.isEmpty == false {
            let current: Intersection = queue.removeFirst()
            guard visited.contains(current) == false else { continue }
            guard stone(at: current) == color else { continue }
            visited.insert(current)
            for neighbor in neighbors(of: current) {
                if visited.contains(neighbor) == false {
                    queue.append(neighbor)
                }
            }
        }
        return visited
    }

    public func liberties(of group: Set<Intersection>) -> Set<Intersection> {
        var libs: Set<Intersection> = []
        for pos in group {
            for neighbor in neighbors(of: pos) {
                if stone(at: neighbor) == nil {
                    libs.insert(neighbor)
                }
            }
        }
        return libs
    }

    public func libertiesOfGroup(at position: Intersection) -> Set<Intersection> {
        liberties(of: group(containing: position))
    }

    public func stoneCount(for color: StoneColor) -> Int {
        board.filter { $0 == color }.count
    }

    public func captures(for color: StoneColor) -> Int {
        switch color {
        case .black: blackCaptures
        case .white: whiteCaptures
        }
    }
}

// MARK: - Legal moves

extension Round {
    public func legalMoves(for color: StoneColor) -> [Intersection] {
        var moves: [Intersection] = []
        let size: Int = boardSize.rawValue
        for row in 0..<size {
            for col in 0..<size {
                let pos: Intersection = Intersection(row: row, col: col)
                if isLegalMove(at: pos, for: color) {
                    moves.append(pos)
                }
            }
        }
        return moves
    }

    public func isLegalMove(at position: Intersection, for color: StoneColor) -> Bool {
        guard isOnBoard(position), stone(at: position) == nil else { return false }

        var testBoard: [StoneColor?] = board
        let idx: Int = indexFor(position)
        testBoard[idx] = color

        var processedPositions: Set<Intersection> = []
        for neighbor in neighbors(of: position) {
            guard processedPositions.contains(neighbor) == false else { continue }
            let nIdx: Int = indexFor(neighbor)
            guard let nColor: StoneColor = testBoard[nIdx], nColor == color.opposite else { continue }
            let nGroup: Set<Intersection> = findGroup(on: testBoard, containing: neighbor)
            processedPositions.formUnion(nGroup)
            if findLiberties(on: testBoard, of: nGroup).isEmpty {
                for pos in nGroup {
                    testBoard[indexFor(pos)] = nil
                }
            }
        }

        let placedGroup: Set<Intersection> = findGroup(on: testBoard, containing: position)
        if findLiberties(on: testBoard, of: placedGroup).isEmpty {
            return false
        }

        if let previous: [StoneColor?] = previousBoardState, testBoard == previous {
            return false
        }

        return true
    }

    func findGroup(on testBoard: [StoneColor?], containing position: Intersection) -> Set<Intersection> {
        let idx: Int = indexFor(position)
        guard let color: StoneColor = testBoard[idx] else { return [] }
        var visited: Set<Intersection> = []
        var queue: [Intersection] = [position]
        while queue.isEmpty == false {
            let current: Intersection = queue.removeFirst()
            guard visited.contains(current) == false else { continue }
            let cIdx: Int = indexFor(current)
            guard testBoard[cIdx] == color else { continue }
            visited.insert(current)
            for neighbor in neighbors(of: current) {
                if visited.contains(neighbor) == false {
                    queue.append(neighbor)
                }
            }
        }
        return visited
    }

    func findLiberties(on testBoard: [StoneColor?], of group: Set<Intersection>) -> Set<Intersection> {
        var libs: Set<Intersection> = []
        for pos in group {
            for neighbor in neighbors(of: pos) {
                let nIdx: Int = indexFor(neighbor)
                if testBoard[nIdx] == nil {
                    libs.insert(neighbor)
                }
            }
        }
        return libs
    }
}

// MARK: - State extensions

extension Round.State {
    public var isComplete: Bool {
        switch self {
        case .complete: true
        case .playing: false
        }
    }

    public var winningPlayerId: PlayerID? {
        switch self {
        case .complete(let result):
            switch result {
            case .score(let id, _, _): id
            case .resignation(let id): id
            }
        case .playing: nil
        }
    }
}
