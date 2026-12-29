import Foundation

public struct ExecutableFile: Equatable {
    public let path: String
    let device: dev_t
    let inode: ino_t
    let changedAtSeconds: Int
    let changedAtNanoseconds: Int

    public init?(atResolvedPath path: String) {
        var status = stat()
        guard stat(path, &status) == 0, status.st_mode & S_IFMT == S_IFREG, access(path, X_OK) == 0 else { return nil }
        self.path = path
        device = status.st_dev
        inode = status.st_ino
        changedAtSeconds = status.st_ctimespec.tv_sec
        changedAtNanoseconds = status.st_ctimespec.tv_nsec
    }

    public init?(forCommand name: String, searchPath: String) {
        let candidates = name.contains("/") ? [name] : searchPath.split(separator: ":").map { "\($0)/\(name)" }
        let found = candidates.lazy
            .map { URL(fileURLWithPath: $0).resolvingSymlinksInPath().path }
            .compactMap(ExecutableFile.init(atResolvedPath:))
            .first
        guard let found else { return nil }
        self = found
    }

    public var isUnchangedOnDisk: Bool { ExecutableFile(atResolvedPath: path) == self }
}
