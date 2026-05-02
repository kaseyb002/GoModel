import Foundation
import Testing
@testable import GoModel

// MARK: - Test helpers

private func makePlayers() -> [Player] {
    let p1: Player = Player(id: "alice", name: "Alice", imageURL: nil, stoneColor: .black)
    let p2: Player = Player(id: "bob", name: "Bob", imageURL: nil, stoneColor: .white)
    return [p1, p2]
}

private func makeEmptyBoard(size: BoardSize = .nine) -> [StoneColor?] {
    Array(repeating: nil, count: size.intersectionCount)
}

private func winnerID(_ round: Round) -> PlayerID? {
    round.state.winningPlayerId
}

private func currentPlayerId(_ round: Round) -> PlayerID? {
    switch round.state {
    case .playing(let id):
        return id
    case .complete:
        return nil
    }
}

// MARK: - Board setup tests

@Test
func emptyBoardCorrectSize() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    #expect(round.board.count == 81)
    #expect(round.board.allSatisfy { $0 == nil })
}

@Test
func nineteenByNineteenBoardSize() {
    let round: Round = Round(players: makePlayers(), boardSize: .nineteen)
    #expect(round.board.count == 361)
    #expect(round.boardSize == .nineteen)
}

@Test
func thirteenByThirteenBoardSize() {
    let round: Round = Round(players: makePlayers(), boardSize: .thirteen)
    #expect(round.board.count == 169)
    #expect(round.boardSize == .thirteen)
}

@Test
func blackGoesFirst() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    #expect(currentPlayerId(round) == "alice")
    #expect(round.players[0].stoneColor == .black)
}

@Test
func colorsAssignedCorrectly() {
    let p1: Player = Player(id: "a", name: "A", imageURL: nil, stoneColor: .white)
    let p2: Player = Player(id: "b", name: "B", imageURL: nil, stoneColor: .white)
    let round: Round = Round(players: [p1, p2], boardSize: .nine)
    #expect(round.players[0].stoneColor == .black)
    #expect(round.players[1].stoneColor == .white)
}

@Test
func initialStateIsPlaying() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    if case .playing(let id) = round.state {
        #expect(id == "alice")
    } else {
        #expect(Bool(false), "Expected playing state")
    }
}

@Test
func capturesStartAtZero() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    #expect(round.blackCaptures == 0)
    #expect(round.whiteCaptures == 0)
}

@Test
func defaultKomiIs7Point5() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    #expect(round.komi == 7.5)
}

@Test
func customKomi() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine, komi: 6.5)
    #expect(round.komi == 6.5)
}

// MARK: - Stone placement tests

@Test
func placeStoneOnEmptyBoard() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    let pos: Intersection = Intersection(row: 4, col: 4)
    try round.placeStone(at: pos)

    #expect(round.stone(at: pos) == .black)
    #expect(currentPlayerId(round) == "bob")
}

@Test
func turnsAlternate() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.placeStone(at: Intersection(row: 0, col: 0))
    #expect(currentPlayerId(round) == "bob")

    try round.placeStone(at: Intersection(row: 1, col: 1))
    #expect(currentPlayerId(round) == "alice")
}

@Test
func cannotPlaceOnOccupiedIntersection() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.placeStone(at: Intersection(row: 4, col: 4))

    #expect(throws: GoError.positionOccupied) {
        try round.placeStone(at: Intersection(row: 4, col: 4))
    }
}

@Test
func cannotPlaceOutOfBounds() {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    #expect(throws: GoError.outOfBounds) {
        try round.placeStone(at: Intersection(row: 9, col: 0))
    }
}

@Test
func placementLogsAction() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    let pos: Intersection = Intersection(row: 3, col: 3)
    try round.placeStone(at: pos)

    #expect(round.log.count == 1)
    #expect(round.log[0].playerId == "alice")
    if case .placeStone(let p) = round.log[0].kind {
        #expect(p == pos)
    } else {
        #expect(Bool(false), "Expected placeStone action")
    }
}

