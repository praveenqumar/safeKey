import Foundation
import SafeKeySecurity
import Testing

func temporaryExecutable(_ text: String) throws -> String {
    let file = FileManager.default.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent(UUID().uuidString)
    try text.write(to: file, atomically: false, encoding: .utf8)
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
    return file.path
}

@Test func executableThatWasWrittenAgainIsReportedAsChanged() throws {
    let path = try temporaryExecutable("#!/bin/sh\necho approved\n")
    let recorded = try #require(ExecutableFile(atResolvedPath: path))
    #expect(recorded.isUnchangedOnDisk)
    try "#!/bin/sh\necho swapped\n".write(toFile: path, atomically: true, encoding: .utf8)
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: path)
    #expect(!recorded.isUnchangedOnDisk)
}

@Test func commandLookupResolvesSymbolicLinksAndRefusesDirectories() throws {
    let path = try temporaryExecutable("#!/bin/sh\n")
    let link = path + "-link"
    try FileManager.default.createSymbolicLink(atPath: link, withDestinationPath: path)
    #expect(ExecutableFile(forCommand: link, searchPath: "")?.path == path)
    #expect(ExecutableFile(forCommand: "/usr/bin", searchPath: "") == nil)
    #expect(ExecutableFile(forCommand: "sh", searchPath: "/nonexistent:/bin")?.path == "/bin/sh")
}
