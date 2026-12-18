import Foundation
import OnDeviceLLMEval

// Demo entry point: runs the bundled example cases against the deterministic
// stub and prints a JSON report. Swap StubModel for CoreMLTextModel in an app
// target to evaluate a real on-device model with the same harness.
let cases = [
    EvalCase(id: "capital-france", prompt: "What is the capital of France?",
             expected: "Paris", tags: ["geography"]),
    EvalCase(id: "capital-japan", prompt: "What is the capital of Japan?",
             expected: "Tokyo", tags: ["geography"]),
    EvalCase(id: "unknown", prompt: "What is the airspeed of a swallow?",
             expected: "I do not know.", tags: ["refusal"])
]
let stub = StubModel(answers: [
    Metrics.normalise("What is the capital of France?"): "Paris",
    Metrics.normalise("What is the capital of Japan?"): "Tokyo"
])

let semaphore = DispatchSemaphore(value: 0)
Task {
    do {
        let report = try await Evaluator().evaluate(model: stub, cases: cases)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        print(String(decoding: try encoder.encode(report), as: UTF8.self))
    } catch {
        FileHandle.standardError.write(Data("evaluation failed: \(error)\n".utf8))
        exit(1)
    }
    semaphore.signal()
}
semaphore.wait()