// MARK: - Capture tests

@Test
func captureSingleStone() throws {
    // Set up: white stone at (1,0) surrounded on 3 sides, black plays the 4th
    //   B .
    //   W B
    //   B .
    let players: [Player] = makePlayers()
    var board: [StoneColor?] = makeEmptyBoard(size: .nine)
    let size: Int = 9
    board[0 * size + 0] = .black  // (0,0)
    board[1 * size + 0] = .white  // (1,0) - target
    board[2 * size + 0] = .black  // (2,0)
    board[1 * size + 1] = .black  // (1,1)
    // (1,0) has one liberty at... wait, it's on the left edge
    // neighbors of (1,0): (0,0)=B, (2,0)=B, (1,1)=B, no (1,-1)
    // Actually (1,0) is surrounded: up=(0,0)=B, down=(2,0)=B, right=(1,1)=B, left=off board
    // So it has 0 liberties already!

    // Let me restructure: place white at (1,1), surround it
    board = makeEmptyBoard(size: .nine)
    board[0 * size + 1] = .black  // (0,1) above
    board[2 * size + 1] = .black  // (2,1) below
    board[1 * size + 0] = .black  // (1,0) left
    board[1 * size + 1] = .white  // (1,1) white to capture

    var round: Round = Round(
        players: players,
        boardSize: .nine,
        board: board,
        state: .playing(playerId: "alice")
    )

    // Black plays at (1,2) to capture the white stone at (1,1)
    try round.placeStone(at: Intersection(row: 1, col: 2))

    #expect(round.stone(at: Intersection(row: 1, col: 1)) == nil)
    #expect(round.blackCaptures == 1)
}

@Test
func captureGroup() throws {
    // Two white stones at (1,1) and (1,2), surrounded by black
    let players: [Player] = makePlayers()
    var board: [StoneColor?] = makeEmptyBoard(size: .nine)
    let size: Int = 9
    board[1 * size + 1] = .white
    board[1 * size + 2] = .white
    // Surround: top
    board[0 * size + 1] = .black
    board[0 * size + 2] = .black
    // Bottom
    board[2 * size + 1] = .black
    board[2 * size + 2] = .black
    // Left
    board[1 * size + 0] = .black
    // Right - to be played

    var round: Round = Round(
        players: players,
        boardSize: .nine,
        board: board,
        state: .playing(playerId: "alice")
    )

    try round.placeStone(at: Intersection(row: 1, col: 3))

    #expect(round.stone(at: Intersection(row: 1, col: 1)) == nil)
    #expect(round.stone(at: Intersection(row: 1, col: 2)) == nil)
    #expect(round.blackCaptures == 2)
}

@Test
func captureOpensLiberties() throws {
    // Black stone at (0,0) with white surrounding. Black captures white first.
    // This tests that capture happens before suicide check.
    //
    //  . B .        B captures at (0,0):
    //  B W .   →    place black, capture white, black now has liberty
    //  . B .
    let players: [Player] = makePlayers()
    var board: [StoneColor?] = makeEmptyBoard(size: .nine)
    let size: Int = 9
    // White at center (1,1) with one liberty at (1,0)
    board[1 * size + 1] = .white
    board[0 * size + 1] = .black  // above white
    board[2 * size + 1] = .black  // below white
    board[1 * size + 2] = .black  // right of white
    // White's only liberty is (1,0)
    // If black plays (1,0), black captures white at (1,1)

    var round: Round = Round(
        players: players,
        boardSize: .nine,
        board: board,
        state: .playing(playerId: "alice")
    )

    try round.placeStone(at: Intersection(row: 1, col: 0))
    #expect(round.stone(at: Intersection(row: 1, col: 1)) == nil)
    #expect(round.stone(at: Intersection(row: 1, col: 0)) == .black)
    #expect(round.blackCaptures == 1)
}

// MARK: - Suicide tests

