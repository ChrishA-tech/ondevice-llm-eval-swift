import XCTest
@testable import OnDeviceLLMEval

final class EvaluatorTests: XCTestCase {
    private func makeCases() -> [EvalCase] {
        [
            EvalCase(id: "a", prompt: "Capital of France?", expected: "Paris", tags: ["geo"]),
            EvalCase(id: "b", prompt: "Capital of Japan?", expected: "Tokyo", tags: ["geo"]),
            EvalCase(id: "c", prompt: "Unknown thing?", expected: "I do not know.", tags: ["refusal"])
        ]
    }

    func testStubScoresPerfectlyOnKnownAndRefusalCases() async throws {
        let stub = StubModel(answers: [
            Metrics.normalise("Capital of France?"): "Paris",
            Metrics.normalise("Capital of Japan?"): "Tokyo"
        ])
        let report = try await Evaluator().evaluate(model: stub, cases: makeCases())
        XCTAssertEqual(report.caseCount, 3)
        XCTAssertEqual(report.exactMatchRate, 1)
        XCTAssertEqual(report.meanTokenF1, 1)
        XCTAssertEqual(report.meanTokenF1ByTag["geo"], 1)
        XCTAssertGreaterThanOrEqual(report.latencyP95Milliseconds, report.latencyP50Milliseconds)
    }

    func testWrongAnswerLowersScoresAndSlice() async throws {
        let stub = StubModel(answers: [Metrics.normalise("Capital of France?"): "London"])
        let report = try await Evaluator().evaluate(model: stub, cases: makeCases())
        XCTAssertLessThan(report.meanTokenF1, 1)
        XCTAssertLessThan(report.meanTokenF1ByTag["geo"] ?? 1, 1)
    }

    func testEmptyCaseSetThrows() async {
        let stub = StubModel(answers: [:])
        do {
            _ = try await Evaluator().evaluate(model: stub, cases: [])
            XCTFail("expected emptyCaseSet")
        } catch let error as EvalError {
            XCTAssertEqual(error, .emptyCaseSet)
        } catch { XCTFail("unexpected error \(error)") }
    }

    func testDuplicateIDsThrow() async {
        let stub = StubModel(answers: [:])
        let cases = [
            EvalCase(id: "x", prompt: "p", expected: "e"),
            EvalCase(id: "x", prompt: "q", expected: "f")
        ]
        do {
            _ = try await Evaluator().evaluate(model: stub, cases: cases)
            XCTFail("expected duplicateCaseID")
        } catch let error as EvalError {
            XCTAssertEqual(error, .duplicateCaseID("x"))
        } catch { XCTFail("unexpected error \(error)") }
    }

    func testRegressionGateFlagsDropsBeyondTolerance() {
        func report(f1: Double, exact: Double) -> EvalReport {
            EvalReport(modelName: "m", caseCount: 10, exactMatchRate: exact,
                       meanTokenF1: f1, latencyP50Milliseconds: 1,
                       latencyP95Milliseconds: 2, results: [], meanTokenF1ByTag: [:])
        }
        let gate = RegressionGate(maxTokenF1Drop: 0.02, maxExactMatchDrop: 0.02)
        XCTAssertTrue(gate.failures(baseline: report(f1: 0.90, exact: 0.80),
                                    candidate: report(f1: 0.89, exact: 0.79)).isEmpty)
        XCTAssertEqual(gate.failures(baseline: report(f1: 0.90, exact: 0.80),
                                     candidate: report(f1: 0.80, exact: 0.70)).count, 2)
    }

    func testReportRoundTripsThroughJSON() async throws {
        let stub = StubModel(answers: [:])
        let report = try await Evaluator().evaluate(model: stub, cases: makeCases())
        let data = try JSONEncoder().encode(report)
        XCTAssertEqual(try JSONDecoder().decode(EvalReport.self, from: data), report)
    }
}
