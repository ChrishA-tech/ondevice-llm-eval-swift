import XCTest
@testable import OnDeviceLLMEval

final class MetricsTests: XCTestCase {
    func testNormaliseStripsCaseAndPunctuation() {
        XCTAssertEqual(Metrics.normalise("  Paris,  France! "), "paris france")
    }

    func testExactMatchIgnoresCaseAndPunctuation() {
        XCTAssertTrue(Metrics.exactMatch(expected: "Paris", actual: "paris."))
        XCTAssertFalse(Metrics.exactMatch(expected: "Paris", actual: "London"))
    }

    func testTokenF1PerfectAndZero() {
        XCTAssertEqual(Metrics.tokenF1(expected: "the cat sat", actual: "the cat sat"), 1)
        XCTAssertEqual(Metrics.tokenF1(expected: "the cat", actual: "a dog"), 0)
    }

    func testTokenF1PartialOverlap() {
        // expected 4 tokens, actual 2, overlap 2: P=1, R=0.5, F1=2/3
        XCTAssertEqual(
            Metrics.tokenF1(expected: "the quick brown fox", actual: "quick fox"),
            2.0 / 3.0, accuracy: 1e-9
        )
    }

    func testTokenF1CountsDuplicatesOnce() {
        // overlap is capped by the expected multiset, so repeating a token cannot inflate F1
        XCTAssertLessThan(Metrics.tokenF1(expected: "cat", actual: "cat cat cat"), 1)
    }

    func testPercentileNearestRank() {
        let values = (1...100).map(Double.init)
        XCTAssertEqual(Metrics.percentile(values, 50), 50)
        XCTAssertEqual(Metrics.percentile(values, 95), 95)
        XCTAssertEqual(Metrics.percentile([], 95), 0)
    }
}
