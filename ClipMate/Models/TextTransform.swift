import Foundation

/// A quick change that can be made to a text clip as it is copied back, offered in
/// the row's right-click ▸ *Copy As* menu.
///
/// Foundation only, with no AppKit or SwiftUI, so `Tests/run.sh` can compile and
/// check it without building the app.
enum TextTransform: String, CaseIterable, Identifiable {
    case cleanLink
    case trimmed
    case singleLine
    case uppercase
    case lowercase
    case titleCase

    var id: String { rawValue }

    var label: String {
        switch self {
        case .cleanLink: "Link Without Tracking"
        case .trimmed: "Trimmed Text"
        case .singleLine: "Single Line"
        case .uppercase: "UPPERCASE"
        case .lowercase: "lowercase"
        case .titleCase: "Title Case"
        }
    }

    /// The transforms that would actually change `text`, so the menu never offers
    /// an entry that does nothing.
    static func available(for text: String) -> [TextTransform] {
        allCases.filter { $0.apply(to: text) != text }
    }

    func apply(to text: String) -> String {
        switch self {
        case .cleanLink:
            return Self.removingTracking(from: text)
        case .trimmed:
            return text.trimmingCharacters(in: .whitespacesAndNewlines)
        case .singleLine:
            return text
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .joined(separator: " ")
        case .uppercase:
            return text.uppercased()
        case .lowercase:
            return text.lowercased()
        case .titleCase:
            return text.capitalized
        }
    }

    // MARK: - Links

    /// Query parameters that only identify a campaign or a click. Kept short on
    /// purpose: a generic name such as `ref` or `id` can be part of the page's
    /// real address, and removing it would break the link.
    private static let trackingParameters: Set<String> = [
        "fbclid", "gclid", "dclid", "gbraid", "wbraid", "msclkid", "yclid",
        "ttclid", "twclid", "igshid", "igsh", "mc_cid", "mc_eid", "_hsenc", "_hsmi"
    ]

    private static func isTracking(_ name: String) -> Bool {
        let name = name.lowercased()
        return name.hasPrefix("utm_") || trackingParameters.contains(name)
    }

    /// Returns `text` unchanged unless the whole clip is one web link that carries
    /// tracking parameters.
    private static func removingTracking(from text: String) -> String {
        let link = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard link.rangeOfCharacter(from: .whitespacesAndNewlines) == nil,
              var components = URLComponents(string: link),
              let scheme = components.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              // The percent-encoded form keeps the remaining values exactly as they were.
              let items = components.percentEncodedQueryItems else { return text }

        let kept = items.filter { !isTracking($0.name.removingPercentEncoding ?? $0.name) }
        guard kept.count < items.count else { return text }

        components.percentEncodedQueryItems = kept.isEmpty ? nil : kept
        return components.string ?? text
    }
}
