import Darwin
import Foundation

// Compiled together with Toolbox/Water/DayPlural.swift by
// scripts/test-apple-localization.sh. The explicit language values keep the
// check independent of the host locale.

@main
struct DayPluralProbe {
    static func main() {
        let cases: [(language: String, count: Int, expected: Bool)] = [
            ("fr", 0, true),
            ("fr", 1, true),
            ("fr", 2, false),
            ("fr", 30, false),
            ("de", 0, false),
            ("de", 1, true),
            ("de", 2, false),
            ("en", 0, false),
            ("en", 1, true),
            ("en", 2, false),
            ("es", 0, false),
            ("es", 1, true),
            ("es", 2, false),
            ("it", 0, false),
            ("it", 1, true),
            ("it", 2, false),
        ]

        var failures = 0
        for item in cases {
            let actual = dayCountIsSingular(item.count, language: item.language)
            let status = actual == item.expected ? "PASS" : "FAIL"
            print("\(status) dayCountIsSingular(\(item.count), language: \"\(item.language)\") = \(actual), expected \(item.expected)")
            if actual != item.expected { failures += 1 }
        }

        if failures > 0 {
            print("FAIL: \(failures) of \(cases.count) day plural checks failed")
            exit(1)
        }
        print("PASS: \(cases.count) day plural checks")
    }
}
