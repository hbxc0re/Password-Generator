import Foundation

public struct PasswordHistoryItem: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let password: String
    public let createdAt: Date
    public var label: String
    public var isPinned: Bool
    public let options: PasswordOptions
    public let entropyBits: Double

    public init(
        id: UUID = UUID(),
        password: String,
        createdAt: Date = Date(),
        label: String = "",
        isPinned: Bool = false,
        options: PasswordOptions,
        entropyBits: Double? = nil
    ) {
        self.id = id
        self.password = password
        self.createdAt = createdAt
        self.label = label
        self.isPinned = isPinned
        self.options = options
        self.entropyBits = entropyBits ?? options.estimatedStrength.entropyBits
    }

    public var strength: PasswordStrength {
        PasswordStrength(entropyBits: entropyBits)
    }
}
