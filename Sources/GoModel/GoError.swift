import Foundation

public enum GoError: Error, Sendable {
    case gameAlreadyComplete
    case notPlayersTurn
    case outOfBounds
    case positionOccupied
    case suicide
    case koViolation
}
