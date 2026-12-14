import Foundation
import Testing
@testable import PasswordGeneratorCore

@Suite("PasswordGeneratorCore")
struct PasswordGeneratorCoreTests {
    @Test("GoPasswordBridge generates password matching constraints")
    func generateWithBridge() throws {
        let bridge = GoPasswordBridge()
        let options = PasswordOptions(
            length: 24,
            numDigits: 5,
            numSymbols: 4,
            includeUppercase: true,
            allowRepeat: true,
            excludeAmbiguous: false,
            customSymbols: ""
        )

        let password = try bridge.generate(options: options)
        #expect(password.count == 24)

        let digitCount = password.filter { PasswordOptions.defaultDigits.contains($0) }.count
        let symbolCount = password.filter { PasswordOptions.defaultSymbols.contains($0) }.count
        #expect(digitCount == 5)
        #expect(symbolCount == 4)
    }

    @Test("GoPasswordBridge respects excludeAmbiguous, noUpper, and customSymbols")
    func generateCustomOptions() throws {
        let bridge = GoPasswordBridge()
        let options = PasswordOptions(
            length: 18,
            numDigits: 4,
            numSymbols: 4,
            includeUppercase: false,
            allowRepeat: false,
            excludeAmbiguous: true,
            customSymbols: "!@#$%^&*"
        )

        let password = try bridge.generate(options: options)
        #expect(password.count == 18)
        #expect(Set(password).count == 18)

        for ch in password {
            #expect(!PasswordOptions.ambiguousCharacters.contains(ch))
            #expect(!PasswordOptions.defaultUpperLetters.contains(ch))
            if PasswordOptions.defaultSymbols.contains(ch) {
                #expect("!@#$%^&*".contains(ch))
            }
        }
    }

    @Test("GoPasswordBridge surfaces go-password validation errors")
    func generateValidationError() {
        let bridge = GoPasswordBridge()
        let invalid = PasswordOptions(
            length: 20,
            numDigits: 12,
            numSymbols: 0,
            includeUppercase: true,
            allowRepeat: false
        )

        #expect(throws: PasswordGeneratorError.self) {
            _ = try bridge.generate(options: invalid)
        }
    }

    @Test("GoPasswordBridge returns go-password defaults")
    func libraryDefaults() throws {
        let bridge = GoPasswordBridge()
        let defaults = try bridge.libraryDefaults()
        #expect(defaults.lowerLetters == PasswordOptions.defaultLowerLetters)
        #expect(defaults.upperLetters == PasswordOptions.defaultUpperLetters)
        #expect(defaults.digits == PasswordOptions.defaultDigits)
        #expect(defaults.symbols == PasswordOptions.defaultSymbols)
    }

    @MainActor
    @Test("PasswordHistoryStore persists, filters, pins, and clears history")
    func historyPersistenceAndManagement() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PasswordGenTest-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let storeURL = tempDir.appendingPathComponent("history.json")
        let store = PasswordHistoryStore(storageURL: storeURL)
        let options = PasswordPreset.strong.options

        let first = store.add(password: "Alpha1!Beta2@", label: "GitHub", options: options)
        let second = store.add(password: "Gamma3#Delta4$", label: "AWS", options: options)

        #expect(store.items.count == 2)
        #expect(store.items.first?.id == second.id)

        store.togglePin(id: first.id)
        store.updateLabel(id: second.id, label: "AWS Prod")

        let reloaded = PasswordHistoryStore(storageURL: storeURL)
        #expect(reloaded.items.count == 2)
        #expect(reloaded.filteredItems(query: "github", pinnedOnly: false).map(\.id) == [first.id])
        #expect(reloaded.filteredItems(query: "", pinnedOnly: true).map(\.id) == [first.id])
        #expect(reloaded.items.first(where: { $0.id == second.id })?.label == "AWS Prod")

        reloaded.clearHistory(keepPinned: true)
        #expect(reloaded.items.map(\.id) == [first.id])

        let csv = reloaded.exportCSV()
        #expect(csv.contains("GitHub"))
        #expect(csv.contains("Alpha1!Beta2@"))

        reloaded.clearHistory(keepPinned: false)
        #expect(reloaded.items.isEmpty)
    }
}
