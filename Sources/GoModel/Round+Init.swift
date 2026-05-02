import Foundation

extension Round {
    public init(
        players: [Player],
        boardSize: BoardSize = .nineteen,
        handicapStones: Int = 0,
        komi: Double? = nil
    ) {
        precondition(players.count == 2, "Go requires exactly 2 players")
        let adjustedPlayers: [Player] = [
            players[0].changeStone(color: .black),
            players[1].changeStone(color: .white),
        ]
        self.started = .now
        self.players = adjustedPlayers
        self.boardSize = boardSize
        self.board = Array(repeating: nil, count: boardSize.intersectionCount)
        self.blackCaptures = 0
        self.whiteCaptures = 0
        self.consecutivePasses = 0
        self.previousBoardState = nil
        self.handicapStones = handicapStones

        if handicapStones > 0 {
            let positions: [Intersection] = boardSize.handicapPositions(count: handicapStones)
            for pos in positions {
                self.board[pos.row * boardSize.rawValue + pos.col] = .black
            }
            self.state = .playing(playerId: adjustedPlayers[1].id)
            self.komi = komi ?? 0.5
        } else {
            self.state = .playing(playerId: adjustedPlayers[0].id)
            self.komi = komi ?? boardSize.defaultKomi
        }
    }

    init(
        players: [Player],
        boardSize: BoardSize,
        board: [StoneColor?],
        state: State,
        blackCaptures: Int = 0,
        whiteCaptures: Int = 0,
        komi: Double = 7.5,
        consecutivePasses: Int = 0,
        previousBoardState: [StoneColor?]? = nil,
        handicapStones: Int = 0,
        started: Date = .now,
        completed: Date? = nil,
        log: [Action] = []
    ) {
        self.players = players
        self.boardSize = boardSize
        self.board = board
        self.state = state
        self.blackCaptures = blackCaptures
        self.whiteCaptures = whiteCaptures
        self.komi = komi
        self.consecutivePasses = consecutivePasses
        self.previousBoardState = previousBoardState
        self.handicapStones = handicapStones
        self.started = started
        self.completed = completed
        self.log = log
    }
}
