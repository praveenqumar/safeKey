import Foundation

public enum EnvFile {
    public static func entries(in text: String) -> [EnvironmentEntry] {
        text.split(whereSeparator: \.isNewline).compactMap { rawLine in
            var line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("export ") { line = String(line.dropFirst("export ".count)) }
            guard !line.hasPrefix("#"), let equalsSign = line.firstIndex(of: "=") else { return nil }
            let variable = line[..<equalsSign].trimmingCharacters(in: .whitespaces)
            var value = line[line.index(after: equalsSign)...].trimmingCharacters(in: .whitespaces)
            for quote in ["\"", "'"] where value.count >= 2 && value.hasPrefix(quote) && value.hasSuffix(quote) {
                value = String(value.dropFirst().dropLast())
            }
            return variable.isEmpty ? nil : EnvironmentEntry(variable: variable, value: value)
        }
    }
}
