import Foundation

/// IPC payload passed from the sandboxed Finder Sync extension to the host app via custom URL scheme.
enum NewFileAction: Equatable {
    case createTemplate(directoryPath: String, templateID: String, silent: Bool)
    case customPrompt(directoryPath: String)

    static let urlScheme = "rightclicknewfile"

    private enum Host {
        static let create = "create"
        static let custom = "custom"
    }

    private enum QueryKey {
        static let directory = "dir"
        static let template = "template"
        static let silent = "silent"
    }

    func makeURL() -> URL? {
        var components = URLComponents()
        components.scheme = Self.urlScheme

        switch self {
        case let .createTemplate(directoryPath, templateID, silent):
            components.host = Host.create
            var items = [
                URLQueryItem(name: QueryKey.directory, value: directoryPath),
                URLQueryItem(name: QueryKey.template, value: templateID)
            ]
            if silent {
                items.append(URLQueryItem(name: QueryKey.silent, value: "1"))
            }
            components.queryItems = items

        case let .customPrompt(directoryPath):
            components.host = Host.custom
            components.queryItems = [
                URLQueryItem(name: QueryKey.directory, value: directoryPath)
            ]
        }

        return components.url
    }

    static func parse(from url: URL) -> NewFileAction? {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme?.lowercased() == urlScheme,
              let host = components.host?.lowercased()
        else {
            return nil
        }

        let queryItems = components.queryItems ?? []
        func value(for name: String) -> String? {
            queryItems.first(where: { $0.name == name })?.value
        }

        guard let directoryPath = value(for: QueryKey.directory), !directoryPath.isEmpty else {
            return nil
        }

        switch host {
        case Host.create:
            guard let templateID = value(for: QueryKey.template), !templateID.isEmpty else {
                return nil
            }
            let silentValue = value(for: QueryKey.silent)
            let isSilent = silentValue == "1" || silentValue?.lowercased() == "true"
            return .createTemplate(directoryPath: directoryPath, templateID: templateID, silent: isSilent)

        case Host.custom:
            return .customPrompt(directoryPath: directoryPath)

        default:
            return nil
        }
    }
}
