import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Button that confirms an action with a short collapse-and-check animation.
/// On success the label shrinks away, a checkmark pops in for about a second
/// and then the label returns. On failure an X appears and the caller shows
/// the error message. Longer actions can show a spinner while they run.
/// Reduce Motion replaces the scale effects with fades.
struct ActionFeedbackButton: View {
    enum Phase {
        case idle
        case working
        case success
        case failure
    }

    let title: LocalizedStringKey
    var systemImage: String?
    var prominent: Bool = true
    var tint: Color?
    var compact: Bool = false
    /// Allows the label to wrap onto a second line instead of truncating.
    var wrapsLabel: Bool = false
    var labelFont: Font = .system(size: 11.5, weight: .semibold)
    var showsProgressWhileRunning: Bool = false
    var isEnabled: Bool = true
    /// When set, a tap calls this closure instead of running the action.
    /// Use it together with `externalTrigger` for a confirmation dialog.
    var onTap: (() -> Void)?
    /// Starts the action when it becomes true, for example after a confirmation.
    var externalTrigger: Binding<Bool>?
    var action: () async throws -> Void
    var onStart: (() -> Void)?
    var onError: (String) -> Void
    var onSuccess: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: Phase = .idle
    @State private var showsLabel = true
    @State private var showsProgress = false
    @State private var showsIcon = false
    @State private var iconScale: CGFloat = 0.35
    @State private var isRunning = false

    var body: some View {
        Button {
            if let onTap {
                onTap()
            } else {
                start()
            }
        } label: {
            HStack(spacing: 0) {
                if showsLabel {
                    label
                        .transition(labelTransition)
                }
                if showsProgress {
                    ProgressView()
                        .controlSize(.small)
                        .transition(.opacity)
                }
                if showsIcon {
                    Image(systemName: phase == .failure ? "xmark" : "checkmark")
                        .font(labelFont.weight(.bold))
                        .scaleEffect(iconScale)
                        .transition(iconTransition)
                }
            }
            .frame(minWidth: compact ? 20 : 0)
            .contentShape(Rectangle())
        }
        .modifier(ActionFeedbackButtonStyle(
            prominent: prominent,
            tint: effectiveTint,
            compact: compact
        ))
        .disabled(!isEnabled)
        .allowsHitTesting(!isRunning)
        .accessibilityLabel(Text(title))
        .onChange(of: externalTrigger?.wrappedValue ?? false) { _, triggered in
            guard triggered else { return }
            externalTrigger?.wrappedValue = false
            start()
        }
    }

