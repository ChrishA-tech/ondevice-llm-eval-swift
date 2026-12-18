import Foundation

/// One labelled evaluation case. `expected` is the reference answer used for scoring.
public struct EvalCase: Codable, Equatable, Sendable {
    public let id: String
    public let prompt: String
    public let expected: String
    public let tags: [String]
    public init(id: String, prompt: String, expected: String, tags: [String] = []) {
        self.id = id; self.prompt = prompt; self.expected = expected; self.tags = tags
    }
}

public struct ModelResponse: Equatable, Sendable {
    public let text: String
    public let latencyMilliseconds: Double
    public init(text: String, latencyMilliseconds: Double) {
        self.text = text; self.latencyMilliseconds = latencyMilliseconds
    }
}

/// Anything that can answer a prompt on device: a CoreML model, a Foundation
/// Models session, or a deterministic stub used in tests and CI.
public protocol OnDeviceModel: Sendable {
    var name: String { get }
    func respond(to prompt: String) async throws -> ModelResponse
}

public struct CaseResult: Codable, Equatable, Sendable {
    public let id: String
    public let exactMatch: Bool
    public let tokenF1: Double
    public let latencyMilliseconds: Double
    public let tags: [String]
}

public struct EvalReport: Codable, Equatable, Sendable {
    public let modelName: String
    public let caseCount: Int
    public let exactMatchRate: Double
    public let meanTokenF1: Double
    public let latencyP50Milliseconds: Double
    public let latencyP95Milliseconds: Double
    public let results: [CaseResult]
    /// Mean token F1 per tag, for sliced error analysis instead of one headline number.
    public let meanTokenF1ByTag: [String: Double]
}
