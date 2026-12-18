# On-Device LLM Eval (Swift)

A small, dependency-free Swift package for evaluating on-device language
models the way production teams need to: labelled cases, deterministic
scoring, latency percentiles, sliced error analysis by tag, and a regression
gate against a stored baseline.

## Why

Shipping an on-device model means every model or prompt change needs a
repeatable quality check that runs in CI, not a manual spot check. This
package is that check: swap the model behind one protocol, keep the cases
and scoring fixed, and fail the build when quality drops beyond tolerance.

## Design

- `OnDeviceModel` protocol - anything that answers a prompt on device:
  a CoreML model, a Foundation Models session, or a test stub.
- `CoreMLTextModel` - adapter boundary for a compiled `.mlmodelc` bundled
  with an app (Apple platforms only, `#if canImport(CoreML)`). Feature
  mapping is injected because input and output feature names are
  model-specific.
- `Evaluator` - runs labelled `EvalCase`s, rejects empty or duplicate-ID
  case sets, and returns an `EvalReport` (Codable JSON).
- `Metrics` - normalised exact match, multiset token F1 (repeating a token
  cannot inflate the score), nearest-rank latency percentiles.
- `RegressionGate` - fails when mean token F1 or exact-match rate drops
  more than a configured tolerance versus a baseline report.
- Sliced results - mean token F1 per tag, so a regression in one category
  (for example refusals) is visible instead of hidden in the average.

## Run

```bash
swift test
swift run ondevice-llm-eval
```

The demo runs three example cases against a deterministic stub and prints
the JSON report. Example cases also live in `Examples/cases.json`.

## Honest scope

- No model weights are bundled and no Apple device was used. The CoreML
  adapter is compile-checked on macOS in CI; it has not been exercised
  against a real CoreML LLM in this repository.
- The stub is a fixed answer table with an explicit refusal for unknown
  prompts. It verifies the harness end to end; it is not a language model
  and its scores say nothing about any real model.
- Token F1 and exact match suit extractive and short-answer evaluation.
  Open-ended generation needs additional judging, which is out of scope here.

## CI

GitHub Actions runs `swift build`, `swift test` and the demo on
`macos-latest` (where the CoreML adapter compiles) and `ubuntu-latest`
(where it is compiled out), so the harness stays portable.

## Licence

MIT. See `LICENSE`.