    private var label: some View {
        Group {
            if let systemImage {
                Label(title, systemImage: systemImage)
            } else {
                Text(title)
            }
        }
        .font(labelFont)
        .lineLimit(wrapsLabel ? 2 : 1)
        .minimumScaleFactor(wrapsLabel ? 0.7 : 1)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: !wrapsLabel, vertical: false)
    }

    private var effectiveTint: Color? {
        if phase == .failure { return .red }
        return tint
    }

    private var labelTransition: AnyTransition {
        if reduceMotion {
            return .opacity
        }
        return .scale(scale: 0.55, anchor: .center).combined(with: .opacity)
    }

    private var iconTransition: AnyTransition {
        if reduceMotion {
            return .opacity
        }
        return .scale(scale: 0.4, anchor: .center).combined(with: .opacity)
    }

    private var collapseAnimation: Animation {
        reduceMotion
            ? .easeInOut(duration: 0.16)
            : .snappy(duration: 0.24)
    }

    private var popAnimation: Animation {
        reduceMotion
            ? .easeInOut(duration: 0.16)
            : .spring(response: 0.34, dampingFraction: 0.56)
    }

    private var returnAnimation: Animation {
        reduceMotion
            ? .easeInOut(duration: 0.16)
            : .spring(response: 0.36, dampingFraction: 0.72)
    }

    private func start() {
        guard !isRunning, isEnabled else { return }
        isRunning = true
        phase = .working
        onStart?()

        // The label collapses right away; the spinner or the result takes its place.
        withAnimation(collapseAnimation) {
            showsLabel = false
        }

        Task { @MainActor in
            if showsProgressWhileRunning {
                try? await Task.sleep(for: .milliseconds(reduceMotion ? 40 : 90))
                withAnimation(collapseAnimation) {
                    showsProgress = true
                }
            }

            do {
                try await action()
                await playSuccess()
            } catch {
                let message = error.localizedDescription
                await playFailure()
                onError(message)
            }
            onSuccess?()
            isRunning = false
        }
    }

    @MainActor
    private func playSuccess() async {
        playHaptic(success: true)
        phase = .success
        iconScale = reduceMotion ? 1 : 0.35

        if showsProgress {
            withAnimation(collapseAnimation) {
                showsProgress = false
            }
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 60 : 90))
        } else {
            // Let the label finish collapsing before the checkmark pops in.
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 90 : 130))
        }

        withAnimation(popAnimation) {
            showsIcon = true
            iconScale = 1
        }

        // Hold the checkmark for about a second.
        try? await Task.sleep(for: .milliseconds(1050))

        // Checkmark collapses, then the normal label returns.
        withAnimation(collapseAnimation) {
            showsIcon = false
            iconScale = reduceMotion ? 1 : 0.45
        }
        try? await Task.sleep(for: .milliseconds(reduceMotion ? 80 : 120))
        withAnimation(returnAnimation) {
            showsLabel = true
        }
        try? await Task.sleep(for: .milliseconds(180))
        phase = .idle
    }

    @MainActor
    private func playFailure() async {
        playHaptic(success: false)
        phase = .failure
        iconScale = reduceMotion ? 1 : 0.35

        if showsProgress {
            withAnimation(collapseAnimation) {
                showsProgress = false
            }
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 60 : 90))
        } else {
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 80 : 120))
        }

        withAnimation(popAnimation) {
            showsIcon = true
            iconScale = 1
        }

        // Show the X long enough to read it, then return to the label.
        try? await Task.sleep(for: .milliseconds(760))
        withAnimation(collapseAnimation) {
            showsIcon = false
            iconScale = reduceMotion ? 1 : 0.45
        }
        try? await Task.sleep(for: .milliseconds(reduceMotion ? 80 : 120))
        withAnimation(returnAnimation) {
            showsLabel = true
        }
        try? await Task.sleep(for: .milliseconds(180))
        phase = .idle
    }

    private func playHaptic(success: Bool) {
        #if os(iOS)
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(success ? .success : .error)
        #endif
    }
}

private struct ActionFeedbackButtonStyle: ViewModifier {
    let prominent: Bool
    let tint: Color?
    let compact: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        #if os(macOS)
        if prominent {
            styled(content.buttonStyle(.glassProminent))
        } else {
            styled(content.buttonStyle(.glass))
        }
        #else
        if prominent {
            styled(content.buttonStyle(.borderedProminent))
        } else {
            styled(content.buttonStyle(.bordered))
        }
        #endif
    }

    @ViewBuilder
    private func styled<C: View>(_ content: C) -> some View {
        if let tint {
            content.tint(tint).controlSize(compact ? .small : .regular)
        } else {
            content.controlSize(compact ? .small : .regular)
        }
    }
}

#if DEBUG
#Preview("Action feedback") {
    VStack(spacing: 20) {
        ActionFeedbackButton(
            title: "Wake",
            systemImage: "power",
            prominent: true,
            tint: .mint,
            action: { try await Task.sleep(for: .milliseconds(120)) },
            onError: { _ in }
        )
        ActionFeedbackButton(
            title: "Shut down",
            systemImage: "poweroff",
            prominent: false,
            labelFont: .system(size: 13, weight: .semibold),
            showsProgressWhileRunning: true,
            action: {
                try await Task.sleep(for: .milliseconds(600))
                throw WakeOnLANError.sendFailed("Device not reachable")
            },
            onError: { _ in }
        )
    }
    .padding(30)
}
#endif
