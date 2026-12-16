import XCTest
@testable import RegnskapKit

final class PuzzleRunTests: XCTestCase {
    static let fixtures = Bundle.module.resourceURL!.appendingPathComponent("Fixtures/puzzles/valid")
    func fixture(_ name: String) throws -> Puzzle { try Puzzle.load(url: Self.fixtures.appendingPathComponent("\(name).json")) }
    func list() throws -> [Puzzle] { [try fixture("quiz"), try fixture("regnut"), try fixture("postering")] }

    func testStepsToTheNeighboursInListOrder() throws {
        let list = try list()
        XCTAssertEqual(PuzzleRun.next(after: list[0], in: list), list[1])
        XCTAssertEqual(PuzzleRun.next(after: list[1], in: list), list[2])
        XCTAssertEqual(PuzzleRun.previous(before: list[2], in: list), list[1])
        XCTAssertEqual(PuzzleRun.previous(before: list[1], in: list), list[0])
    }

    func testTheEndsHaveNoNeighbour() throws {
        let list = try list()
        XCTAssertNil(PuzzleRun.previous(before: list[0], in: list))
        XCTAssertNil(PuzzleRun.next(after: list[2], in: list))
    }

    func testAPuzzleOutsideTheListHasNoNeighbourAndNoPosition() throws {
        let list = try list()
        let others = Array(list.dropFirst())
        XCTAssertNil(PuzzleRun.next(after: list[0], in: others))
        XCTAssertNil(PuzzleRun.previous(before: list[0], in: others))
        XCTAssertNil(PuzzleRun.position(of: list[0], in: others))
    }

    func testPositionCountsFromOne() throws {
        let list = try list()
        XCTAssertEqual(PuzzleRun.position(of: list[0], in: list), 1)
        XCTAssertEqual(PuzzleRun.position(of: list[2], in: list), 3)
    }

    func testKeepsWhatTheLearnerEnteredForEachPuzzle() throws {
        let list = try list()
        var run = PuzzleRun()
        XCTAssertNil(run.session(for: list[0]))

        var session = PuzzleSession(puzzle: list[0])
        session.attempt = .quiz(2)
        session.check()
        run.keep(session)

        XCTAssertEqual(run.session(for: list[0]), session)
        XCTAssertEqual(run.session(for: list[0])?.isFinished, true)
        XCTAssertNil(run.session(for: list[1]))
    }

    func testAKeptSessionIsDroppedWhenThePuzzleItselfHasChanged() throws {
        // The content folder is reloaded while the app runs; an answer to the old text must not show on the new one.
        let old = try fixture("quiz")
        var run = PuzzleRun()
        run.keep(PuzzleSession(puzzle: old))

        let source = Self.fixtures.appendingPathComponent("quiz.json")
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: source)) as? [String: Any])
        json["tittel"] = "En annen tittel"
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("puzzlerun-\(UUID().uuidString).json")
        try JSONSerialization.data(withJSONObject: json).write(to: copy)
        defer { try? FileManager.default.removeItem(at: copy) }
        let edited = try Puzzle.load(url: copy)

        XCTAssertEqual(edited.id, old.id)
        XCTAssertNil(run.session(for: edited))
    }
}