@Test
func suicideIsIllegal() {
    // Black plays into a fully surrounded position with no captures
    let players: [Player] = makePlayers()
    var board: [StoneColor?] = makeEmptyBoard(size: .nine)
    let size: Int = 9
    // White stones surrounding (1,1)
    board[0 * size + 1] = .white
    board[2 * size + 1] = .white
    board[1 * size + 0] = .white
    board[1 * size + 2] = .white

    var round: Round = Round(
        players: players,
        boardSize: .nine,
        board: board,
        state: .playing(playerId: "alice")
    )

    #expect(throws: GoError.suicide) {
        try round.placeStone(at: Intersection(row: 1, col: 1))
    }
    #expect(round.stone(at: Intersection(row: 1, col: 1)) == nil)
}

@Test
func suicideInCornerIsIllegal() {
    let players: [Player] = makePlayers()
    var board: [StoneColor?] = makeEmptyBoard(size: .nine)
    let size: Int = 9
    board[0 * size + 1] = .white
    board[1 * size + 0] = .white

    var round: Round = Round(
        players: players,
        boardSize: .nine,
        board: board,
        state: .playing(playerId: "alice")
    )

    #expect(throws: GoError.suicide) {
        try round.placeStone(at: Intersection(row: 0, col: 0))
    }
}

// MARK: - Ko tests

@Test
func koRulePreventsImmediateRecapture() throws {
    // Classic ko shape:
    //   . B W .
    //   B . B W
    //   . B W .
    // Black captures at (1,1) taking white stone. White cannot immediately recapture.
    let players: [Player] = makePlayers()
    var board: [StoneColor?] = makeEmptyBoard(size: .nine)
    let size: Int = 9

    // Set up the ko shape around (1,1) and (1,2)
    board[0 * size + 1] = .black
    board[0 * size + 2] = .white
    board[1 * size + 0] = .black
    board[1 * size + 2] = .black
    board[1 * size + 3] = .white
    board[2 * size + 1] = .black
    board[2 * size + 2] = .white

    // White stone at (1,1) to be captured
    board[1 * size + 1] = .white

    // It's currently white's turn with a white stone at (1,1)
    // Actually let me restructure: black captures white's stone
    var round: Round = Round(
        players: players,
        boardSize: .nine,
        board: board,
        state: .playing(playerId: "alice")
    )

    // Wait, (1,1) already has a white stone. Let me set up differently.
    // Black captures white at (1,1) by... wait, white already has 0 liberties?
    // (1,1) neighbors: (0,1)=B, (2,1)=B, (1,0)=B, (1,2)=B
    // That's 0 liberties for white at (1,1). That's an invalid position.

    // Let me set up a proper ko:
    //   . B W .
    //   B W . W
    //   . B W .
    // Black plays at (1,2) capturing white at (1,1)
    board = makeEmptyBoard(size: .nine)
    board[0 * size + 1] = .black
    board[0 * size + 2] = .white
    board[1 * size + 0] = .black
    board[1 * size + 1] = .white  // to be captured
    board[1 * size + 3] = .white
    board[2 * size + 1] = .black
    board[2 * size + 2] = .white

    round = Round(
        players: players,
        boardSize: .nine,
        board: board,
        state: .playing(playerId: "alice")
    )

    // Black plays (1,2) capturing white at (1,1)
    try round.placeStone(at: Intersection(row: 1, col: 2))
    #expect(round.stone(at: Intersection(row: 1, col: 1)) == nil)
    #expect(round.stone(at: Intersection(row: 1, col: 2)) == .black)
    #expect(round.blackCaptures == 1)

    // White tries to recapture at (1,1) - should be ko violation
    #expect(throws: GoError.koViolation) {
        try round.placeStone(at: Intersection(row: 1, col: 1))
    }
}

