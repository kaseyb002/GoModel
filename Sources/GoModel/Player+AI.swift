import Foundation

extension Player {
    public static func aiPlayer(
        id: PlayerID = UUID().uuidString,
        name: String = "AI Player",
        difficulty: AIDifficulty,
        stoneColor: StoneColor
    ) -> AIPlayer {
        AIPlayer(
            id: id,
            name: name,
            imageURL: nil,
            stoneColor: stoneColor,
            difficulty: difficulty
        )
    }
}

public struct AIPlayer: Equatable, Codable, Sendable, Identifiable {
    public let id: PlayerID
    public var name: String
    public var imageURL: URL?
    public let stoneColor: StoneColor
    public let difficulty: AIDifficulty

    public enum CodingKeys: String, CodingKey {
        case id
        case name
        case imageURL = "imageUrl"
        case stoneColor
        case difficulty
    }

    public init(
        id: PlayerID,
        name: String,
        imageURL: URL?,
        stoneColor: StoneColor,
        difficulty: AIDifficulty
    ) {
        self.id = id
        self.name = name
        self.imageURL = imageURL
        self.stoneColor = stoneColor
        self.difficulty = difficulty
    }

    public func changeStone(color: StoneColor) -> AIPlayer {
        AIPlayer(
            id: id,
            name: name,
            imageURL: imageURL,
            stoneColor: color,
            difficulty: difficulty
        )
    }

    public var asPlayer: Player {
        Player(
            id: id,
            name: name,
            imageURL: imageURL,
            stoneColor: stoneColor
        )
    }
}
