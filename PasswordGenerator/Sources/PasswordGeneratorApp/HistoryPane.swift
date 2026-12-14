import AppKit
import PasswordGeneratorCore
import SwiftUI
import UniformTypeIdentifiers

enum HistoryFilterMode: String, CaseIterable, Identifiable {
    case all = "All"
    case pinned = "Pinned"

    var id: String { rawValue }
}

struct HistoryPane: View {
    @Bindable var viewModel: GeneratorViewModel

    @State private var searchQuery = ""
    @State private var filterMode: HistoryFilterMode = .all
    @State private var revealAll = false
    @State private var revealedIDs: Set<UUID> = []
    @State private var pendingClearKeepPinned: Bool?
    @State private var editingLabelItem: PasswordHistoryItem?
    @State private var editingLabelDraft = ""

    private var filteredItems: [PasswordHistoryItem] {
        viewModel.historyStore.filteredItems(
            query: searchQuery,
            pinnedOnly: filterMode == .pinned
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            searchAndFilterBar
            Divider()

            if let storageError = viewModel.historyStore.lastStorageError {
                HStack {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundStyle(.red)
                    Text(storageError)
                        .font(.caption)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.red.opacity(0.1))
            }

            if filteredItems.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredItems) { item in
                            HistoryRowView(
                                item: item,
                                isRevealed: revealAll || revealedIDs.contains(item.id),
                                isCopied: viewModel.copiedFeedbackID == item.id,
                                onCopy: { viewModel.copyHistoryItem(item) },
                                onToggleReveal: {
                                    if revealedIDs.contains(item.id) {
                                        revealedIDs.remove(item.id)
                                    } else {
                                        revealedIDs.insert(item.id)
                                    }
                                },
                                onTogglePin: { viewModel.historyStore.togglePin(id: item.id) },
                                onEditLabel: {
                                    editingLabelDraft = item.label
                                    editingLabelItem = item
                                },
                                onDelete: { viewModel.historyStore.delete(id: item.id) }
                            )
                        }
                    }
                    .padding(16)
                }
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .alert(
            pendingClearKeepPinned == true ? "Clear Unpinned History?" : "Clear All History?",
            isPresented: Binding(
                get: { pendingClearKeepPinned != nil },
                set: { if !$0 { pendingClearKeepPinned = nil } }
            )
        ) {
            Button("Cancel", role: .cancel) {
                pendingClearKeepPinned = nil
            }
            Button("Clear", role: .destructive) {
                if let keepPinned = pendingClearKeepPinned {
                    viewModel.historyStore.clearHistory(keepPinned: keepPinned)
                }
                pendingClearKeepPinned = nil
            }
        } message: {
            if pendingClearKeepPinned == true {
                Text("This permanently removes all unpinned passwords from your saved history.")
            } else {
                Text("This permanently removes every password—including pinned items—from your saved history.")
            }
        }
        .sheet(item: $editingLabelItem) { item in
            VStack(alignment: .leading, spacing: 14) {
                Text("Edit Label")
                    .font(.headline)
                TextField("Label (e.g. GitHub, Bank, Server)", text: $editingLabelDraft)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 280)
                HStack {
                    Spacer()
                    Button("Cancel") {
                        editingLabelItem = nil
                    }
                    Button("Save") {
                        viewModel.historyStore.updateLabel(id: item.id, label: editingLabelDraft)
                        editingLabelItem = nil
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                }
            }
            .padding(20)
        }
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            Text("History")
                .font(.headline)
            Text("\(viewModel.historyStore.items.count)")
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Color.secondary.opacity(0.14), in: Capsule())

            Spacer()

            Button {
                revealAll.toggle()
            } label: {
                Image(systemName: revealAll ? "eye.slash" : "eye")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .help(revealAll ? "Hide all passwords" : "Reveal all passwords")

            Menu {
                Button("Export as JSON…") {
                    exportHistory(asJSON: true)
                }
                Button("Export as CSV…") {
                    exportHistory(asJSON: false)
                }
            } label: {
                Image(systemName: "square.and.arrow.up")
            }
            .menuStyle(.borderlessButton)
            .frame(width: 26)
            .disabled(viewModel.historyStore.items.isEmpty)
            .help("Export history")

            Menu {
                Button("Clear Unpinned") {
                    pendingClearKeepPinned = true
                }
                Button("Clear All", role: .destructive) {
                    pendingClearKeepPinned = false
                }
            } label: {
                Image(systemName: "trash")
            }
            .menuStyle(.borderlessButton)
            .frame(width: 26)
            .disabled(viewModel.historyStore.items.isEmpty)
            .help("Clear history")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var searchAndFilterBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search labels or passwords…", text: $searchQuery)
                    .textFieldStyle(.plain)
                if !searchQuery.isEmpty {
                    Button {
                        searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.secondary.opacity(0.2), lineWidth: 1)
            )

            Picker("Filter", selection: $filterMode) {
                ForEach(HistoryFilterMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .frame(width: 130)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Spacer()
            Image(systemName: filterMode == .pinned ? "pin.slash" : "clock.arrow.circlepath")
                .font(.system(size: 34))
                .foregroundStyle(.secondary)
            Text(emptyTitle)
                .font(.headline)
            Text(emptySubtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 260)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private var emptyTitle: String {
        if !searchQuery.isEmpty {
            return "No Matching Passwords"
        }
        return filterMode == .pinned ? "No Pinned Passwords" : "No History Yet"
    }

    private var emptySubtitle: String {
        if !searchQuery.isEmpty {
            return "Try a different search term or clear the filter."
        }
        return filterMode == .pinned
            ? "Pin important generated passwords to keep them handy here."
            : "Every password you generate will appear here automatically."
    }

    private func exportHistory(asJSON: Bool) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [asJSON ? .json : .commaSeparatedText]
        panel.nameFieldStringValue = asJSON ? "password-history.json" : "password-history.csv"
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            if asJSON {
                let data = try viewModel.historyStore.exportJSON()
                try data.write(to: url, options: .atomic)
            } else {
                let csv = viewModel.historyStore.exportCSV()
                try csv.write(to: url, atomically: true, encoding: .utf8)
            }
        } catch {
            NSSound.beep()
        }
    }
}

