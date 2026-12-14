import PasswordGeneratorCore
import SwiftUI

struct GeneratorPane: View {
    @Bindable var viewModel: GeneratorViewModel
    @State private var showAdvanced = false

    private var lengthDoubleBinding: Binding<Double> {
        Binding(
            get: { Double(viewModel.options.length) },
            set: { viewModel.options.length = Int($0.rounded()) }
        )
    }

    private var digitsDoubleBinding: Binding<Double> {
        Binding(
            get: { Double(viewModel.options.numDigits) },
            set: { viewModel.options.numDigits = Int($0.rounded()) }
        )
    }

    private var symbolsDoubleBinding: Binding<Double> {
        Binding(
            get: { Double(viewModel.options.numSymbols) },
            set: { viewModel.options.numSymbols = Int($0.rounded()) }
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                passwordCard
                presetsRow
                optionsCard
                advancedCard

                if let errorMessage = viewModel.errorMessage {
                    errorBanner(errorMessage)
                }

                footerInfo
            }
            .padding(20)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var passwordCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Generated Password")
                    .font(.headline)
                Spacer()
                if let remaining = viewModel.clipboardClearRemaining {
                    Label("Clipboard clears in \(remaining)s", systemImage: "timer")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.secondary.opacity(0.12), in: Capsule())
                }
            }

            HStack(alignment: .center, spacing: 10) {
                ScrollView(.horizontal, showsIndicators: false) {
                    PasswordTextDisplay(
                        password: viewModel.currentPassword,
                        isRevealed: viewModel.isCurrentRevealed,
                        fontSize: 19
                    )
                    .padding(.vertical, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    viewModel.isCurrentRevealed.toggle()
                } label: {
                    Image(systemName: viewModel.isCurrentRevealed ? "eye.slash" : "eye")
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.borderless)
                .help(viewModel.isCurrentRevealed ? "Hide password" : "Reveal password")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.secondary.opacity(0.22), lineWidth: 1)
            )

            StrengthMeterView(strength: viewModel.options.estimatedStrength)

            HStack(spacing: 10) {
                TextField("Optional label (e.g. GitHub, AWS)", text: $viewModel.currentLabel)
                    .textFieldStyle(.roundedBorder)

                Button {
                    viewModel.copyCurrentPassword()
                } label: {
                    Label(
                        viewModel.copiedCurrentFeedback ? "Copied" : "Copy",
                        systemImage: viewModel.copiedCurrentFeedback ? "checkmark" : "doc.on.doc"
                    )
                    .frame(minWidth: 74)
                }
                .buttonStyle(.bordered)
                .disabled(viewModel.currentPassword.isEmpty)

                Button {
                    viewModel.generate(recordInHistory: true)
                } label: {
                    Label("Generate", systemImage: "arrow.clockwise")
                        .frame(minWidth: 92)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut("g", modifiers: .command)
            }
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.14), lineWidth: 1)
        )
    }

    private var presetsRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Presets")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                ForEach(PasswordPreset.allCases) { preset in
                    let isSelected = viewModel.options == preset.options
                    Button(preset.rawValue) {
                        viewModel.applyPreset(preset)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .tint(isSelected ? .accentColor : nil)
                }
            }
        }
    }

    private var optionsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Parameters")
                .font(.headline)

            parameterSlider(
                title: "Length",
                value: $viewModel.options.length,
                doubleBinding: lengthDoubleBinding,
                range: PasswordOptions.minLength...PasswordOptions.maxLength
            )

            Divider()

            parameterSlider(
                title: "Digits",
                value: $viewModel.options.numDigits,
                doubleBinding: digitsDoubleBinding,
                range: 0...viewModel.options.length
            )

            parameterSlider(
                title: "Symbols",
                value: $viewModel.options.numSymbols,
                doubleBinding: symbolsDoubleBinding,
                range: 0...max(0, viewModel.options.length - viewModel.options.numDigits)
            )

            HStack {
                Text("Letters allocated")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(viewModel.options.numLetters) chars")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Divider()

            Toggle("Include uppercase letters (A–Z)", isOn: $viewModel.options.includeUppercase)
            Toggle("Allow repeating characters", isOn: $viewModel.options.allowRepeat)
            Toggle("Exclude ambiguous characters (0, O, o, 1, l, I)", isOn: $viewModel.options.excludeAmbiguous)
            Toggle("Auto-copy newly generated passwords", isOn: $viewModel.autoCopyOnGenerate)
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.14), lineWidth: 1)
        )
    }

    private var advancedCard: some View {
        DisclosureGroup("Advanced & Clipboard", isExpanded: $showAdvanced) {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Custom symbol pool")
                            .font(.subheadline)
                        Spacer()
                        if !viewModel.options.customSymbols.isEmpty {
                            Button("Reset") {
                                viewModel.options.customSymbols = ""
                            }
                            .buttonStyle(.link)
                            .font(.caption)
                        }
                    }
                    TextField(
                        "Default: \(PasswordOptions.defaultSymbols)",
                        text: $viewModel.options.customSymbols
                    )
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))
                    Text("Leave blank to use go-password's default symbol set.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Divider()

                HStack {
                    Text("Auto-clear clipboard")
                        .font(.subheadline)
                    Spacer()
                    Picker("Auto-clear clipboard", selection: $viewModel.clipboardClearDelay) {
                        ForEach(ClipboardClearDelay.allCases) { delay in
                            Text(delay.title).tag(delay)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .frame(width: 210)
                }
            }
            .padding(.top, 10)
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.14), lineWidth: 1)
        )
    }

    private func parameterSlider(
        title: String,
        value: Binding<Int>,
        doubleBinding: Binding<Double>,
        range: ClosedRange<Int>
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.subheadline)
                Spacer()
                Stepper(
                    value: value,
                    in: range
                ) {
                    Text("\(value.wrappedValue)")
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .frame(minWidth: 32, alignment: .trailing)
                }
            }

            if range.upperBound > range.lowerBound {
                Slider(
                    value: doubleBinding,
                    in: Double(range.lowerBound)...Double(range.upperBound),
                    step: 1
                )
            }
        }
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text(message)
                .font(.caption)
                .foregroundStyle(.primary)
            Spacer()
        }
        .padding(12)
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.35), lineWidth: 1)
        )
    }

    private var footerInfo: some View {
        HStack {
            Image(systemName: "lock.shield")
                .foregroundStyle(.secondary)
            Text("Powered by sethvargo/go-password (crypto/rand)")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 4)
    }
}
