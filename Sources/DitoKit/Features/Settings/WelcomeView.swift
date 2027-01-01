#if os(macOS)
import SwiftUI

/// First launch: two equal ways to begin, on this Mac or online with your own key.
struct WelcomeView: View {
    let store: ModelStore
    @State private var connecting: Provider?

    private var model: SpeechModel { store.suggested }
    private var download: ModelDownload? { store.downloads.values.first }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    title
                    language.padding(.vertical, 8)
                    local
                    online
                    if let error = store.errorMessage { Notice(text: error) }
                    Text("You can set up both and switch between them any time.")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.secondaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 6)
                }
                .padding(EdgeInsets(top: 40, leading: 32, bottom: 28, trailing: 32))
                .frame(maxWidth: 680)
                // In the middle if there's room, and scrolling if there isn't.
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.never)
        }
        .animation(.smooth(duration: 0.35), value: download != nil)
        .sheet(item: $connecting) { ConnectSheet(store: store, provider: $0) }
    }

    private var title: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Welcome to Dito")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            Text("Choose how Dito turns your voice into text. You can change this later in Settings.")
                .font(.system(size: 15))
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var language: some View {
        HStack {
            Text("Preferred language").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
            Spacer()
            LanguagePicker(selection: store.language, onSelect: store.choose).disabled(download != nil)
        }
    }

    private var local: some View {
        WelcomeCard(
            systemImage: "laptopcomputer", title: "Private and offline",
            caption: "Download a speech model once. Your voice never leaves this Mac, and it works without internet."
        ) {
            ViewThatFits(in: .horizontal) {
                HStack { details; Spacer(minLength: 12); PlaceBadge(provider: nil) }
                VStack(alignment: .leading, spacing: 8) { details; PlaceBadge(provider: nil) }
            }
            Button(download?.title ?? "Download and continue") { Task { await store.download(model) } }
                .buttonStyle(WideButtonStyle())
                .monospacedDigit()
                .disabled(download != nil)
            if let download {
                ThinProgressBar(fraction: download.fraction, isBusy: download == .preparing).transition(.opacity)
                if download == .preparing {
                    Text("Setting it up for this Mac. This takes a few seconds.").font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
                }
            }
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(model.title).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
            Text("\(model.summary) · \(model.downloadSize)").font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
        }
        .fixedSize()
    }

    private var online: some View {
        WelcomeCard(
            systemImage: "bolt.fill", title: "Online, with your key",
            caption: "Connect Groq, OpenAI, Deepgram, ElevenLabs or your own endpoint. Your recordings go to the provider you choose."
        ) {
            // As many next to each other as fit.
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 8)], alignment: .leading, spacing: 8) {
                ForEach(Provider.allCases) { provider in
                    Button { connecting = provider } label: { chip(provider) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(provider == .custom ? "Add a custom endpoint" : "Connect \(provider.title)")
                }
            }
            Button("Connect a provider") { connecting = .groq }.buttonStyle(WideButtonStyle())
        }
        .disabled(download != nil)
    }

    private func chip(_ provider: Provider) -> some View {
        HStack(spacing: 8) {
            ProviderMark(provider: provider, size: 20)
            Text(provider == .custom ? "Custom" : provider.title).font(.system(size: 13)).foregroundStyle(Theme.secondaryText).lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 7)
        .frame(height: 32)
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.rule) }
        .contentShape(.rect)
    }
}

private struct WelcomeCard<Content: View>: View {
    let systemImage: String
    let title: String
    let caption: String
    @ViewBuilder let content: Content

    var body: some View {
        Tile(padding: 20) {
            HStack(alignment: .top, spacing: 16) {
                Image(systemName: systemImage)
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.text)
                    .frame(width: 44, height: 44)
                    .background(Theme.hover, in: .rect(cornerRadius: 10))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.text)
                            .accessibilityAddTraits(.isHeader)
                        Text(caption)
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Theme.rule.frame(height: 1)
                    content
                }
            }
        }
    }
}
#endif
