import Foundation

public enum BoardSize: Int, Equatable, Codable, Sendable, CaseIterable {
    case nine = 9
    case thirteen = 13
    case nineteen = 19

    public var displayableName: String {
        switch self {
        case .nine: "9×9"
        case .thirteen: "13×13"
        case .nineteen: "19×19"
        }
    }

    public var defaultKomi: Double {
        7.5
    }

    public var intersectionCount: Int {
        rawValue * rawValue
    }

    public var starPoints: [Intersection] {
        switch self {
        case .nine:
            return [
                Intersection(row: 2, col: 2), Intersection(row: 2, col: 6),
                Intersection(row: 4, col: 4),
                Intersection(row: 6, col: 2), Intersection(row: 6, col: 6),
            ]
        case .thirteen:
            return [
                Intersection(row: 3, col: 3), Intersection(row: 3, col: 6), Intersection(row: 3, col: 9),
                Intersection(row: 6, col: 3), Intersection(row: 6, col: 6), Intersection(row: 6, col: 9),
                Intersection(row: 9, col: 3), Intersection(row: 9, col: 6), Intersection(row: 9, col: 9),
            ]
        case .nineteen:
            return [
                Intersection(row: 3, col: 3), Intersection(row: 3, col: 9), Intersection(row: 3, col: 15),
                Intersection(row: 9, col: 3), Intersection(row: 9, col: 9), Intersection(row: 9, col: 15),
                Intersection(row: 15, col: 3), Intersection(row: 15, col: 9), Intersection(row: 15, col: 15),
            ]
        }
    }

    public func handicapPositions(count: Int) -> [Intersection] {
        let stars: [Intersection] = starPoints
        guard count >= 2, count <= stars.count else { return [] }

        switch self {
        case .nine:
            switch count {
            case 2: return [stars[0], stars[4]]
            case 3: return [stars[0], stars[4], stars[3]]
            case 4: return [stars[0], stars[1], stars[3], stars[4]]
            case 5: return [stars[0], stars[1], stars[2], stars[3], stars[4]]
            default: return []
            }
        case .thirteen, .nineteen:
            // stars: [0]=NW, [1]=N, [2]=NE, [3]=W, [4]=C, [5]=E, [6]=SW, [7]=S, [8]=SE
            switch count {
            case 2: return [stars[2], stars[6]]
            case 3: return [stars[2], stars[6], stars[8]]
            case 4: return [stars[0], stars[2], stars[6], stars[8]]
            case 5: return [stars[0], stars[2], stars[4], stars[6], stars[8]]
            case 6: return [stars[0], stars[2], stars[3], stars[5], stars[6], stars[8]]
            case 7: return [stars[0], stars[2], stars[3], stars[4], stars[5], stars[6], stars[8]]
            case 8: return [stars[0], stars[1], stars[2], stars[3], stars[5], stars[6], stars[7], stars[8]]
            case 9: return stars
            default: return []
            }
        }
    }
}
