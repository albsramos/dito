#if os(iOS)
import AVFoundation
import SwiftUI

struct PhoneSettings: View {
    let app: PhoneApp
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var microphone = AVCaptureDevice.authorizationStatus(for: .audio)

    var body: some View {
        NavigationStack {
            ScrollView { sections }
                .background(Theme.background)
                .navigationTitle("Settings")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .onChange(of: scenePhase) { microphone = AVCaptureDevice.authorizationStatus(for: .audio) }
    }

    private var sections: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Language").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                Spacer()
                LanguagePicker(selection: app.models.language, onSelect: app.models.choose)
            }
            if let notice = app.models.errorMessage ?? app.models.mismatch { Notice(text: notice).padding(.top, 12) }
            VStack(spacing: 0) {
                ForEach(app.models.available) { model in
                    ModelRow(store: app.models, model: model)
                    if model != app.models.available.last { Theme.rule.frame(height: 1) }
                }
            }
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.rule) }
            .padding(.top, 14)

            title("Microphone")
            microphoneRow

            title("Action Button")
            caption("Talk without opening Dito. In your iPhone's Settings, open Action Button, swipe to Controls and choose Talk. Press it once to start and again to finish.")

            title("History")
            HistorySettings(store: app.history).padding(.top, 6)

            title("Privacy")
            caption("Models run on this iPhone and your voice never leaves it. Dito only goes online when you download a model. Your history isn't part of iCloud backups.")
        }
        .padding(EdgeInsets(top: 12, leading: 22, bottom: 32, trailing: 22))
    }

    private var microphoneRow: some View {
        HStack(spacing: 12) {
            caption("To hear you, only while you dictate.")
            Spacer()
            switch microphone {
            case .authorized:
                Label("Allowed", systemImage: "checkmark")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.text)
            case .notDetermined:
                Button("Allow") {
                    Task {
                        _ = await AVCaptureDevice.requestAccess(for: .audio)
                        microphone = AVCaptureDevice.authorizationStatus(for: .audio)
                    }
                }
                .buttonStyle(OutlineButtonStyle())
            default:
                Button("Open Settings") {
                    if let settings = URL(string: UIApplication.openSettingsURLString) { openURL(settings) }
                }
                .buttonStyle(OutlineButtonStyle())
            }
        }
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(Theme.text)
            .accessibilityAddTraits(.isHeader)
            .padding(.top, 28)
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14))
            .lineSpacing(3)
            .foregroundStyle(Theme.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 6)
    }
}
#endif