private struct HistoryRowView: View {
    let item: PasswordHistoryItem
    let isRevealed: Bool
    let isCopied: Bool
    let onCopy: () -> Void
    let onToggleReveal: () -> Void
    let onTogglePin: () -> Void
    let onEditLabel: () -> Void
    let onDelete: () -> Void

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 8) {
                Button(action: onEditLabel) {
                    HStack(spacing: 4) {
                        if item.isPinned {
                            Image(systemName: "pin.fill")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                        Text(item.label.isEmpty ? "Add label…" : item.label)
                            .font(.subheadline.weight(item.label.isEmpty ? .regular : .semibold))
                            .foregroundStyle(item.label.isEmpty ? .secondary : .primary)
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                Text(Self.relativeFormatter.localizedString(for: item.createdAt, relativeTo: Date()))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .help(item.createdAt.formatted(date: .abbreviated, time: .standard))
            }

            HStack(alignment: .center, spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    PasswordTextDisplay(
                        password: item.password,
                        isRevealed: isRevealed,
                        fontSize: 13.5,
                        lineLimit: 1
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 4) {
                    Button(action: onCopy) {
                        Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                            .foregroundStyle(isCopied ? .green : .primary)
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.borderless)
                    .help("Copy password")

                    Button(action: onToggleReveal) {
                        Image(systemName: isRevealed ? "eye.slash" : "eye")
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.borderless)
                    .help(isRevealed ? "Hide password" : "Reveal password")

                    Button(action: onTogglePin) {
                        Image(systemName: item.isPinned ? "pin.slash" : "pin")
                            .foregroundStyle(item.isPinned ? .orange : .secondary)
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.borderless)
                    .help(item.isPinned ? "Unpin" : "Pin")

                    Button(action: onDelete) {
                        Image(systemName: "trash")
                            .foregroundStyle(.secondary)
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.borderless)
                    .help("Delete")
                }
            }

            HStack(spacing: 6) {
                metadataChip("\(item.options.length) chars")
                metadataChip("\(item.options.numDigits)d")
                metadataChip("\(item.options.numSymbols)s")
                metadataChip("\(Int(item.entropyBits.rounded()))b • \(item.strength.tier.rawValue)")
            }
        }
        .padding(12)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(
                    item.isPinned ? Color.orange.opacity(0.35) : Color.secondary.opacity(0.14),
                    lineWidth: 1
                )
        )
    }

    private func metadataChip(_ text: String) -> some View {
        Text(text)
            .font(.caption2.monospacedDigit())
            .foregroundStyle(.secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color.secondary.opacity(0.12), in: Capsule())
    }
}
