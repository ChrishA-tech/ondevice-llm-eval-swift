import Foundation

#if canImport(CoreML)
import CoreML

/// Adapter boundary for a compiled CoreML text model (.mlmodelc) bundled with
/// an app. The caller supplies the feature mapping for their model, because
/// input and output feature names are model-specific. No model weights are
/// bundled in this repository, so this type is compile-checked on Apple
/// platforms in CI but is not exercised against a real model here.
public struct CoreMLTextModel: OnDeviceModel {
    public let name: String
    private let model: MLModel
    private let makeFeatures: @Sendable (String) throws -> MLFeatureProvider
    private let readText: @Sendable (MLFeatureProvider) throws -> String

    public init(
        name: String,
        compiledModelURL: URL,
        makeFeatures: @escaping @Sendable (String) throws -> MLFeatureProvider,
        readText: @escaping @Sendable (MLFeatureProvider) throws -> String
    ) throws {
        self.name = name
        self.model = try MLModel(contentsOf: compiledModelURL)
        self.makeFeatures = makeFeatures
        self.readText = readText
    }

    public func respond(to prompt: String) async throws -> ModelResponse {
        let start = Date()
        let features = try makeFeatures(prompt)
        let prediction = try model.prediction(from: features)
        return ModelResponse(
            text: try readText(prediction),
            latencyMilliseconds: Date().timeIntervalSince(start) * 1000
        )
    }
}
#endif
