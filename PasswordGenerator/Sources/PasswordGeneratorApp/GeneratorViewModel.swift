import AppKit
import Foundation
import Observation
import PasswordGeneratorCore

enum ClipboardClearDelay: Int, CaseIterable, Identifiable, Sendable {
    case off = 0
    case seconds15 = 15
    case seconds30 = 30
    case seconds60 = 60

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .off: return "Off"
        case .seconds15: return "15s"
        case .seconds30: return "30s"
        case .seconds60: return "60s"
        }
    }
}

@MainActor
@Observable
final class GeneratorViewModel {
    var options: PasswordOptions {
        didSet {
            var normalized = options
            normalized.normalizeCounts()
            if normalized != options {
                options = normalized
            }
        }
    }

    var currentPassword: String = ""
    var currentLabel: String = ""
    var currentItemID: UUID?
    var isCurrentRevealed: Bool = true
    var autoCopyOnGenerate: Bool = false
    var clipboardClearDelay: ClipboardClearDelay = .seconds30

    var errorMessage: String?
    var copiedFeedbackID: UUID?
    var copiedCurrentFeedback: Bool = false
    var clipboardClearRemaining: Int?

    let historyStore: PasswordHistoryStore
    private let generator: any PasswordGenerating

    private var feedbackTask: Task<Void, Never>?
    private var clipboardClearTask: Task<Void, Never>?
    private var lastCopiedSecret: String?

    init(
        historyStore: PasswordHistoryStore = PasswordHistoryStore(),
        generator: any PasswordGenerating = GoPasswordBridge(),
        initialOptions: PasswordOptions = PasswordPreset.strong.options
    ) {
        self.historyStore = historyStore
        self.generator = generator
        self.options = initialOptions
        generate(recordInHistory: true)
    }

    func generate(recordInHistory: Bool = true) {
        do {
            let generated = try generator.generate(options: options)
            currentPassword = generated
            errorMessage = nil

            if recordInHistory {
                let item = historyStore.add(
                    password: generated,
                    label: currentLabel,
                    options: options
                )
                currentItemID = item.id
            }

            if autoCopyOnGenerate {
                copyPassword(generated, itemID: currentItemID, markAsCurrent: true)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func applyPreset(_ preset: PasswordPreset) {
        options = preset.options
        generate(recordInHistory: true)
    }

    func copyCurrentPassword() {
        guard !currentPassword.isEmpty else { return }
        copyPassword(currentPassword, itemID: currentItemID, markAsCurrent: true)
    }

    func copyHistoryItem(_ item: PasswordHistoryItem) {
        copyPassword(item.password, itemID: item.id, markAsCurrent: item.id == currentItemID)
    }

    private func copyPassword(_ password: String, itemID: UUID?, markAsCurrent: Bool) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(password, forType: .string)
        lastCopiedSecret = password

        copiedFeedbackID = itemID
        copiedCurrentFeedback = markAsCurrent

        feedbackTask?.cancel()
        feedbackTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.8))
            guard !Task.isCancelled else { return }
            self?.copiedFeedbackID = nil
            self?.copiedCurrentFeedback = false
        }

        scheduleClipboardClear(expectedPassword: password)
    }

    private func scheduleClipboardClear(expectedPassword: String) {
        clipboardClearTask?.cancel()
        clipboardClearRemaining = nil

        guard clipboardClearDelay != .off else { return }
        let totalSeconds = clipboardClearDelay.rawValue
        clipboardClearRemaining = totalSeconds

        clipboardClearTask = Task { [weak self] in
            var remaining = totalSeconds
            while remaining > 0 {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                remaining -= 1
                self?.clipboardClearRemaining = remaining > 0 ? remaining : nil
            }
            guard !Task.isCancelled else { return }
            let pasteboard = NSPasteboard.general
            if pasteboard.string(forType: .string) == expectedPassword {
                pasteboard.clearContents()
            }
            self?.clipboardClearRemaining = nil
        }
    }
}
