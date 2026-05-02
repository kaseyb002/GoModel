import Foundation

extension Round {
    public static func fake(
        players: [Player] = [Player.fake(), Player.fake()],
        boardSize: BoardSize = .nine
    ) -> Self {
        Round(players: players, boardSize: boardSize)
    }
}

extension Round.Action {
    public static func fake(
        playerId: PlayerID = "fakePlayer",
        kind: Round.Action.Kind = .pass,
        timestamp: Date = .now
    ) -> Self {
        Round.Action(playerId: playerId, kind: kind, timestamp: timestamp)
    }
}

extension Intersection {
    public static func fake(
        row: Int = 4,
        col: Int = 4
    ) -> Self {
        Intersection(row: row, col: col)
    }
}
