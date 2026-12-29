import Foundation

struct BinaryResult {
    let standardOutput: String
    let standardError: String
    let exitCode: Int32
}

enum BuiltBinary {
    static let file = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("build/safeKey.app/Contents/MacOS/safeKey")

    static func run(_ arguments: [String]) throws -> BinaryResult {
        let process = Process()
        process.executableURL = file
        process.arguments = arguments
        let standardOutput = Pipe()
        let standardError = Pipe()
        process.standardOutput = standardOutput
        process.standardError = standardError
        try process.run()
        process.waitUntilExit()
        func text(_ pipe: Pipe) -> String {
            String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        }
        return BinaryResult(standardOutput: text(standardOutput), standardError: text(standardError), exitCode: process.terminationStatus)
    }

    static func temporaryEnvFile(_ text: String) throws -> String {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".env")
        try text.write(to: file, atomically: true, encoding: .utf8)
        return file.path
    }
}
