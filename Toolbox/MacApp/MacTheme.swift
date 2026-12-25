#if os(macOS)
import SwiftUI

// MARK: - Farben

/// Color world of the Mac app: strong water tones shining through the glass surfaces.
enum MacTheme {
    static let accent = Color(red: 0.16, green: 0.55, blue: 1.00)
    static let cyan = Color(red: 0.20, green: 0.83, blue: 0.93)
    static let violet = Color(red: 0.55, green: 0.40, blue: 1.00)
    static let pink = Color(red: 1.00, green: 0.45, blue: 0.65)
    static let mint = Color(red: 0.30, green: 0.86, blue: 0.60)
    static let amber = Color(red: 1.00, green: 0.72, blue: 0.32)

    static let waterGradient = LinearGradient(
        colors: [accent, cyan],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let counterGradient = LinearGradient(
        colors: [accent, violet],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - Hintergrund

/// Soft, colorful background that gives the glass surfaces depth.
struct MacBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            (scheme == .dark
             ? Color(red: 0.045, green: 0.050, blue: 0.075)
             : Color(red: 0.945, green: 0.955, blue: 0.980))

            glow(MacTheme.accent, size: 860, x: -430, y: -330, dark: 0.60, light: 0.30)
            glow(MacTheme.violet, size: 780, x: 450, y: -300, dark: 0.50, light: 0.24)
            glow(MacTheme.cyan, size: 700, x: -300, y: 470, dark: 0.34, light: 0.20)
            glow(MacTheme.pink, size: 620, x: 500, y: 470, dark: 0.26, light: 0.14)
            glow(MacTheme.violet, size: 900, x: 80, y: 60, dark: 0.14, light: 0.10)
        }
    }

    private func glow(_ color: Color, size: CGFloat, x: CGFloat, y: CGFloat,
                      dark: Double, light: Double) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [
                        color.opacity(scheme == .dark ? dark : light),
                        color.opacity(0)
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: size / 2
                )
            )
            .frame(width: size, height: size)
            .offset(x: x, y: y)
            .blendMode(scheme == .dark ? .plusLighter : .normal)
    }
}

// MARK: - Surfaces

enum MacSurface {
    /// Subtle surface for fields and rows.
    static func fill(_ scheme: ColorScheme, _ strong: Bool = false) -> Color {
        scheme == .dark
        ? Color.white.opacity(strong ? 0.12 : 0.07)
        : Color.black.opacity(strong ? 0.08 : 0.045)
    }

    /// Light edge that lets the glass surfaces reflect like light.
    static func stroke(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.14) : Color.white.opacity(0.60)
    }

    static func rowFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.07) : Color.black.opacity(0.04)
    }
}

// MARK: - Glaskarte

private struct MacGlassCardModifier: ViewModifier {
    let cornerRadius: CGFloat
    let tint: Color?
    let padding: CGFloat

    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        content
            .padding(padding)
            .glassEffect(.regular.tint(tint), in: shape)
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(scheme == .dark ? 0.24 : 0.85),
                            Color.white.opacity(0.02)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
            }
            .shadow(color: .black.opacity(scheme == .dark ? 0.35 : 0.10), radius: 22, y: 12)
    }
}

extension View {
    /// Puts the view onto a Liquid Glass card.
    func macGlassCard(cornerRadius: CGFloat = 26,
                      tint: Color? = nil,
                      padding: CGFloat = 22) -> some View {
        modifier(MacGlassCardModifier(cornerRadius: cornerRadius, tint: tint, padding: padding))
    }
}

// MARK: - Bausteine

/// Small, tracked heading inside a card.
struct MacCardHeader: View {
    let title: LocalizedStringKey
    var systemImage: String?
    var tint: Color = MacTheme.accent

    var body: some View {
        HStack(spacing: 7) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(tint)
            }
            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(.secondary)
        }
    }
}