@Test
func koAllowsPlayElsewhereThenRecapture() throws {
    // After ko, playing elsewhere and then recapturing is legal
    let players: [Player] = makePlayers()
    var board: [StoneColor?] = makeEmptyBoard(size: .nine)
    let size: Int = 9

    board[0 * size + 1] = .black
    board[0 * size + 2] = .white
    board[1 * size + 0] = .black
    board[1 * size + 1] = .white
    board[1 * size + 3] = .white
    board[2 * size + 1] = .black
    board[2 * size + 2] = .white

    var round: Round = Round(
        players: players,
        boardSize: .nine,
        board: board,
        state: .playing(playerId: "alice")
    )

    // Black captures at (1,2)
    try round.placeStone(at: Intersection(row: 1, col: 2))
    #expect(round.blackCaptures == 1)

    // White plays elsewhere (ko threat)
    try round.placeStone(at: Intersection(row: 8, col: 8))

    // Black responds elsewhere
    try round.placeStone(at: Intersection(row: 8, col: 7))

    // Now white CAN recapture at (1,1) because the board state is different
    try round.placeStone(at: Intersection(row: 1, col: 1))
    #expect(round.stone(at: Intersection(row: 1, col: 1)) == .white)
}

// MARK: - Pass and game end tests

@Test
func passAdvancesTurn() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    #expect(currentPlayerId(round) == "alice")

    try round.pass()
    #expect(currentPlayerId(round) == "bob")
    #expect(round.consecutivePasses == 1)
}

@Test
func twoConsecutivePassesEndGame() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.pass()
    try round.pass()

    #expect(round.state.isComplete)
    #expect(round.completed != nil)
}

@Test
func passResetsAfterPlacement() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.pass()
    #expect(round.consecutivePasses == 1)

    try round.placeStone(at: Intersection(row: 4, col: 4))
    #expect(round.consecutivePasses == 0)
}

@Test
func passLogsAction() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.pass()

    #expect(round.log.count == 1)
    #expect(round.log[0].kind == .pass)
    #expect(round.log[0].playerId == "alice")
}

// MARK: - Resign tests

@Test
func resignEndsGame() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.resign()

    #expect(round.state.isComplete)
    #expect(winnerID(round) == "bob")
    #expect(round.completed != nil)
}

@Test
func resignLogsAction() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.resign()

    #expect(round.log.count == 1)
    #expect(round.log[0].kind == .resign)
}

@Test
func cannotActAfterGameComplete() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.resign()

    #expect(throws: GoError.gameAlreadyComplete) {
        try round.placeStone(at: Intersection(row: 0, col: 0))
    }
    #expect(throws: GoError.gameAlreadyComplete) {
        try round.pass()
    }
}

// MARK: - Scoring tests

@Test
func emptyBoardScoringGivesWhiteWin() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.pass()
    try round.pass()

    // Empty board: 0 stones each, 0 territory each, white gets 7.5 komi
    if case .complete(let result) = round.state,
       case .score(let winnerId, let blackScore, let whiteScore) = result {
        #expect(winnerId == "bob")
        #expect(blackScore == 0.0)
        #expect(whiteScore == 7.5)
    } else {
        #expect(Bool(false), "Expected score result")
    }
}

@Test
func scoringCountsStonesAndTerritory() {
    // Simple 5x5-like scenario on a 9x9 board
    // Black owns left side, white owns right side
    let players: [Player] = makePlayers()
    var board: [StoneColor?] = makeEmptyBoard(size: .nine)
    let size: Int = 9

    // Black wall on column 3
    for row in 0..<size {
        board[row * size + 3] = .black
    }
    // White wall on column 5
    for row in 0..<size {
        board[row * size + 5] = .white
    }

    let round: Round = Round(
        players: players,
        boardSize: .nine,
        board: board,
        state: .playing(playerId: "alice"),
        komi: 0
    )

    let scores: (blackScore: Double, whiteScore: Double) = round.calculateScores()
    // Black: 9 stones + 27 territory (cols 0-2) = 36
    // White: 9 stones + 27 territory (cols 6-8) = 36
    // Column 4 is dame (bordered by both)
    #expect(scores.blackScore == 36.0)
    #expect(scores.whiteScore == 36.0)
}

