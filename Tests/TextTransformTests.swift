import Foundation

/// Plain checks for `TextTransform`. The app has no Xcode test target, so
/// `Tests/run.sh` compiles this file together with the one it checks.
@main
struct TextTransformTests {
    static var failures = 0

    static func expect(_ actual: String, _ expected: String, line: UInt = #line) {
        guard actual != expected else { return }
        failures += 1
        print("FAIL line \(line): got \(actual.debugDescription), expected \(expected.debugDescription)")
    }

    static func main() {
        let link = TextTransform.cleanLink

        // Tracking goes; everything else stays.
        expect(link.apply(to: "https://example.com/a?utm_source=x&id=7&fbclid=abc#top"),
               "https://example.com/a?id=7#top")
        expect(link.apply(to: "https://example.com/?UTM_Medium=mail"), "https://example.com/")
        expect(link.apply(to: "https://example.com/s?q=a%20b%26c&gclid=1"),
               "https://example.com/s?q=a%20b%26c")
        expect(link.apply(to: "https://example.com/?utm%5Fsource=mail&id=7"), "https://example.com/?id=7")
        expect(link.apply(to: "  https://example.com/?igsh=1\n"), "https://example.com/")

        // Anything that isn't one tracked web link is left alone.
        for text in ["https://example.com/a?id=7&ref=home", "https://example.com",
                     "see https://example.com/?utm_source=x now", "mailto:a@b.co?utm_source=x",
                     "hello", ""] {
            expect(link.apply(to: text), text)
        }

        expect(TextTransform.trimmed.apply(to: " \n hi there \t"), "hi there")
        expect(TextTransform.singleLine.apply(to: "one\r\n  two \n\nthree"), "one two three")
        expect(TextTransform.uppercase.apply(to: "Straße"), "STRASSE")
        expect(TextTransform.lowercase.apply(to: "ÀB"), "àb")
        expect(TextTransform.titleCase.apply(to: "hello world"), "Hello World")

        // The menu only lists changes that do something.
        expect(TextTransform.available(for: "hello").map(\.rawValue).joined(separator: ","),
               "uppercase,titleCase")
        expect(TextTransform.available(for: "123").map(\.rawValue).joined(separator: ","), "")

        if failures > 0 { exit(1) }
        print("All TextTransform checks passed")
    }
}
