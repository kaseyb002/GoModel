import Foundation

public typealias PlayerID = String

public struct Player: Equatable, Codable, Sendable, Identifiable {
    public let id: PlayerID
    public var name: String
    public var imageURL: URL?
    public let stoneColor: StoneColor

    public enum CodingKeys: String, CodingKey {
        case id
        case name
        case imageURL = "imageUrl"
        case stoneColor
    }

    public init(
        id: PlayerID,
        name: String,
        imageURL: URL?,
        stoneColor: StoneColor
    ) {
        self.id = id
        self.name = name
        self.imageURL = imageURL
        self.stoneColor = stoneColor
    }

    public func changeStone(color: StoneColor) -> Player {
        Player(
            id: id,
            name: name,
            imageURL: imageURL,
            stoneColor: color
        )
    }
}
