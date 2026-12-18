// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "OnDeviceLLMEval",
    platforms: [.macOS(.v13), .iOS(.v16)],
    products: [
        .library(name: "OnDeviceLLMEval", targets: ["OnDeviceLLMEval"]),
        .executable(name: "ondevice-llm-eval", targets: ["OnDeviceLLMEvalCLI"])
    ],
    targets: [
        .target(name: "OnDeviceLLMEval"),
        .executableTarget(name: "OnDeviceLLMEvalCLI", dependencies: ["OnDeviceLLMEval"]),
        .testTarget(name: "OnDeviceLLMEvalTests", dependencies: ["OnDeviceLLMEval"])
    ]
)
