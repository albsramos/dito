#if os(macOS)
import SwiftUI

/// The providers. Once you've connected one, its models can be picked like the ones on this Mac.
struct ProviderList: View {
    let store: ModelStore
    let onConnect: (Provider) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Provider.allCases) { provider in
                if provider != Provider.allCases.first { Theme.rule.frame(height: 1) }
                if store.connected.contains(provider) { connected(provider) } else { offer(provider) }
            }
        }
    }

    @ViewBuilder private func connected(_ provider: Provider) -> some View {
        HStack(spacing: 12) {
            ProviderMark(provider: provider)
            VStack(alignment: .leading, spacing: 2) {
                name(provider)
                if provider == .custom, let endpoint = store.endpoint {
                    Text(endpoint.host).font(.system(size: 13)).foregroundStyle(Theme.secondaryText).lineLimit(1).truncationMode(.middle)
                }
            }
            Spacer(minLength: 0)
            Circle().fill(Theme.Place.stays).frame(width: 7, height: 7).accessibilityHidden(true)
            Text("Connected").font(.system(size: 13)).foregroundStyle(Theme.secondaryText).fixedSize()
            if provider == .custom { IconButton(title: "Change the address", systemImage: "pencil") { onConnect(.custom) } }
            IconButton(title: "Disconnect \(provider.name) and forget its key", systemImage: "trash") { store.disconnect(provider) }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 56)
        ForEach(store.models(of: provider)) { model in
            Theme.rule.frame(height: 1)
            ChoiceRow(isUsed: store.defaultModel == .online(model), isEnabled: true, onSelect: { store.use(.online(model)) }) {
                Text(model.title).font(.system(size: 14)).foregroundStyle(Theme.text).lineLimit(1)
            } side: {
                PlaceBadge(provider: provider)
            }
        }
    }

    private func offer(_ provider: Provider) -> some View {
        HStack(spacing: 12) {
            ProviderMark(provider: provider)
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    name(provider)
                    Text(provider == .custom ? "OpenAI-compatible" : provider.models.first?.title ?? "")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.secondaryText)
                        .lineLimit(1)
                }
                PlaceBadge(provider: provider)
            }
            Spacer(minLength: 0)
            Button(provider == .custom ? "Add" : "Connect") { onConnect(provider) }
                .buttonStyle(OutlineButtonStyle())
                .accessibilityLabel(provider == .custom ? "Add a custom endpoint" : "Connect \(provider.title)")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func name(_ provider: Provider) -> some View {
        Text(provider == .custom ? "Custom endpoint" : provider.title)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(Theme.text)
            .fixedSize()
    }
}
#endif