@Test
func scoringIncludesKomi() {
    let players: [Player] = makePlayers()
    let board: [StoneColor?] = makeEmptyBoard(size: .nine)
    let round: Round = Round(
        players: players,
        boardSize: .nine,
        board: board,
        state: .playing(playerId: "alice"),
        komi: 6.5
    )

    let scores: (blackScore: Double, whiteScore: Double) = round.calculateScores()
    #expect(scores.whiteScore == 6.5)
    #expect(scores.blackScore == 0.0)
}

@Test
func territoryCalculation() {
    let players: [Player] = makePlayers()
    var board: [StoneColor?] = makeEmptyBoard(size: .nine)
    let size: Int = 9

    // Black encloses top-left corner: row 0, cols 0-2 are empty territory
    // Black wall: (0,3), (1,0), (1,1), (1,2), (1,3)
    board[0 * size + 3] = .black
    board[1 * size + 0] = .black
    board[1 * size + 1] = .black
    board[1 * size + 2] = .black
    board[1 * size + 3] = .black
    // White stone makes the rest of the board disputed (dame)
    board[8 * size + 8] = .white

    let round: Round = Round(
        players: players,
        boardSize: .nine,
        board: board,
        state: .playing(playerId: "alice")
    )

    let blackTerritory: Set<Intersection> = round.territory(for: .black)
    #expect(blackTerritory.count == 3)
    #expect(blackTerritory.contains(Intersection(row: 0, col: 0)))
    #expect(blackTerritory.contains(Intersection(row: 0, col: 1)))
    #expect(blackTerritory.contains(Intersection(row: 0, col: 2)))
}

// MARK: - Handicap tests

@Test
func handicapPlacesStones() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine, handicapStones: 4)
    let positions: [Intersection] = BoardSize.nine.handicapPositions(count: 4)
    for pos in positions {
        #expect(round.stone(at: pos) == .black)
    }
    #expect(round.handicapStones == 4)
}

@Test
func handicapWhiteGoesFirst() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine, handicapStones: 2)
    #expect(currentPlayerId(round) == "bob")
}

@Test
func handicapKomiIs0Point5() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine, handicapStones: 2)
    #expect(round.komi == 0.5)
}

@Test
func handicapCustomKomi() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine, handicapStones: 2, komi: 0)
    #expect(round.komi == 0)
}

@Test
func nineteenByNineteenHandicap() {
    let round: Round = Round(players: makePlayers(), boardSize: .nineteen, handicapStones: 9)
    let positions: [Intersection] = BoardSize.nineteen.handicapPositions(count: 9)
    for pos in positions {
        #expect(round.stone(at: pos) == .black)
    }
    #expect(round.stoneCount(for: .black) == 9)
}

// MARK: - Group and liberty tests

@Test
func singleStoneGroup() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.placeStone(at: Intersection(row: 4, col: 4))

    let grp: Set<Intersection> = round.group(containing: Intersection(row: 4, col: 4))
    #expect(grp.count == 1)
    #expect(grp.contains(Intersection(row: 4, col: 4)))
}

@Test
func connectedGroupForms() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.placeStone(at: Intersection(row: 4, col: 4))  // black
    try round.placeStone(at: Intersection(row: 0, col: 0))  // white
    try round.placeStone(at: Intersection(row: 4, col: 5))  // black

    let grp: Set<Intersection> = round.group(containing: Intersection(row: 4, col: 4))
    #expect(grp.count == 2)
    #expect(grp.contains(Intersection(row: 4, col: 4)))
    #expect(grp.contains(Intersection(row: 4, col: 5)))
}

@Test
func libertyCount() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.placeStone(at: Intersection(row: 4, col: 4))  // center stone

    let libs: Set<Intersection> = round.libertiesOfGroup(at: Intersection(row: 4, col: 4))
    #expect(libs.count == 4)
}

@Test
func cornerStoneLiberties() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.placeStone(at: Intersection(row: 0, col: 0))

    let libs: Set<Intersection> = round.libertiesOfGroup(at: Intersection(row: 0, col: 0))
    #expect(libs.count == 2)
}

