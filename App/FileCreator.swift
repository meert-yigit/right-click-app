import Darwin
import Foundation

enum FileCreationError: LocalizedError, Equatable {
    case emptyFileName
    case invalidFileName
    case directoryNotFound(String)
    case fileAlreadyExists(String)
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .emptyFileName:
            return L10n.tr("error.empty_name")
        case .invalidFileName:
            return L10n.tr("error.invalid_name")
        case let .directoryNotFound(path):
            return L10n.tr("error.directory_not_found", path)
        case let .fileAlreadyExists(name):
            return L10n.tr("error.file_already_exists", name)
        case let .writeFailed(reason):
            return L10n.tr("error.write_failed", reason)
        }
    }
}

/// Performs atomic, collision-safe file creation inside target directories.
struct FileCreator {
    private enum ExclusiveWriteOutcome {
        case created
        case alreadyExists
    }

    static func createFromTemplate(
        _ template: FileTemplate,
        in directoryURL: URL,
        defaultStem: String = L10n.tr("default.untitled_stem")
    ) throws -> URL {
        try ensureDirectoryExists(directoryURL)

        let permissions: mode_t = (template.id == "sh") ? 0o755 : 0o644
        for attempt in 1...9999 {
            let candidateName = attempt == 1
                ? "\(defaultStem).\(template.fileExtension)"
                : "\(defaultStem) \(attempt).\(template.fileExtension)"
            let candidateURL = directoryURL.appendingPathComponent(candidateName, isDirectory: false)

            let outcome = try writeExclusiveFile(
                at: candidateURL,
                contents: template.initialContents,
                permissions: permissions
            )
            if outcome == .created {
                return candidateURL
            }
        }

        throw FileCreationError.fileAlreadyExists("\(defaultStem).\(template.fileExtension)")
    }

    static func createCustomFile(named rawName: String, in directoryURL: URL) throws -> URL {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw FileCreationError.emptyFileName
        }
        guard trimmed != ".", trimmed != "..", !trimmed.contains("/"), !trimmed.contains("\0") else {
            throw FileCreationError.invalidFileName
        }

        try ensureDirectoryExists(directoryURL)

        let targetURL = directoryURL.appendingPathComponent(trimmed, isDirectory: false)
        let outcome = try writeExclusiveFile(at: targetURL, contents: "", permissions: 0o644)
        if outcome == .alreadyExists {
            throw FileCreationError.fileAlreadyExists(trimmed)
        }
        return targetURL
    }

    // MARK: - Helpers

    private static func ensureDirectoryExists(_ directoryURL: URL) throws {
        var isDirectory: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: directoryURL.path, isDirectory: &isDirectory)
        guard exists, isDirectory.boolValue else {
            throw FileCreationError.directoryNotFound(directoryURL.path)
        }
    }

    private static func writeExclusiveFile(
        at fileURL: URL,
        contents: String,
        permissions: mode_t
    ) throws -> ExclusiveWriteOutcome {
        let fd = Darwin.open(fileURL.path, O_WRONLY | O_CREAT | O_EXCL, permissions)
        if fd < 0 {
            if errno == EEXIST {
                return .alreadyExists
            }
            throw FileCreationError.writeFailed(String(cString: strerror(errno)))
        }

        var closed = false
        defer {
            if !closed {
                Darwin.close(fd)
            }
        }

        let bytes = Array(contents.utf8)
        var offset = 0
        while offset < bytes.count {
            let written = bytes.withUnsafeBytes { buffer -> Int in
                guard let base = buffer.baseAddress else { return 0 }
                return Darwin.write(fd, base.advanced(by: offset), bytes.count - offset)
            }
            if written < 0 {
                if errno == EINTR {
                    continue
                }
                let reason = String(cString: strerror(errno))
                Darwin.close(fd)
                closed = true
                try? FileManager.default.removeItem(at: fileURL)
                throw FileCreationError.writeFailed(reason)
            }
            offset += written
        }

        if permissions == 0o755 {
            // fchmod bypasses umask so shell scripts keep executable bit reliably.
            _ = Darwin.fchmod(fd, permissions)
        }

        Darwin.close(fd)
        closed = true
        return .created
    }
}
