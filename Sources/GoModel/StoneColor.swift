import Foundation

public enum StoneColor: String, Equatable, Codable, Sendable, CaseIterable, Hashable {
    case black
    case white

    public var opposite: StoneColor {
        switch self {
        case .black: .white
        case .white: .black
        }
    }

    public var displayableName: String {
        switch self {
        case .black: "Black"
        case .white: "White"
        }
    }

    public var emoji: String {
        switch self {
        case .black: "⚫"
        case .white: "⚪"
        }
    }
}
