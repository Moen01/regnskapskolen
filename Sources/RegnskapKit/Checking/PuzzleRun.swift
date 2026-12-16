import Foundation

/// Working through a list of puzzles without going back to the list between each one: the
/// neighbours of the open puzzle, and what the learner entered in the ones already visited.
public struct PuzzleRun: Sendable {
    private var sessions: [String: PuzzleSession] = [:]

    public init() {}

    public static func previous(before puzzle: Puzzle, in list: [Puzzle]) -> Puzzle? {
        guard let index = list.firstIndex(where: { $0.id == puzzle.id }), index > 0 else { return nil }
        return list[index - 1]
    }

    public static func next(after puzzle: Puzzle, in list: [Puzzle]) -> Puzzle? {
        guard let index = list.firstIndex(where: { $0.id == puzzle.id }), index + 1 < list.count else { return nil }
        return list[index + 1]
    }

    /// The puzzle's place in the list, counted from 1, for "2 av 6".
    public static func position(of puzzle: Puzzle, in list: [Puzzle]) -> Int? {
        list.firstIndex { $0.id == puzzle.id }.map { $0 + 1 }
    }

    public mutating func keep(_ session: PuzzleSession) { sessions[session.puzzle.id] = session }

    /// What was entered the last time this puzzle was open in the run. A puzzle whose content has
    /// changed since then starts blank: the old answer belongs to the old text.
    public func session(for puzzle: Puzzle) -> PuzzleSession? {
        guard let kept = sessions[puzzle.id], kept.puzzle == puzzle else { return nil }
        return kept
    }
}
