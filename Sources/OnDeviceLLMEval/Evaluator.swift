import Foundation

public enum EvalError: Error, Equatable {
    case emptyCaseSet
    case duplicateCaseID(String)
}

public struct Evaluator: Sendable {
    public init() {}

    public func evaluate(model: any OnDeviceModel, cases: [EvalCase]) async throws -> EvalReport {
        guard !cases.isEmpty else { throw EvalError.emptyCaseSet }
        var seen = Set<String>()
        for evalCase in cases {
            guard seen.insert(evalCase.id).inserted else {
                throw EvalError.duplicateCaseID(evalCase.id)
            }
        }
        var results: [CaseResult] = []
        results.reserveCapacity(cases.count)
        for evalCase in cases {
            let response = try await model.respond(to: evalCase.prompt)
            results.append(CaseResult(
                id: evalCase.id,
                exactMatch: Metrics.exactMatch(expected: evalCase.expected, actual: response.text),
                tokenF1: Metrics.tokenF1(expected: evalCase.expected, actual: response.text),
                latencyMilliseconds: response.latencyMilliseconds,
                tags: evalCase.tags
            ))
        }
        var tagTotals: [String: (sum: Double, count: Int)] = [:]
        for result in results {
            for tag in result.tags {
                var entry = tagTotals[tag] ?? (0, 0)
                entry.sum += result.tokenF1
                entry.count += 1
                tagTotals[tag] = entry
            }
        }
        let latencies = results.map(\.latencyMilliseconds)
        return EvalReport(
            modelName: model.name,
            caseCount: results.count,
            exactMatchRate: Double(results.filter(\.exactMatch).count) / Double(results.count),
            meanTokenF1: results.map(\.tokenF1).reduce(0, +) / Double(results.count),
            latencyP50Milliseconds: Metrics.percentile(latencies, 50),
            latencyP95Milliseconds: Metrics.percentile(latencies, 95),
            results: results,
            meanTokenF1ByTag: tagTotals.mapValues { $0.sum / Double($0.count) }
        )
    }
}

/// Regression gate: a candidate report must not drop mean token F1 or exact-match
/// rate by more than the allowed tolerance versus a stored baseline.
public struct RegressionGate: Sendable {
    public let maxTokenF1Drop: Double
    public let maxExactMatchDrop: Double
    public init(maxTokenF1Drop: Double = 0.02, maxExactMatchDrop: Double = 0.02) {
        self.maxTokenF1Drop = maxTokenF1Drop
        self.maxExactMatchDrop = maxExactMatchDrop
    }

    public func failures(baseline: EvalReport, candidate: EvalReport) -> [String] {
        var failures: [String] = []
        if candidate.meanTokenF1 < baseline.meanTokenF1 - maxTokenF1Drop {
            failures.append(
                "meanTokenF1 dropped from \(baseline.meanTokenF1) to \(candidate.meanTokenF1)"
            )
        }
        if candidate.exactMatchRate < baseline.exactMatchRate - maxExactMatchDrop {
            failures.append(
                "exactMatchRate dropped from \(baseline.exactMatchRate) to \(candidate.exactMatchRate)"
            )
        }
        return failures
    }
}
