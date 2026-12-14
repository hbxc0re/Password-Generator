import Foundation

public enum PasswordStrengthTier: String, Sendable, CaseIterable {
    case weak = "Weak"
    case fair = "Fair"
    case good = "Good"
    case strong = "Strong"
    case veryStrong = "Very Strong"
}

public struct PasswordStrength: Equatable, Sendable {
    public let entropyBits: Double
    public let tier: PasswordStrengthTier

    public init(entropyBits: Double) {
        self.entropyBits = entropyBits
        switch entropyBits {
        case ..<40:
            self.tier = .weak
        case 40..<60:
            self.tier = .fair
        case 60..<80:
            self.tier = .good
        case 80..<110:
            self.tier = .strong
        default:
            self.tier = .veryStrong
        }
    }
}

public enum PasswordPreset: String, CaseIterable, Identifiable, Sendable {
    case strong = "Strong"
    case alphanumeric = "No Symbols"
    case unique = "Unique"
    case maximum = "Maximum"
    case pin = "PIN (6)"

    public var id: String { rawValue }

    public var options: PasswordOptions {
        switch self {
        case .strong:
            return PasswordOptions(
                length: 20,
                numDigits: 4,
                numSymbols: 4,
                includeUppercase: true,
                allowRepeat: true,
                excludeAmbiguous: false,
                customSymbols: ""
            )
        case .alphanumeric:
            return PasswordOptions(
                length: 16,
                numDigits: 4,
                numSymbols: 0,
                includeUppercase: true,
                allowRepeat: true,
                excludeAmbiguous: false,
                customSymbols: ""
            )
        case .unique:
            return PasswordOptions(
                length: 16,
                numDigits: 3,
                numSymbols: 3,
                includeUppercase: true,
                allowRepeat: false,
                excludeAmbiguous: true,
                customSymbols: ""
            )
        case .maximum:
            return PasswordOptions(
                length: 64,
                numDigits: 12,
                numSymbols: 12,
                includeUppercase: true,
                allowRepeat: true,
                excludeAmbiguous: false,
                customSymbols: ""
            )
        case .pin:
            return PasswordOptions(
                length: 6,
                numDigits: 6,
                numSymbols: 0,
                includeUppercase: false,
                allowRepeat: true,
                excludeAmbiguous: false,
                customSymbols: ""
            )
        }
    }
}

public struct PasswordOptions: Codable, Equatable, Sendable {
    public static let minLength = 4
    public static let maxLength = 128

    public static let defaultLowerLetters = "abcdefghijklmnopqrstuvwxyz"
    public static let defaultUpperLetters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    public static let defaultDigits = "0123456789"
    public static let defaultSymbols = "~!@#$%^&*()_+`-={}|[]\\:\"<>?,./"
    public static let ambiguousCharacters: Set<Character> = ["0", "O", "o", "1", "l", "I"]

    public var length: Int
    public var numDigits: Int
    public var numSymbols: Int
    public var includeUppercase: Bool
    public var allowRepeat: Bool
    public var excludeAmbiguous: Bool
    public var customSymbols: String

    public init(
        length: Int = 20,
        numDigits: Int = 4,
        numSymbols: Int = 4,
        includeUppercase: Bool = true,
        allowRepeat: Bool = true,
        excludeAmbiguous: Bool = false,
        customSymbols: String = ""
    ) {
        self.length = max(Self.minLength, min(Self.maxLength, length))
        self.numDigits = max(0, numDigits)
        self.numSymbols = max(0, numSymbols)
        self.includeUppercase = includeUppercase
        self.allowRepeat = allowRepeat
        self.excludeAmbiguous = excludeAmbiguous
        self.customSymbols = customSymbols
        normalizeCounts()
    }

    public mutating func normalizeCounts() {
        length = max(Self.minLength, min(Self.maxLength, length))
        numDigits = max(0, min(length, numDigits))
        numSymbols = max(0, min(length - numDigits, numSymbols))
    }

    public var numLetters: Int {
        max(0, length - numDigits - numSymbols)
    }

    public var effectiveLowerLetters: String {
        filterAmbiguous(Self.defaultLowerLetters)
    }

    public var effectiveUpperLetters: String {
        filterAmbiguous(Self.defaultUpperLetters)
    }

    public var effectiveDigits: String {
        filterAmbiguous(Self.defaultDigits)
    }

    public var effectiveSymbols: String {
        let base = customSymbols.isEmpty ? Self.defaultSymbols : customSymbols
        return filterAmbiguous(base)
    }

    private func filterAmbiguous(_ source: String) -> String {
        guard excludeAmbiguous else { return source }
        return String(source.filter { !Self.ambiguousCharacters.contains($0) })
    }

    public var estimatedStrength: PasswordStrength {
        var poolSize = 0
        if numLetters > 0 {
            poolSize += effectiveLowerLetters.count
            if includeUppercase {
                poolSize += effectiveUpperLetters.count
            }
        }
        if numDigits > 0 {
            poolSize += effectiveDigits.count
        }
        if numSymbols > 0 {
            poolSize += effectiveSymbols.count
        }
        guard poolSize > 1, length > 0 else {
            return PasswordStrength(entropyBits: 0)
        }
        let bits = Double(length) * log2(Double(poolSize))
        return PasswordStrength(entropyBits: bits)
    }
}
