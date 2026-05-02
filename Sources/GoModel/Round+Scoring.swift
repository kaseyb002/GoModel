import Foundation

extension Round {
    public func calculateScores() -> (blackScore: Double, whiteScore: Double) {
        var blackScore: Double = 0
        var whiteScore: Double = 0

        for stone in board {
            switch stone {
            case .black: blackScore += 1
            case .white: whiteScore += 1
            case nil: break
            }
        }

        var visited: Set<Int> = []
        for idx in 0..<board.count where board[idx] == nil && visited.contains(idx) == false {
            let pos: Intersection = intersectionFor(index: idx)
            let (region, borderingColors): (Set<Intersection>, Set<StoneColor>) =
                floodFillTerritory(from: pos, visited: &visited)

            if borderingColors.count == 1 {
                let territorySize: Double = Double(region.count)
                if borderingColors.contains(.black) {
                    blackScore += territorySize
                } else {
                    whiteScore += territorySize
                }
            }
        }

        whiteScore += komi

        return (blackScore, whiteScore)
    }

    public func territory(for color: StoneColor) -> Set<Intersection> {
        var result: Set<Intersection> = []
        var visited: Set<Int> = []

        for idx in 0..<board.count where board[idx] == nil && visited.contains(idx) == false {
            let pos: Intersection = intersectionFor(index: idx)
            let (region, borderingColors): (Set<Intersection>, Set<StoneColor>) =
                floodFillTerritory(from: pos, visited: &visited)

            if borderingColors.count == 1 && borderingColors.contains(color) {
                result.formUnion(region)
            }
        }

        return result
    }

    private func floodFillTerritory(
        from start: Intersection,
        visited: inout Set<Int>
    ) -> (region: Set<Intersection>, borderingColors: Set<StoneColor>) {
        var region: Set<Intersection> = []
        var borderingColors: Set<StoneColor> = []
        var queue: [Intersection] = [start]

        while queue.isEmpty == false {
            let current: Intersection = queue.removeFirst()
            let idx: Int = indexFor(current)
            guard visited.contains(idx) == false else { continue }

            if let color: StoneColor = board[idx] {
                borderingColors.insert(color)
                continue
            }

            visited.insert(idx)
            region.insert(current)

            for neighbor in neighbors(of: current) {
                let nIdx: Int = indexFor(neighbor)
                if visited.contains(nIdx) == false {
                    queue.append(neighbor)
                }
            }
        }

        return (region, borderingColors)
    }
}
