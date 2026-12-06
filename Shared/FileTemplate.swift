import Foundation

/// Supported file templates exposed in the Finder right-click submenu.
struct FileTemplate: Equatable, Identifiable {
    let id: String
    let fileExtension: String
    let titleKey: String
    let symbolName: String
    let initialContents: String

    var localizedTitle: String {
        L10n.tr(titleKey)
    }

    static let all: [FileTemplate] = [
        FileTemplate(
            id: "txt",
            fileExtension: "txt",
            titleKey: "template.txt",
            symbolName: "doc.text",
            initialContents: ""
        ),
        FileTemplate(
            id: "md",
            fileExtension: "md",
            titleKey: "template.md",
            symbolName: "doc.richtext",
            initialContents: ""
        ),
        FileTemplate(
            id: "json",
            fileExtension: "json",
            titleKey: "template.json",
            symbolName: "curlybraces",
            initialContents: "{\n  \n}\n"
        ),
        FileTemplate(
            id: "csv",
            fileExtension: "csv",
            titleKey: "template.csv",
            symbolName: "tablecells",
            initialContents: ""
        ),
        FileTemplate(
            id: "html",
            fileExtension: "html",
            titleKey: "template.html",
            symbolName: "globe",
            initialContents: """
            <!DOCTYPE html>
            <html lang="en">
            <head>
              <meta charset="UTF-8">
              <meta name="viewport" content="width=device-width, initial-scale=1.0">
              <title>Document</title>
            </head>
            <body>

            </body>
            </html>
            """
        ),
        FileTemplate(
            id: "py",
            fileExtension: "py",
            titleKey: "template.py",
            symbolName: "chevron.left.forwardslash.chevron.right",
            initialContents: ""
        ),
        FileTemplate(
            id: "js",
            fileExtension: "js",
            titleKey: "template.js",
            symbolName: "curlybraces.square",
            initialContents: ""
        ),
        FileTemplate(
            id: "sh",
            fileExtension: "sh",
            titleKey: "template.sh",
            symbolName: "terminal",
            initialContents: "#!/usr/bin/env bash\n\n"
        )
    ]

    static func find(id: String) -> FileTemplate? {
        all.first { $0.id == id }
    }
}
