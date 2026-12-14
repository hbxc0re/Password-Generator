import Foundation
import Observation

@MainActor
@Observable
public final class PasswordHistoryStore {
    public private(set) var items: [PasswordHistoryItem] = []
    public private(set) var lastStorageError: String?

    private let storageURL: URL
    private let fileManager: FileManager

    public init(storageURL: URL? = nil, fileManager: FileManager = .default) {
        self.fileManager = fileManager
        self.storageURL = storageURL ?? Self.defaultStorageURL(fileManager: fileManager)
        load()
    }

    public static func defaultStorageURL(fileManager: FileManager = .default) -> URL {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support", isDirectory: true)
        return appSupport
            .appendingPathComponent("PasswordGenerator", isDirectory: true)
            .appendingPathComponent("history.json", isDirectory: false)
    }

    @discardableResult
    public func add(password: String, label: String = "", options: PasswordOptions) -> PasswordHistoryItem {
        let trimmedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let item = PasswordHistoryItem(
            password: password,
            label: trimmedLabel,
            options: options
        )
        items.insert(item, at: 0)
        save()
        return item
    }

    public func togglePin(id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].isPinned.toggle()
        save()
    }

    public func updateLabel(id: UUID, label: String) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].label = label.trimmingCharacters(in: .whitespacesAndNewlines)
        save()
    }

    public func delete(id: UUID) {
        items.removeAll { $0.id == id }
        save()
    }

    public func clearHistory(keepPinned: Bool) {
        if keepPinned {
            items.removeAll { !$0.isPinned }
        } else {
            items.removeAll()
        }
        save()
    }

    public func filteredItems(query: String, pinnedOnly: Bool) -> [PasswordHistoryItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return items.filter { item in
            if pinnedOnly && !item.isPinned {
                return false
            }
            guard !trimmed.isEmpty else {
                return true
            }
            return item.label.lowercased().contains(trimmed)
                || item.password.lowercased().contains(trimmed)
        }
    }

    public func exportJSON() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(items)
    }

    public func exportCSV() -> String {
        let formatter = ISO8601DateFormatter()
        var lines = ["created_at,label,pinned,length,digits,symbols,entropy_bits,password"]
        for item in items {
            let fields = [
                csvEscape(formatter.string(from: item.createdAt)),
                csvEscape(item.label),
                item.isPinned ? "true" : "false",
                String(item.options.length),
                String(item.options.numDigits),
                String(item.options.numSymbols),
                String(format: "%.1f", item.entropyBits),
                csvEscape(item.password)
            ]
            lines.append(fields.joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    private func csvEscape(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }

    private func load() {
        guard fileManager.fileExists(atPath: storageURL.path) else {
            items = []
            return
        }
        do {
            let data = try Data(contentsOf: storageURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            items = try decoder.decode([PasswordHistoryItem].self, from: data)
                .sorted { $0.createdAt > $1.createdAt }
            lastStorageError = nil
        } catch {
            items = []
            lastStorageError = "Failed to load password history: \(error.localizedDescription)"
        }
    }

    private func save() {
        do {
            let dir = storageURL.deletingLastPathComponent()
            if !fileManager.fileExists(atPath: dir.path) {
                try fileManager.createDirectory(
                    at: dir,
                    withIntermediateDirectories: true,
                    attributes: [.posixPermissions: 0o700]
                )
            }
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(items)
            try data.write(to: storageURL, options: [.atomic])
            try? fileManager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: storageURL.path)
            lastStorageError = nil
        } catch {
            lastStorageError = "Failed to save password history: \(error.localizedDescription)"
        }
    }
}
