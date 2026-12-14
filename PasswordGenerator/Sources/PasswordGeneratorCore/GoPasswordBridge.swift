import CGoPassword
import Foundation

public enum PasswordGeneratorError: LocalizedError, Equatable, Sendable {
    case generationFailed(String)
    case invalidBridgeResponse

    public var errorDescription: String? {
        switch self {
        case .generationFailed(let message):
            return message
        case .invalidBridgeResponse:
            return "Unable to decode response from go-password library."
        }
    }
}

public struct PasswordLibraryDefaults: Codable, Equatable, Sendable {
    public let lowerLetters: String
    public let upperLetters: String
    public let digits: String
    public let symbols: String
}

private struct GoGenerateResponse: Decodable {
    let password: String?
    let error: String?
}

public protocol PasswordGenerating: Sendable {
    func generate(options: PasswordOptions) throws -> String
    func libraryDefaults() throws -> PasswordLibraryDefaults
}

public struct GoPasswordBridge: PasswordGenerating, Sendable {
    public init() {}

    public func generate(options: PasswordOptions) throws -> String {
        let lower = options.excludeAmbiguous ? options.effectiveLowerLetters : ""
        let upper = options.excludeAmbiguous ? options.effectiveUpperLetters : ""
        let digits = options.excludeAmbiguous ? options.effectiveDigits : ""
        let symbols = (options.excludeAmbiguous || !options.customSymbols.isEmpty) ? options.effectiveSymbols : ""

        if options.numSymbols > 0 && !options.customSymbols.isEmpty && symbols.isEmpty {
            throw PasswordGeneratorError.generationFailed("Custom symbol set contains no usable characters.")
        }

        let rawPtr: UnsafeMutablePointer<CChar>? = lower.withCString { lowerPtr in
            upper.withCString { upperPtr in
                digits.withCString { digitsPtr in
                    symbols.withCString { symbolsPtr in
                        GoPasswordGenerate(
                            Int32(options.length),
                            Int32(options.numDigits),
                            Int32(options.numSymbols),
                            options.includeUppercase ? 0 : 1,
                            options.allowRepeat ? 1 : 0,
                            UnsafeMutablePointer(mutating: lowerPtr),
                            UnsafeMutablePointer(mutating: upperPtr),
                            UnsafeMutablePointer(mutating: digitsPtr),
                            UnsafeMutablePointer(mutating: symbolsPtr)
                        )
                    }
                }
            }
        }

        guard let rawPtr else {
            throw PasswordGeneratorError.invalidBridgeResponse
        }
        defer { GoPasswordFree(rawPtr) }

        let jsonString = String(cString: rawPtr)
        guard let data = jsonString.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(GoGenerateResponse.self, from: data) else {
            throw PasswordGeneratorError.invalidBridgeResponse
        }

        if let error = decoded.error, !error.isEmpty {
            throw PasswordGeneratorError.generationFailed(error)
        }

        guard let password = decoded.password else {
            throw PasswordGeneratorError.invalidBridgeResponse
        }
        return password
    }

    public func libraryDefaults() throws -> PasswordLibraryDefaults {
        guard let rawPtr = CGoPassword.GoPasswordDefaults() else {
            throw PasswordGeneratorError.invalidBridgeResponse
        }
        defer { GoPasswordFree(rawPtr) }

        let jsonString = String(cString: rawPtr)
        guard let data = jsonString.data(using: .utf8),
              let defaults = try? JSONDecoder().decode(PasswordLibraryDefaults.self, from: data) else {
            throw PasswordGeneratorError.invalidBridgeResponse
        }
        return defaults
    }
}
