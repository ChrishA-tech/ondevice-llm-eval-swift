import Foundation

public enum Metrics {
    /// Lowercase, strip punctuation, collapse whitespace. Deterministic on every platform.
    public static func normalise(_ text: String) -> String {
        let lowered = text.lowercased()
        let kept = lowered.unicodeScalars.map { scalar -> Character in
            CharacterSet.alphanumerics.contains(scalar) || CharacterSet.whitespaces.contains(scalar)
                ? Character(scalar) : " "
        }
        return String(kept).split(separator: " ").joined(separator: " ")
    }

    public static func tokens(_ text: String) -> [String] {
        normalise(text).split(separator: " ").map(String.init)
    }

    public static func exactMatch(expected: String, actual: String) -> Bool {
        normalise(expected) == normalise(actual)
    }

    /// Multiset token F1, the standard extractive-QA style overlap score.
    public static func tokenF1(expected: String, actual: String) -> Double {
        let expectedTokens = tokens(expected)
        let actualTokens = tokens(actual)
        if expectedTokens.isEmpty && actualTokens.isEmpty { return 1 }
        if expectedTokens.isEmpty || actualTokens.isEmpty { return 0 }
        var counts: [String: Int] = [:]
        for token in expectedTokens { counts[token, default: 0] += 1 }
        var overlap = 0
        for token in actualTokens {
            if let remaining = counts[token], remaining > 0 {
                overlap += 1
                counts[token] = remaining - 1
            }
        }
        if overlap == 0 { return 0 }
        let precision = Double(overlap) / Double(actualTokens.count)
        let recall = Double(overlap) / Double(expectedTokens.count)
        return 2 * precision * recall / (precision + recall)
    }

    /// Nearest-rank percentile. Returns 0 for an empty sample.
    public static func percentile(_ values: [Double], _ p: Double) -> Double {
        guard !values.isEmpty else { return 0 }
        let sorted = values.sorted()
        let rank = Int(ceil(p / 100.0 * Double(sorted.count)))
        return sorted[min(max(rank, 1), sorted.count) - 1]
    }
}
