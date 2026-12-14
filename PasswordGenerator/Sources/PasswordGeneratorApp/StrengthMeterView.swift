import PasswordGeneratorCore
import SwiftUI

struct StrengthMeterView: View {
    let strength: PasswordStrength

    private var progress: Double {
        min(max(strength.entropyBits / 128.0, 0.08), 1.0)
    }

    private var tintColor: Color {
        switch strength.tier {
        case .weak:
            return .red
        case .fair:
            return .orange
        case .good:
            return .yellow
        case .strong:
            return .green
        case .veryStrong:
            return .mint
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Strength")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(strength.entropyBits.rounded())) bits • \(strength.tier.rawValue)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tintColor)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.16))
                    Capsule()
                        .fill(tintColor)
                        .frame(width: max(8, proxy.size.width * progress))
                }
            }
            .frame(height: 6)
        }
    }
}
