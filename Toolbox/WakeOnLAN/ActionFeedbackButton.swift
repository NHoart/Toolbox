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
    /// When set, the first tap changes the label to this title for
    /// `confirmDuration` seconds; a second tap during that time runs the action.
    var confirmTitle: LocalizedStringKey?
    var confirmDuration: Duration = .seconds(2)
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
    var onError: (any Error) -> Void
    var onSuccess: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: Phase = .idle
    @State private var isRunning = false
    /// True while the button is collapsed to the icon-only size.
    @State private var isCollapsed = false
    /// Size of the full label, captured while the button rests.
    @State private var restLabelSize: CGSize = .zero
    @State private var labelScale: CGFloat = 1
    @State private var labelOpacity: Double = 1
    @State private var progressOpacity: Double = 0
    @State private var iconOpacity: Double = 0
    @State private var iconScale: CGFloat = 0.35
    @State private var isConfirming = false
    @State private var confirmResetTask: Task<Void, Never>?

    var body: some View {
        Button {
            handleTap()
        } label: {
            buttonBase
                .overlay { labelLayer }
                .overlay { iconLayer }
                .contentShape(Rectangle())
        }
        .modifier(ActionFeedbackButtonStyle(
            prominent: prominent,
            tint: effectiveTint,
            compact: compact
        ))
        .disabled(!isEnabled)
        .allowsHitTesting(!isRunning)
        .accessibilityLabel(Text(displayTitle))
        .onChange(of: externalTrigger?.wrappedValue ?? false) { _, triggered in
            guard triggered else { return }
            externalTrigger?.wrappedValue = false
            start()
        }
        .onChange(of: isEnabled) { _, enabled in
            if !enabled { cancelConfirm() }
        }
        .onDisappear {
            cancelConfirm()
        }
    }

    private var displayTitle: LocalizedStringKey {
        if isConfirming, let confirmTitle { return confirmTitle }
        return title
    }

    private func labelView(_ text: LocalizedStringKey) -> some View {
        Group {
            if let systemImage {
                Label(text, systemImage: systemImage)
            } else {
                Text(text)
            }
        }
        .font(labelFont)
        .lineLimit(wrapsLabel ? 2 : 1)
        .minimumScaleFactor(wrapsLabel ? 0.7 : 1)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: !wrapsLabel, vertical: false)
    }

    /// Crossfades between the normal title and the confirmation title. The
    /// stack keeps the width of the wider title, so the button does not jump.
    private var titleLayer: some View {
        ZStack {
            labelView(title)
                .opacity(isConfirming && confirmTitle != nil ? 0 : 1)
            if let confirmTitle {
                labelView(confirmTitle)
                    .opacity(isConfirming ? 1 : 0)
            }
        }
    }

    /// Invisible label while the button rests: it gives the button its full
    /// width and reports the label size. When collapsed, a clear square of
    /// the icon size takes its place, so the button width animates between
    /// both sizes. The visible label sits in an overlay, so shrinking it
    /// never changes the layout and it cannot wrap or spill over.
    @ViewBuilder
    private var buttonBase: some View {
        if isCollapsed {
            Color.clear
                .frame(width: collapsedWidth, height: max(restLabelSize.height, 1))
        } else {
            titleLayer
                .fixedSize(horizontal: !wrapsLabel, vertical: false)
                .onGeometryChange(for: CGSize.self) { proxy in
                    proxy.size
                } action: { size in
                    guard !isRunning, size.width > 0, size.height > 0 else { return }
                    if size != restLabelSize { restLabelSize = size }
                }
                .hidden()
        }
    }

    private var labelLayer: some View {
        titleLayer
            .fixedSize(horizontal: !wrapsLabel, vertical: false)
            .frame(
                width: restLabelSize == .zero ? nil : restLabelSize.width,
                height: restLabelSize == .zero ? nil : restLabelSize.height
            )
            .scaleEffect(labelScale)
            .opacity(labelOpacity)
            .allowsHitTesting(false)
    }

    private var iconLayer: some View {
        ZStack {
            if showsProgressWhileRunning {
                ProgressView()
                    .controlSize(.small)
                    .opacity(progressOpacity)
            }
            Image(systemName: phase == .failure ? "xmark" : "checkmark")
                .font(labelFont.weight(.bold))
                .scaleEffect(iconScale)
                .opacity(iconOpacity)
        }
        .allowsHitTesting(false)
    }

    /// Width of the button content while the label is hidden.
    private var collapsedWidth: CGFloat {
        compact ? 20 : 18
    }

    private var effectiveTint: Color? {
        if phase == .failure { return .red }
        return tint
    }

    private var collapseAnimation: Animation {
        reduceMotion
            ? .easeInOut(duration: 0.16)
            : .snappy(duration: 0.24)
    }

    /// How long the collapsed button takes to settle.
    private var collapseDuration: Duration {
        .milliseconds(reduceMotion ? 150 : 250)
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

    private func handleTap() {
        if confirmTitle != nil {
            if isConfirming {
                cancelConfirm()
                start()
            } else if !isRunning, isEnabled {
                beginConfirm()
            }
        } else if let onTap {
            onTap()
        } else {
            start()
        }
    }

    /// First tap: show the confirmation title and reset it after the window.
    private func beginConfirm() {
        confirmResetTask?.cancel()
        withAnimation(returnAnimation) {
            isConfirming = true
        }
        confirmResetTask = Task { @MainActor in
            try? await Task.sleep(for: confirmDuration)
            guard !Task.isCancelled else { return }
            withAnimation(returnAnimation) {
                isConfirming = false
            }
            confirmResetTask = nil
        }
    }

    /// Cancels the confirmation window and returns the normal title.
    private func cancelConfirm() {
        confirmResetTask?.cancel()
        confirmResetTask = nil
        if isConfirming {
            withAnimation(returnAnimation) {
                isConfirming = false
            }
        }
    }

    private func start() {
        guard !isRunning, isEnabled else { return }
        cancelConfirm()
        isRunning = true
        phase = .working
        onStart?()

        Task { @MainActor in
            // The label collapses right away; the spinner or the result takes its place.
            let collapseTask = Task { @MainActor in
                await collapseLabel()
            }

            var progressTask: Task<Void, Never>?
            if showsProgressWhileRunning {
                progressTask = Task { @MainActor in
                    await collapseTask.value
                    guard !Task.isCancelled else { return }
                    withAnimation(collapseAnimation) {
                        progressOpacity = 1
                    }
                }
            }

            do {
                try await action()
                progressTask?.cancel()
                await collapseTask.value
                await playSuccess()
            } catch {
                progressTask?.cancel()
                await collapseTask.value
                await playFailure()
                onError(error)
            }
            onSuccess?()
            isRunning = false
        }
    }

    /// Shrinks the button and lets the label shrink and fade out with it.
    @MainActor
    private func collapseLabel() async {
        if reduceMotion {
            // No scale: fade the label first, then narrow the button.
            withAnimation(collapseAnimation) {
                labelOpacity = 0
            }
            try? await Task.sleep(for: .milliseconds(130))
            withAnimation(collapseAnimation) {
                isCollapsed = true
            }
            try? await Task.sleep(for: .milliseconds(160))
        } else {
            withAnimation(collapseAnimation) {
                isCollapsed = true
                labelOpacity = 0
                labelScale = 0
            }
            try? await Task.sleep(for: collapseDuration)
        }
    }

    @MainActor
    private func playSuccess() async {
        playHaptic(success: true)
        phase = .success
        iconScale = reduceMotion ? 1 : 0.35
        iconOpacity = 0

        if showsProgressWhileRunning, progressOpacity > 0 {
            withAnimation(collapseAnimation) {
                progressOpacity = 0
            }
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 80 : 100))
        }

        withAnimation(popAnimation) {
            iconOpacity = 1
            iconScale = 1
        }

        // Hold the checkmark for about a second.
        try? await Task.sleep(for: .milliseconds(1050))

        // Checkmark collapses, then the normal label returns.
        withAnimation(collapseAnimation) {
            iconOpacity = 0
            iconScale = reduceMotion ? 1 : 0.45
        }
        try? await Task.sleep(for: .milliseconds(reduceMotion ? 80 : 120))
        withAnimation(returnAnimation) {
            isCollapsed = false
            labelOpacity = 1
            labelScale = 1
        }
        try? await Task.sleep(for: .milliseconds(reduceMotion ? 180 : 260))
        phase = .idle
    }

    @MainActor
    private func playFailure() async {
        playHaptic(success: false)
        phase = .failure
        iconScale = reduceMotion ? 1 : 0.35
        iconOpacity = 0

        if showsProgressWhileRunning, progressOpacity > 0 {
            withAnimation(collapseAnimation) {
                progressOpacity = 0
            }
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 80 : 100))
        }

        withAnimation(popAnimation) {
            iconOpacity = 1
            iconScale = 1
        }

        // Show the X long enough to read it, then return to the label.
        try? await Task.sleep(for: .milliseconds(760))
        withAnimation(collapseAnimation) {
            iconOpacity = 0
            iconScale = reduceMotion ? 1 : 0.45
        }
        try? await Task.sleep(for: .milliseconds(reduceMotion ? 80 : 120))
        withAnimation(returnAnimation) {
            isCollapsed = false
            labelOpacity = 1
            labelScale = 1
        }
        try? await Task.sleep(for: .milliseconds(reduceMotion ? 180 : 260))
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
