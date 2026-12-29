#if os(iOS)
import SwiftUI

/// The iPhone app: your history, a button to talk, and the black panel that grows out of the Dynamic Island.
public struct PhoneView: View {
    @Bindable private var app: PhoneApp
    @Environment(\.scenePhase) private var scenePhase

    public init(app: PhoneApp) { self.app = app }

    public var body: some View {
        ZStack(alignment: .top) {
            if app.models.isReady {
                home.transition(.opacity)
            } else {
                WelcomeView(store: app.models).transition(.opacity)
            }
            PhonePanel(store: app.dictation)
        }
        .animation(.smooth(duration: 0.4), value: app.models.isReady)
        .background(Theme.background)
        .sheet(isPresented: $app.isSettingsOpen) { PhoneSettings(app: app) }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { app.becameActive() }
        }
        .onChange(of: app.models.defaultModel) { Task { await app.prepare() } }
    }

    private var home: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Dito")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                IconButton(title: "Settings", systemImage: "gearshape") { app.isSettingsOpen = true }
            }
            .padding(EdgeInsets(top: 8, leading: 22, bottom: 0, trailing: 12))
            HistoryView(store: app.history, startHint: "Tap Talk to begin.", onCopy: app.copy)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                if app.isCopiedShown { copied.transition(.opacity) }
                talk
            }
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity)
            .background { fade }
            .animation(.smooth(duration: 0.3), value: app.isCopiedShown)
        }
    }

    private var talk: some View {
        Button {
            Task { await app.dictation.start() }
        } label: {
            Label("Talk", systemImage: "waveform")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 168, height: 56)
                .background(Theme.accent, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }

    private var copied: some View {
        Label("Copied, ready to paste", systemImage: "checkmark")
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(Theme.text)
            .padding(.horizontal, 16)
            .frame(height: 40)
            .background(Theme.raised, in: .capsule)
            .overlay { Capsule().strokeBorder(Theme.border) }
    }

    /// The list fades away behind the button instead of being cut off.
    private var fade: some View {
        LinearGradient(
            stops: [
                .init(color: Theme.background.opacity(0), location: 0), .init(color: Theme.background, location: 0.6),
            ],
            startPoint: .top, endPoint: .bottom
        )
        .padding(.top, -32)
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
#endif
