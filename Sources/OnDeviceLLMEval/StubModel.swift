import Foundation

/// Deterministic extractive stub: answers from a fixed knowledge table and
/// refuses unknown prompts. Used in tests and CI so the harness is verified
/// end to end without model weights. It is not a language model.
public struct StubModel: OnDeviceModel {
    public let name = "deterministic-stub"
    private let answers: [String: String]
    public init(answers: [String: String]) { self.answers = answers }

    public func respond(to prompt: String) async throws -> ModelResponse {
        let start = Date()
        let key = Metrics.normalise(prompt)
        let text = answers[key] ?? "I do not know."
        return ModelResponse(
            text: text,
            latencyMilliseconds: Date().timeIntervalSince(start) * 1000
        )
    }
}
