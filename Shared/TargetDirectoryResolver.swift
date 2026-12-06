import Foundation

enum MenuContextKind {
    case containerOrToolbar
    case items
}

/// Resolves the destination folder for Finder Sync container, item, and toolbar menu invocations.
struct TargetDirectoryResolver {
    static func defaultIsNonPackageDirectory(_ url: URL) -> Bool {
        let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
        return values?.isDirectory == true && values?.isPackage != true
    }

    static func resolve(
        context: MenuContextKind,
        targetedURL: URL?,
        selectedURLs: [URL]?,
        isNonPackageDirectory: (URL) -> Bool = defaultIsNonPackageDirectory
    ) -> URL? {
        func containingDirectory(for url: URL) -> URL {
            if isNonPackageDirectory(url) {
                return url
            }
            return url.deletingLastPathComponent()
        }

        switch context {
        case .containerOrToolbar:
            // Ignore selectedURLs on background/toolbar clicks so a highlighted Desktop folder never steals the target.
            return targetedURL.map(containingDirectory)

        case .items:
            if let selectedURLs, !selectedURLs.isEmpty {
                if selectedURLs.count == 1 {
                    return containingDirectory(for: selectedURLs[0])
                }
                return selectedURLs[0].deletingLastPathComponent()
            }
            return targetedURL.map(containingDirectory)
        }
    }
}
