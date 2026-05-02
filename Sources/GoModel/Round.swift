import Foundation

public struct Round: Equatable, Codable, Sendable {
    public static let maxLogActions: Int = 100
    public static let defaultKomi: Double = 7.5

    public let started: Date
    public internal(set) var completed: Date?
    public internal(set) var log: [Action] = []
    public internal(set) var state: State
    public internal(set) var players: [Player]
    public internal(set) var boardSize: BoardSize
    public internal(set) var board: [StoneColor?]
    public internal(set) var blackCaptures: Int
    public internal(set) var whiteCaptures: Int
    public internal(set) var komi: Double
    public internal(set) var consecutivePasses: Int
    public internal(set) var previousBoardState: [StoneColor?]?
    public internal(set) var handicapStones: Int

    public enum State: Equatable, Codable, Sendable {
        case playing(playerId: PlayerID)
        case complete(result: GameResult)
    }

    public enum GameResult: Equatable, Codable, Sendable {
        case score(winningPlayerId: PlayerID, blackScore: Double, whiteScore: Double)
        case resignation(winningPlayerId: PlayerID)
    }

    public struct Action: Equatable, Codable, Sendable {
        public let playerId: PlayerID
        public let kind: Kind
        public let timestamp: Date

        public enum Kind: Equatable, Codable, Sendable {
            case placeStone(Intersection)
            case pass
            case resign
        }

        public init(playerId: PlayerID, kind: Kind, timestamp: Date) {
            self.playerId = playerId
            self.kind = kind
            self.timestamp = timestamp
        }
    }
}
