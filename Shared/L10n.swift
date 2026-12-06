import Foundation

private final class BundleToken {}

/// Lightweight localization helper resolving strings from the current target bundle.
enum L10n {
    private static let resourceBundle = Bundle(for: BundleToken.self)

    static func tr(_ key: String, _ args: CVarArg...) -> String {
        let format = resourceBundle.localizedString(forKey: key, value: nil, table: nil)
        guard !args.isEmpty else {
            return format
        }
        return String(format: format, locale: .current, arguments: args)
    }
}
