#if os(macOS)
import SwiftUI

struct SettingsView: View {
    let store: ModelStore
    let shortcuts: ShortcutStore
    let updates: UpdateStore
    let history: HistoryStore
    let uninstall: UninstallStore
    let permissions: PermissionStore

    var body: some View {
        ScrollViewReader { reader in
            ScrollView { sections }
                // The menu bar can start a check, so bring the answer into view.
                .onChange(of: updates.state, initial: true) { _, state in
                    if state != .idle { reader.scrollTo("updates", anchor: .bottom) }
                }
        }
        .onDisappear(perform: updates.forget)
    }

    private var sections: some View {
        VStack(alignment: .leading, spacing: 0) {
            title("Dictation")
            HStack {
                Text("Language").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                Spacer()
                LanguagePicker(selection: store.language, onSelect: store.choose)
            }
            .padding(.top, 14)
            if let notice = store.errorMessage ?? store.mismatch { Notice(text: notice).padding(.top, 12) }

            Text("Speech models")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.text)
                .padding(.top, 18)
                .padding(.bottom, 8)
            VStack(spacing: 0) {
                ForEach(store.available) { model in
                    ModelRow(store: store, model: model)
                    if model != store.available.last { Theme.rule.frame(height: 1) }
                }
            }
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.rule) }

            title("Permissions").padding(.top, 26)
            PermissionRows(store: permissions).padding(.top, 8)

            title("Shortcuts").padding(.top, 26)
            shortcutRow("Start and finish") { ShortcutRecorder(store: shortcuts) }.padding(.top, 10)
            shortcutRow("Cancel") { KeyCaps(shortcut: .escape) }
            if let problem = shortcuts.problem { Notice(text: problem).padding(.top, 4) }

            title("History").padding(.top, 26)
            HistorySettings(store: history).padding(.top, 10)

            title("Privacy").padding(.top, 26)
            Text("Models run on this Mac and your voice never leaves it. Dito only goes online when you download a model or check for updates.")
                .font(.system(size: 14))
                .lineSpacing(3)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)

            title("Updates").padding(.top, 26)
            UpdateRow(store: updates).padding(.top, 6).id("updates")

            title("Uninstall").padding(.top, 26)
            UninstallRow(store: uninstall).padding(.top, 6).padding(.bottom, 22)
        }
        .padding(EdgeInsets(top: 18, leading: 22, bottom: 0, trailing: 22))
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(Theme.text)
            .accessibilityAddTraits(.isHeader)
    }

    private func shortcutRow(_ action: String, @ViewBuilder keys: () -> some View) -> some View {
        HStack {
            Text(action).foregroundStyle(Theme.text)
            Spacer()
            keys()
        }
        .font(.system(size: 14))
        .frame(height: 40)
    }
}
#endif