@Test
func edgeStoneLiberties() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.placeStone(at: Intersection(row: 0, col: 4))

    let libs: Set<Intersection> = round.libertiesOfGroup(at: Intersection(row: 0, col: 4))
    #expect(libs.count == 3)
}

// MARK: - Legal moves tests

@Test
func legalMovesOnEmptyBoard() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    let moves: [Intersection] = round.legalMoves(for: .black)
    #expect(moves.count == 81)
}

@Test
func occupiedPositionIsNotLegal() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.placeStone(at: Intersection(row: 4, col: 4))

    let moves: [Intersection] = round.legalMoves(for: .white)
    #expect(moves.contains(Intersection(row: 4, col: 4)) == false)
}

@Test
func suicideMoveIsNotLegal() {
    let players: [Player] = makePlayers()
    var board: [StoneColor?] = makeEmptyBoard(size: .nine)
    let size: Int = 9
    board[0 * size + 1] = .white
    board[1 * size + 0] = .white
    board[1 * size + 2] = .white
    board[2 * size + 1] = .white

    let round: Round = Round(
        players: players,
        boardSize: .nine,
        board: board,
        state: .playing(playerId: "alice")
    )

    #expect(round.isLegalMove(at: Intersection(row: 1, col: 1), for: .black) == false)
}

// MARK: - Log tests

@Test
func logTrimsToMaxActions() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    var turnCount: Int = 0
    let maxTurns: Int = 200

    while round.state.isComplete == false && turnCount < maxTurns {
        guard case .playing(let currentId) = round.state else { break }
        round.makeAITurnUnchecked(difficulty: .easy, playerId: currentId)
        turnCount += 1
    }

    #expect(round.log.count <= Round.maxLogActions)
}

// MARK: - Board geometry tests

@Test
func neighborsOfCenter() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    let neighbors: [Intersection] = round.neighbors(of: Intersection(row: 4, col: 4))
    #expect(neighbors.count == 4)
}

@Test
func neighborsOfCorner() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    let neighbors: [Intersection] = round.neighbors(of: Intersection(row: 0, col: 0))
    #expect(neighbors.count == 2)
}

@Test
func neighborsOfEdge() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    let neighbors: [Intersection] = round.neighbors(of: Intersection(row: 0, col: 4))
    #expect(neighbors.count == 3)
}

@Test
func indexConversion() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    let pos: Intersection = Intersection(row: 3, col: 5)
    let idx: Int = round.indexFor(pos)
    let back: Intersection = round.intersectionFor(index: idx)
    #expect(back == pos)
}

// MARK: - Fake tests

@Test
func playerFakeHasDefaults() {
    let player: Player = Player.fake()
    #expect(player.name == "Fake Player")
    #expect(player.id.isEmpty == false)
    #expect(player.stoneColor == .black)
}

@Test
func roundFakeCreatesValidGame() {
    let round: Round = Round.fake()
    #expect(round.players.count == 2)
    #expect(round.boardSize == .nine)
    #expect(round.state.isComplete == false)
}

@Test
func actionFakeHasDefaults() {
    let action: Round.Action = Round.Action.fake()
    #expect(action.playerId == "fakePlayer")
    #expect(action.kind == .pass)
}

@Test
func intersectionFakeHasDefaults() {
    let pos: Intersection = Intersection.fake()
    #expect(pos.row == 4)
    #expect(pos.col == 4)
}

// MARK: - Stone color tests

@Test
func stoneColorProperties() {
    #expect(StoneColor.black.opposite == .white)
    #expect(StoneColor.white.opposite == .black)
    #expect(StoneColor.black.displayableName == "Black")
    #expect(StoneColor.white.displayableName == "White")
}

// MARK: - Board size tests

@Test
func boardSizeProperties() {
    #expect(BoardSize.nine.rawValue == 9)
    #expect(BoardSize.nine.intersectionCount == 81)
    #expect(BoardSize.thirteen.intersectionCount == 169)
    #expect(BoardSize.nineteen.intersectionCount == 361)
    #expect(BoardSize.nine.displayableName == "9×9")
}

