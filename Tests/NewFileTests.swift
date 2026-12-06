import Cocoa
import Foundation
import XCTest

final class NewFileTests: XCTestCase {
    private var tempDir: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("NewFileTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let tempDir, FileManager.default.fileExists(atPath: tempDir.path) {
            try FileManager.default.removeItem(at: tempDir)
        }
        try super.tearDownWithError()
    }

    func testCreateAllTemplates() throws {
        for template in FileTemplate.all {
            let created = try FileCreator.createFromTemplate(template, in: tempDir, defaultStem: "TestFile")
            XCTAssertTrue(FileManager.default.fileExists(atPath: created.path), "Missing \(template.id)")
            XCTAssertEqual(created.pathExtension, template.fileExtension)

            let contents = try String(contentsOf: created, encoding: .utf8)
            XCTAssertEqual(contents, template.initialContents)

            if template.id == "json" {
                let data = try XCTUnwrap(contents.data(using: .utf8))
                XCTAssertNoThrow(try JSONSerialization.jsonObject(with: data))
            }

            if template.id == "sh" {
                XCTAssertTrue(contents.hasPrefix("#!/usr/bin/env bash"))
                let attrs = try FileManager.default.attributesOfItem(atPath: created.path)
                let perms = (attrs[.posixPermissions] as? NSNumber)?.intValue
                XCTAssertEqual(perms, 0o755)
            }
        }
    }

    func testCollisionNumberingPreservesExistingFiles() throws {
        let template = try XCTUnwrap(FileTemplate.find(id: "txt"))

        let first = try FileCreator.createFromTemplate(template, in: tempDir, defaultStem: "Untitled")
        XCTAssertEqual(first.lastPathComponent, "Untitled.txt")
        try "keep-me".write(to: first, atomically: true, encoding: .utf8)

        let second = try FileCreator.createFromTemplate(template, in: tempDir, defaultStem: "Untitled")
        XCTAssertEqual(second.lastPathComponent, "Untitled 2.txt")

        let third = try FileCreator.createFromTemplate(template, in: tempDir, defaultStem: "Untitled")
        XCTAssertEqual(third.lastPathComponent, "Untitled 3.txt")

        XCTAssertEqual(try String(contentsOf: first, encoding: .utf8), "keep-me")
    }

    func testCollisionNumberingTurkishStem() throws {
        let template = try XCTUnwrap(FileTemplate.find(id: "md"))

        let first = try FileCreator.createFromTemplate(template, in: tempDir, defaultStem: "Adsız")
        let second = try FileCreator.createFromTemplate(template, in: tempDir, defaultStem: "Adsız")

        XCTAssertEqual(first.lastPathComponent, "Adsız.md")
        XCTAssertEqual(second.lastPathComponent, "Adsız 2.md")
    }

    func testCreateCustomFileVariantsAndValidation() throws {
        let turkish = try FileCreator.createCustomFile(named: "çalışma notları.md", in: tempDir)
        XCTAssertEqual(turkish.lastPathComponent, "çalışma notları.md")
        XCTAssertTrue(FileManager.default.fileExists(atPath: turkish.path))

        let dotfile = try FileCreator.createCustomFile(named: ".env", in: tempDir)
        XCTAssertEqual(dotfile.lastPathComponent, ".env")

        let extensionless = try FileCreator.createCustomFile(named: "Makefile", in: tempDir)
        XCTAssertEqual(extensionless.lastPathComponent, "Makefile")

        XCTAssertThrowsError(try FileCreator.createCustomFile(named: "   ", in: tempDir)) { error in
            XCTAssertEqual(error as? FileCreationError, .emptyFileName)
        }
        XCTAssertThrowsError(try FileCreator.createCustomFile(named: "a/b.txt", in: tempDir)) { error in
            XCTAssertEqual(error as? FileCreationError, .invalidFileName)
        }
        XCTAssertThrowsError(try FileCreator.createCustomFile(named: "..", in: tempDir)) { error in
            XCTAssertEqual(error as? FileCreationError, .invalidFileName)
        }
        XCTAssertThrowsError(try FileCreator.createCustomFile(named: "Makefile", in: tempDir)) { error in
            XCTAssertEqual(error as? FileCreationError, .fileAlreadyExists("Makefile"))
        }
    }

    func testActionURLRoundTrip() throws {
        let specialDir = "/Users/mert/Desktop/Özel & Klasör #1"
        let actions: [NewFileAction] = [
            .createTemplate(directoryPath: specialDir, templateID: "txt", silent: false),
            .createTemplate(directoryPath: specialDir, templateID: "json", silent: true),
            .customPrompt(directoryPath: specialDir)
        ]

        for action in actions {
            let url = try XCTUnwrap(action.makeURL())
            XCTAssertEqual(NewFileAction.parse(from: url), action)
        }

        let invalid = try XCTUnwrap(URL(string: "https://example.com/create?dir=/tmp"))
        XCTAssertNil(NewFileAction.parse(from: invalid))
    }

    func testTargetDirectoryResolver() {
        let desktop = URL(fileURLWithPath: "/Users/mert/Desktop", isDirectory: true)
        let folder = URL(fileURLWithPath: "/Users/mert/Desktop/Projects", isDirectory: true)
        let file = URL(fileURLWithPath: "/Users/mert/Desktop/notes.txt", isDirectory: false)
        let appPackage = URL(fileURLWithPath: "/Users/mert/Desktop/Demo.app", isDirectory: true)

        let fakeIsDir: (URL) -> Bool = { url in
            url == desktop || url == folder
        }

        // Background click on Desktop ignores selected folder on Desktop
        XCTAssertEqual(
            TargetDirectoryResolver.resolve(
                context: .containerOrToolbar,
                targetedURL: desktop,
                selectedURLs: [folder],
                isNonPackageDirectory: fakeIsDir
            ),
            desktop
        )

        // Right-clicking a folder item targets inside that folder
        XCTAssertEqual(
            TargetDirectoryResolver.resolve(
                context: .items,
                targetedURL: desktop,
                selectedURLs: [folder],
                isNonPackageDirectory: fakeIsDir
            ),
            folder
        )

        // Right-clicking a regular file targets its parent folder
        XCTAssertEqual(
            TargetDirectoryResolver.resolve(
                context: .items,
                targetedURL: desktop,
                selectedURLs: [file],
                isNonPackageDirectory: fakeIsDir
            ),
            desktop
        )

        // Right-clicking a .app package targets its parent folder, not inside the bundle
        XCTAssertEqual(
            TargetDirectoryResolver.resolve(
                context: .items,
                targetedURL: desktop,
                selectedURLs: [appPackage],
                isNonPackageDirectory: fakeIsDir
            ),
            desktop
        )
    }

    func testMenuIconRendererProducesWhitePixelsAfterTIFFRoundTrip() throws {
        XCTAssertNotEqual(L10n.tr("menu.add_new_file"), "menu.add_new_file")
        let bundle = Bundle(for: NewFileTests.self)
        let trPath = try XCTUnwrap(bundle.path(forResource: "tr", ofType: "lproj"))
        let enPath = try XCTUnwrap(bundle.path(forResource: "en", ofType: "lproj"))
        XCTAssertEqual(Bundle(path: trPath)?.localizedString(forKey: "menu.add_new_file", value: nil, table: nil), "Yeni Dosya Oluştur")
        XCTAssertEqual(Bundle(path: enPath)?.localizedString(forKey: "menu.add_new_file", value: nil, table: nil), "Create New File")
        let symbolNames = ["doc.badge.plus", "plus.square", "pencil"] + FileTemplate.all.map(\.symbolName)

        for name in symbolNames {
            let darkImage = try XCTUnwrap(
                MenuIconRenderer.render(symbolName: name, isDarkMode: true),
                "Missing dark icon for \(name)"
            )
            XCTAssertEqual(darkImage.size, NSSize(width: 16, height: 16))
            let darkTIFF = try XCTUnwrap(darkImage.tiffRepresentation)
            let darkDecoded = try XCTUnwrap(NSImage(data: darkTIFF))
            let darkRep = try XCTUnwrap(darkDecoded.representations.last as? NSBitmapImageRep)

            var foundWhitePixel = false
            for y in 0..<darkRep.pixelsHigh where !foundWhitePixel {
                for x in 0..<darkRep.pixelsWide {
                    if let color = darkRep.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB),
                       color.alphaComponent > 0.5 {
                        XCTAssertGreaterThanOrEqual(color.redComponent * 255.0, 250.0, "Dark icon \(name) not white")
                        XCTAssertGreaterThanOrEqual(color.greenComponent * 255.0, 250.0, "Dark icon \(name) not white")
                        XCTAssertGreaterThanOrEqual(color.blueComponent * 255.0, 250.0, "Dark icon \(name) not white")
                        foundWhitePixel = true
                        break
                    }
                }
            }
            XCTAssertTrue(foundWhitePixel, "No opaque pixels rendered for dark \(name)")

            let lightImage = try XCTUnwrap(
                MenuIconRenderer.render(symbolName: name, isDarkMode: false),
                "Missing light icon for \(name)"
            )
            let lightTIFF = try XCTUnwrap(lightImage.tiffRepresentation)
            let lightDecoded = try XCTUnwrap(NSImage(data: lightTIFF))
            let lightRep = try XCTUnwrap(lightDecoded.representations.last as? NSBitmapImageRep)

            var foundDarkPixel = false
            for y in 0..<lightRep.pixelsHigh where !foundDarkPixel {
                for x in 0..<lightRep.pixelsWide {
                    if let color = lightRep.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB),
                       color.alphaComponent > 0.5 {
                        XCTAssertLessThanOrEqual(color.redComponent * 255.0, 55.0, "Light icon \(name) not dark")
                        XCTAssertLessThanOrEqual(color.greenComponent * 255.0, 55.0, "Light icon \(name) not dark")
                        XCTAssertLessThanOrEqual(color.blueComponent * 255.0, 55.0, "Light icon \(name) not dark")
                        foundDarkPixel = true
                        break
                    }
                }
            }
            XCTAssertTrue(foundDarkPixel, "No opaque pixels rendered for light \(name)")
        }
    }
}
