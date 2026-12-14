import SwiftUI

struct PasswordTextDisplay: View {
    let password: String
    let isRevealed: Bool
    var fontSize: CGFloat = 18
    var lineLimit: Int? = nil

    var body: some View {
        if isRevealed {
            Text(styledPassword)
                .font(.system(size: fontSize, weight: .medium, design: .monospaced))
                .textSelection(.enabled)
                .lineLimit(lineLimit)
        } else {
            Text(String(repeating: "•", count: min(max(password.count, 8), 28)))
                .font(.system(size: fontSize, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private var styledPassword: AttributedString {
        var result = AttributedString()
        for ch in password {
            var segment = AttributedString(String(ch))
            if ch.isNumber {
                segment.foregroundColor = .blue
            } else if ch.isLetter {
                segment.foregroundColor = .primary
            } else {
                segment.foregroundColor = .orange
            }
            result.append(segment)
        }
        return result
    }
}