@Test
func starPointCounts() {
    #expect(BoardSize.nine.starPoints.count == 5)
    #expect(BoardSize.thirteen.starPoints.count == 9)
    #expect(BoardSize.nineteen.starPoints.count == 9)
}

@Test
func handicapPositionCounts() {
    #expect(BoardSize.nineteen.handicapPositions(count: 2).count == 2)
    #expect(BoardSize.nineteen.handicapPositions(count: 9).count == 9)
    #expect(BoardSize.nineteen.handicapPositions(count: 0).isEmpty)
    #expect(BoardSize.nineteen.handicapPositions(count: 1).isEmpty)
    #expect(BoardSize.nine.handicapPositions(count: 5).count == 5)
}

// MARK: - Codable tests

@Test
func roundEncodesAndDecodes() throws {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    let encoder: JSONEncoder = .init()
    let decoder: JSONDecoder = .init()
    decoder.keyDecodingStrategy = .convertFromSnakeCase

    let data: Data = try encoder.encode(round)
    let decoded: Round = try decoder.decode(Round.self, from: data)
    #expect(decoded == round)
}

@Test
func playerEncodesAndDecodes() throws {
    let player: Player = Player(
        id: "test", name: "Test",
        imageURL: URL(string: "https://example.com/img.png"),
        stoneColor: .black
    )
    let encoder: JSONEncoder = .init()
    let decoder: JSONDecoder = .init()

    let data: Data = try encoder.encode(player)
    let decoded: Player = try decoder.decode(Player.self, from: data)
    #expect(decoded == player)
}

@Test
func roundWithMovesEncodesAndDecodes() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    try round.placeStone(at: Intersection(row: 4, col: 4))
    try round.placeStone(at: Intersection(row: 3, col: 3))

    let encoder: JSONEncoder = .init()
    let decoder: JSONDecoder = .init()
    decoder.keyDecodingStrategy = .convertFromSnakeCase

    let data: Data = try encoder.encode(round)
    let decoded: Round = try decoder.decode(Round.self, from: data)
    #expect(decoded == round)
}

// MARK: - AI tests

@Test
func easyAIReturnsValidMove() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    let ai: AIEngine = AIEngine(difficulty: .easy)
    let move: Intersection? = ai.getBestMove(for: round, playerId: "alice")
    #expect(move != nil)
    let legalMoves: [Intersection] = round.legalMoves(for: .black)
    #expect(legalMoves.contains(move!))
}

@Test
func mediumAIReturnsValidMove() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    let ai: AIEngine = AIEngine(difficulty: .medium)
    let move: Intersection? = ai.getBestMove(for: round, playerId: "alice")
    #expect(move != nil)
    let legalMoves: [Intersection] = round.legalMoves(for: .black)
    #expect(legalMoves.contains(move!))
}

@Test
func hardAIReturnsValidMove() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    let ai: AIEngine = AIEngine(difficulty: .hard)
    let move: Intersection? = ai.getBestMove(for: round, playerId: "alice")
    #expect(move != nil)
    let legalMoves: [Intersection] = round.legalMoves(for: .black)
    #expect(legalMoves.contains(move!))
}

@Test
func aiNoMovesPassesOnFullBoard() {
    let players: [Player] = makePlayers()
    // Fill the entire board with black
    let board: [StoneColor?] = Array(repeating: StoneColor.black, count: 81)
    let round: Round = Round(
        players: players,
        boardSize: .nine,
        board: board,
        state: .playing(playerId: "bob")
    )

    let ai: AIEngine = AIEngine(difficulty: .easy)
    let move: Intersection? = ai.getBestMove(for: round, playerId: "bob")
    #expect(move == nil)
}

@Test
func aiPlayerCreation() {
    let aiPlayer: AIPlayer = Player.aiPlayer(
        name: "Test AI",
        difficulty: .hard,
        stoneColor: .black
    )
    #expect(aiPlayer.name == "Test AI")
    #expect(aiPlayer.difficulty == .hard)
    #expect(aiPlayer.stoneColor == .black)
    #expect(aiPlayer.id.isEmpty == false)
}

