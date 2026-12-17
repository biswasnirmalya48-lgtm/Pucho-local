import Foundation

/// Turns LaTeX-style math from the model into plain, readable text.
/// Example: `\( 3 \times 10^{56} \)` becomes `3 × 10⁵⁶`.
enum MathText {
    private static let superscripts: [Character: Character] = [
        "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴",
        "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹",
        "+": "⁺", "-": "⁻", "=": "⁼", "(": "⁽", ")": "⁾",
        "n": "ⁿ", "i": "ⁱ", "x": "ˣ"
    ]
    private static let subscripts: [Character: Character] = [
        "0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄",
        "5": "₅", "6": "₆", "7": "₇", "8": "₈", "9": "₉",
        "+": "₊", "-": "₋", "=": "₌", "(": "₍", ")": "₎"
    ]

    static func clean(_ input: String) -> String {
        guard input.contains("\\") || input.contains("$") || input.contains("^{") || input.contains("_{") else {
            return input
        }
        var s = input

        // Display math on its own lines, inline math without extra breaks.
        s = s.replacingOccurrences(of: "\\[", with: "\n")
        s = s.replacingOccurrences(of: "\\]", with: "\n")
        s = s.replacingOccurrences(of: "\\(", with: "")
        s = s.replacingOccurrences(of: "\\)", with: "")
        s = s.replacingOccurrences(of: "$$", with: "")
        s = s.replacingOccurrences(of: "$", with: "")

        s = s.replacingOccurrences(of: "\\left", with: "")
        s = s.replacingOccurrences(of: "\\right", with: "")

        // \text{hello} -> hello, \mathrm{...} -> ...
        s = replace(#"\\(?:text|mathrm|mathbf|mathit|operatorname)\{([^{}]*)\}"#, with: "$1", in: s)
        // \frac{a}{b} -> a/b
        for _ in 0..<8 {
            let next = replace(#"\\frac\{([^{}]*)\}\{([^{}]*)\}"#, with: "$1/$2", in: s)
            if next == s { break }
            s = next
        }
        // \sqrt{x} -> √(x)
        s = replace(#"\\sqrt\{([^{}]*)\}"#, with: "√($1)", in: s)

        // Powers and subscripts.
        s = replaceScripts(ref: #"\^\{([^{}]*)\}"#, map: superscripts, fallbackPrefix: "^", in: s)
        s = replaceScripts(ref: #"_\{([^{}]*)\}"#, map: subscripts, fallbackPrefix: "_", in: s)
        s = replaceScripts(ref: #"\^([0-9]+)"#, map: superscripts, fallbackPrefix: "^", in: s)
        s = replaceScripts(ref: #"\^([A-Za-z])"#, map: superscripts, fallbackPrefix: "^", in: s)

        let commands: [(String, String)] = [
            ("\\times", "×"), ("\\cdot", "·"), ("\\div", "÷"), ("\\pm", "±"),
            ("\\approx", "≈"), ("\\leq", "≤"), ("\\le", "≤"), ("\\geq", "≥"), ("\\ge", "≥"),
            ("\\neq", "≠"), ("\\ne", "≠"), ("\\infty", "∞"), ("\\pi", "π"),
            ("\\alpha", "α"), ("\\beta", "β"), ("\\gamma", "γ"), ("\\delta", "δ"),
            ("\\lambda", "λ"), ("\\mu", "μ"), ("\\sigma", "σ"), ("\\theta", "θ"),
            ("\\Delta", "Δ"), ("\\rightarrow", "→"), ("\\Rightarrow", "⇒"), ("\\to", "→"),
            ("\\%", "%"), ("\\,", " "), ("\\;", " "), ("\\!", ""), ("\\ ", " ")
        ]
        for (cmd, symbol) in commands {
            s = s.replacingOccurrences(of: cmd, with: symbol)
        }

        // Unknown commands: drop the backslash, keep the rest.
        s = replace(#"\\([A-Za-z]+)"#, with: "$1", in: s)
        s = s.replacingOccurrences(of: "\\", with: "")

        // Tidy the extra blank lines from display math.
        while s.contains("\n\n\n") {
            s = s.replacingOccurrences(of: "\n\n\n", with: "\n\n")
        }
        return s
    }

    private static func replaceScripts(
        ref pattern: String,
        map: [Character: Character],
        fallbackPrefix: String,
        in text: String
    ) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        let ns = text as NSString
        var result = text
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
        for match in matches.reversed() {
            guard match.numberOfRanges > 1 else { continue }
            let inner = ns.substring(with: match.range(at: 1))
            let converted = String(inner.map { map[$0] ?? $0 })
            let allMapped = inner.allSatisfy { map[$0] != nil }
            let replacement = allMapped && !inner.isEmpty ? converted : (fallbackPrefix == "^" ? "^(\(inner))" : "_\(inner)")
            if let r = Range(match.range, in: result) {
                result.replaceSubrange(r, with: replacement)
            }
        }
        return result
    }

    private static func replace(_ pattern: String, with template: String, in text: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        let range = NSRange(location: 0, length: (text as NSString).length)
        return regex.stringByReplacingMatches(in: text, range: range, withTemplate: template)
    }
}