/// Kennzahl-Kachel (z. B. Durchschnitt, Ziel, bester Tag).
struct MacMetricTile: View {
    let title: LocalizedStringKey
    let value: String
    var detail: LocalizedStringKey?
    let systemImage: String
    let tint: Color

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 7) {
                Image(systemName: systemImage)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 23, height: 23)
                    .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Text(value)
                .font(.system(size: 25, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            if let detail {
                Text(detail)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .macGlassCard(cornerRadius: 20, tint: tint.opacity(0.10), padding: 16)
    }
}

/// Input field in the glass look.
struct MacField: View {
    let title: LocalizedStringKey
    let placeholder: String
    var unit: String?
    var formatsAsMACAddress: Bool = false
    @Binding var text: String
    var onSubmit: (() -> Void)?

    @Environment(\.colorScheme) private var scheme
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .tracking(0.5)
                .foregroundStyle(.secondary)

            if formatsAsMACAddress {
                #if os(macOS)
                fieldRow {
                    MacMACAddressTextField(
                        text: $text,
                        placeholder: placeholder,
                        onSubmit: onSubmit
                    ) { focused in
                        isFocused = focused
                    }
                    .frame(maxWidth: .infinity)
                }
                #endif
            } else {
                fieldRow {
                    TextField(placeholder, text: $text)
                        .textFieldStyle(.plain)
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .focused($isFocused)
                        .onSubmit { onSubmit?() }
                }
                .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .onTapGesture { isFocused = true }
                .animation(.easeOut(duration: 0.15), value: isFocused)
            }
        }
    }

    private func fieldRow<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        HStack(spacing: 6) {
            content()

            if let unit {
                Text(unit)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(MacSurface.fill(scheme))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(
                    isFocused ? MacTheme.accent.opacity(0.6) : MacSurface.stroke(scheme),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
        }
    }
}

/// Large round action button (plus/minus in the counter).
struct MacCircleButton: View {
    let systemImage: String
    let tint: Color
    let size: CGFloat
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: size * 0.34, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [tint, tint.opacity(0.72)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                }
                .overlay {
                    Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                }
                .shadow(color: tint.opacity(0.40), radius: 14, y: 7)
        }
        .buttonStyle(MacPressButtonStyle())
        .opacity(isEnabled ? 1 : 0.38)
        .disabled(!isEnabled)
    }
}

/// Short scale effect when pressed.
struct MacPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

// MARK: - Seitenrahmen

/// Header of every Mac page with a large title and the settings gear.
struct MacPageHeader: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    @Binding var showSettings: Bool
    var actionSystemImage: String? = nil
    var actionLabel: LocalizedStringKey? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .bottom, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text(subtitle)
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            if let action {
                Button(action: action) {
                    Image(systemName: actionSystemImage ?? "plus")
                        .font(.system(size: 12.5, weight: .medium))
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .help(actionLabel ?? "Add device")
                .accessibilityLabel(actionLabel ?? "Add device")
            }

            Button { showSettings = true } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 12.5, weight: .medium))
                    .frame(width: 34, height: 34)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .help("Settings")
        }
    }
}

/// Scrollable page frame with a consistent border and header.
struct MacPage<Content: View>: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    @Binding var showSettings: Bool
    var actionSystemImage: String? = nil
    var actionLabel: LocalizedStringKey? = nil
    var action: (() -> Void)? = nil
    private let content: Content

    init(title: LocalizedStringKey,
         subtitle: LocalizedStringKey,
         showSettings: Binding<Bool>,
         actionSystemImage: String? = nil,
         actionLabel: LocalizedStringKey? = nil,
         action: (() -> Void)? = nil,
         @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self._showSettings = showSettings
        self.actionSystemImage = actionSystemImage
        self.actionLabel = actionLabel
        self.action = action
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                MacPageHeader(
                    title: title,
                    subtitle: subtitle,
                    showSettings: $showSettings,
                    actionSystemImage: actionSystemImage,
                    actionLabel: actionLabel,
                    action: action
                )
                content
            }
            .padding(.horizontal, 30)
            .padding(.top, 10)
            .padding(.bottom, 30)
            .frame(maxWidth: 1060, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .defaultScrollAnchor(.top)
    }
}
#endif