@Test
func aiPlayerConversion() {
    let aiPlayer: AIPlayer = Player.aiPlayer(difficulty: .medium, stoneColor: .white)
    let regularPlayer: Player = aiPlayer.asPlayer
    #expect(regularPlayer.id == aiPlayer.id)
    #expect(regularPlayer.name == aiPlayer.name)
    #expect(regularPlayer.stoneColor == aiPlayer.stoneColor)
}

// MARK: - Full game playthrough

@Test
func fullGamePlaythrough() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    var turnCount: Int = 0
    let maxTurns: Int = 500

    while round.state.isComplete == false && turnCount < maxTurns {
        guard case .playing(let currentId) = round.state else { break }
        try round.makeAITurn(difficulty: .easy, playerId: currentId)
        turnCount += 1
    }

    #expect(round.state.isComplete, "Game should complete within \(maxTurns) turns")
    #expect(winnerID(round) != nil)
    #expect(round.completed != nil)
}

@Test
func aiVsAiMediumGame() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    var turnCount: Int = 0
    let maxTurns: Int = 500

    while round.state.isComplete == false && turnCount < maxTurns {
        guard case .playing(let currentId) = round.state else { break }
        let difficulty: AIDifficulty = round.playerColor(for: currentId) == .black
            ? .medium : .easy
        try round.makeAITurn(difficulty: difficulty, playerId: currentId)
        turnCount += 1
    }

    #expect(round.state.isComplete, "AI vs AI game should complete")
}

@Test
func aiVsAiHardGame() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    var turnCount: Int = 0
    let maxTurns: Int = 500

    while round.state.isComplete == false && turnCount < maxTurns {
        guard case .playing(let currentId) = round.state else { break }
        try round.makeAITurn(difficulty: .hard, playerId: currentId)
        turnCount += 1
    }

    #expect(round.state.isComplete, "AI vs AI hard game should complete")
}

// MARK: - Player helper tests

@Test
func playerColorLookup() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    #expect(round.playerColor(for: "alice") == .black)
    #expect(round.playerColor(for: "bob") == .white)
}

@Test
func playerIdForColorLookup() {
    let round: Round = Round(players: makePlayers(), boardSize: .nine)
    #expect(round.playerIdForColor(.black) == "alice")
    #expect(round.playerIdForColor(.white) == "bob")
}

@Test
func isPlayersTurnCheck() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    #expect(round.isPlayersTurn(playerID: "alice") == true)
    #expect(round.isPlayersTurn(playerID: "bob") == false)

    try round.placeStone(at: Intersection(row: 0, col: 0))
    #expect(round.isPlayersTurn(playerID: "alice") == false)
    #expect(round.isPlayersTurn(playerID: "bob") == true)
}

@Test
func currentPlayerProperty() throws {
    var round: Round = Round(players: makePlayers(), boardSize: .nine)
    #expect(round.currentPlayer?.id == "alice")

    try round.placeStone(at: Intersection(row: 0, col: 0))
    #expect(round.currentPlayer?.id == "bob")

    try round.resign()
    #expect(round.currentPlayer == nil)
}

// MARK: - State extension tests

@Test
func stateIsCompleteProperty() {
    let playing: Round.State = .playing(playerId: "alice")
    #expect(playing.isComplete == false)

    let complete: Round.State = .complete(result: .resignation(winningPlayerId: "bob"))
    #expect(complete.isComplete == true)
}

@Test
func stateWinningPlayerId() {
    let playing: Round.State = .playing(playerId: "alice")
    #expect(playing.winningPlayerId == nil)

    let resign: Round.State = .complete(result: .resignation(winningPlayerId: "bob"))
    #expect(resign.winningPlayerId == "bob")

    let score: Round.State = .complete(
        result: .score(winningPlayerId: "alice", blackScore: 50, whiteScore: 40)
    )
    #expect(score.winningPlayerId == "alice")
}
