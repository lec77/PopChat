import AppKit
import Combine

/// The chat's text size, stepped with ⌘+ / ⌘− and reset with ⌘0 (handled in
/// `FloatingPanel.performKeyEquivalent`). Scales what you READ and TYPE — the
/// transcript, its code/tables/math, and the composer — and deliberately not
/// the chrome (header, buttons, Settings), whose fixed sizes the panel layout
/// is built around.
///
/// Stored in UserDefaults under `key`. Views that draw scaled text observe
/// `TextScaleModel.shared` so a step re-renders them — an `@AppStorage` was
/// tried first and did NOT redraw the transcript, whose rows are `.equatable()`
/// (--smoke-textscale-ui caught it). The render caches fold `current` into
/// their keys (see `MarkdownRenderer.appearanceKey`).
enum TextScale {
    static let key = "textScale"
    static let steps: [Double] = [0.8, 0.9, 1.0, 1.1, 1.25, 1.4, 1.6]
    static let defaultValue = 1.0

    static var current: Double {
        let stored = UserDefaults.standard.double(forKey: key)
        return stored > 0 ? clamp(stored) : defaultValue
    }

    /// A base point size at the current scale.
    static func size(_ base: CGFloat) -> CGFloat { (base * current).rounded(toPlaces: 1) }

    @discardableResult static func increase() -> Double { set(steps.first { $0 > current + 0.001 } ?? steps.last!) }
    @discardableResult static func decrease() -> Double { set(steps.last { $0 < current - 0.001 } ?? steps.first!) }
    @discardableResult static func reset() -> Double { set(defaultValue) }

    private static func set(_ value: Double) -> Double {
        UserDefaults.standard.set(value, forKey: key)
        TextScaleModel.shared.value = value
        return value
    }

    private static func clamp(_ value: Double) -> Double {
        min(max(value, steps.first!), steps.last!)
    }
}

private extension CGFloat {
    func rounded(toPlaces places: Int) -> CGFloat {
        let factor = pow(10, CGFloat(places))
        return (self * factor).rounded() / factor
    }
}

/// The observable face of `TextScale`, for SwiftUI views that bake the size into
/// what they draw.
final class TextScaleModel: ObservableObject {
    static let shared = TextScaleModel()
    @Published fileprivate(set) var value = TextScale.current
}
