// SPDX-License-Identifier: GPL-3.0-or-later

import AppKit
import KeyboardShortcuts
import SwiftUI

/// The Clipboard tab (#45): a search field and Clear button over the list,
/// with pinned items in their own section on top. Click a row to copy it
/// back; hover for its pin, right-click for Pin and Delete.
struct ClipboardTabView: View {
    @Bindable var model: ClipboardModel

    var body: some View {
        VStack(spacing: Spacing.s) {
            HStack(spacing: Spacing.s) {
                SearchField(text: $model.query)
                ClearHistoryButton(count: model.entries.filter { !$0.isPinned }.count, clear: model.actions.clearUnpinned)
            }
            let rows = model.visible
            if rows.isEmpty {
                Text(model.entries.isEmpty ? "Nothing copied yet. Copy something and it will show up here." : "No matches.")
                    .font(IslandFont.subtitle)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 72)
            } else {
                let pinned = rows.filter(\.isPinned)
                let recent = rows.filter { !$0.isPinned }
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if !pinned.isEmpty {
                            SectionLabel(title: "Pinned", symbol: "pin.fill")
                            ForEach(pinned) { ClipboardRow(entry: $0, model: model) }
                            if !recent.isEmpty { SectionLabel(title: "Recent", symbol: "clock") }
                        }
                        ForEach(recent) { ClipboardRow(entry: $0, model: model) }
                    }
                }
                .scrollIndicators(.hidden)
                .frame(height: 96)
            }
        }
    }
}

/// A quiet heading over the pinned and recent items.
private struct SectionLabel: View {
    let title: String
    let symbol: String

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.secondary)
            .labelStyle(.titleAndIcon)
            .padding(.horizontal, Spacing.xs)
            .padding(.top, Spacing.xs)
            .padding(.bottom, 2)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Clears everything that isn't pinned. The first click asks ("Clear 12?"),
/// the second clears; it forgets the question after a few seconds.
private struct ClearHistoryButton: View {
    let count: Int
    let clear: () -> Void

    @State private var confirming = false
    @State private var resetTask: Task<Void, Never>?

    var body: some View {
        Button {
            if confirming {
                resetTask?.cancel()
                confirming = false
                clear()
            } else {
                confirming = true
                resetTask?.cancel()
                resetTask = Task { @MainActor in
                    try? await Task.sleep(for: .seconds(3))
                    guard !Task.isCancelled else { return }
                    withAnimation(.snappy) { confirming = false }
                }
            }
        } label: {
            Label(confirming ? "Clear \(count)?" : "Clear", systemImage: "trash")
                .font(.system(size: 11, weight: .medium))
                .labelStyle(.titleAndIcon)
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.glass)
        .tint(confirming ? .red : nil)
        .controlSize(.small)
        .disabled(count == 0)
        .animation(.snappy, value: confirming)
        .help("Clear the history. Pinned items stay.")
        .accessibilityLabel(confirming ? "Confirm clearing \(count) items" : "Clear history")
        .accessibilityHint("Pinned items stay")
        .onDisappear {
            resetTask?.cancel()
            confirming = false
        }
    }
}

private struct SearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Search", text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 12))
            if !text.isEmpty {
                Button("Clear Search", systemImage: "xmark.circle.fill") { text = "" }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, Spacing.s)
        .padding(.vertical, 5)
        .background(.white.opacity(0.1), in: Capsule())
        .accessibilityElement(children: .contain)
    }
}

private struct ClipboardRow: View {
    let entry: ClipboardEntry
    let model: ClipboardModel

    @State private var hovering = false

    var body: some View {
        // The pin sits beside the row's button, not inside it, so it gets its own clicks.
        HStack(spacing: 0) {
            copyButton
            pinButton
        }
        .padding(.trailing, Spacing.xs)
        .onHover { hovering = $0 }
    }

    /// Always takes its room, so rows don't shift when it appears on hover.
    private var pinButton: some View {
        let shown = hovering || entry.isPinned
        return Button(entry.isPinned ? "Unpin" : "Pin", systemImage: entry.isPinned ? "pin.fill" : "pin") {
                model.actions.togglePin(entry.id)
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.plain)
            .font(.system(size: 10))
            .foregroundStyle(entry.isPinned ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
            .frame(width: 20, height: 20)
            .contentShape(.rect)
            .contentTransition(.symbolEffect(.replace))
            .help(entry.isPinned ? "Unpin" : "Pin")
            .accessibilityHidden(true)
            .opacity(shown ? 1 : 0)
            .allowsHitTesting(shown)
    }

    private var copyButton: some View {
        Button { model.actions.copy(entry.id) } label: {
            HStack(spacing: Spacing.s) {
                leading
                    .frame(width: 22, height: 22)
                Text(entry.preview)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let icon = model.icon(for: entry.sourceBundleID) {
                    Image(nsImage: icon)
                        .resizable()
                        .frame(width: 16, height: 16)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, 3)
            .padding(.horizontal, Spacing.xs)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAction(named: entry.isPinned ? "Unpin" : "Pin") { model.actions.togglePin(entry.id) }
        .contextMenu {
            Button(entry.isPinned ? "Unpin" : "Pin", systemImage: entry.isPinned ? "pin.slash" : "pin") { model.actions.togglePin(entry.id) }
            Button("Delete", systemImage: "trash", role: .destructive) { model.actions.delete(entry.id) }
        }
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint("Copies it back to the clipboard")
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder private var leading: some View {
        if let thumbnail = model.thumbnail(for: entry) {
            Image(nsImage: thumbnail)
                .resizable()
                .scaledToFill()
                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        } else {
            Image(systemName: entry.kind.symbol)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
        }
    }

    private var accessibilityLabel: String {
        let kind: String = switch entry.kind {
        case .text: "Text"
        case .url: "Link"
        case .file: "File"
        case .image: "Image"
        }
        let pinned = entry.isPinned ? ", pinned" : ""
        return "\(kind)\(pinned): \(entry.preview)"
    }
}

// MARK: Settings

struct ClipboardSettingsPane: View {
    @Bindable var settings: ClipboardSettings
    let registry: ModuleRegistry

    private var module: ClipboardModule? { registry.module(ClipboardModule.descriptor.id) as? ClipboardModule }

    var body: some View {
        Form {
            Section {
                Picker("History length", selection: $settings.historyLength) {
                    ForEach(ClipboardSettings.lengthChoices, id: \.self) { Text("\($0) items").tag($0) }
                }
                Toggle("Clear history when Notched quits", isOn: $settings.clearOnQuit)
                Button("Clear History", role: .destructive) { module?.clearHistory() }
                    .disabled(module == nil)
            } footer: {
                Text("Pinned items don't count toward the length and are kept when the history is cleared.")
            }

            Section {
                Toggle("Open with a keyboard shortcut", isOn: $settings.hotkeyEnabled)
                if settings.hotkeyEnabled {
                    KeyboardShortcuts.Recorder("Shortcut", name: .clipboardHistory)
                }
            } header: {
                Text("Shortcut")
            } footer: {
                Text("You can always open the history from the Clipboard tab or the Notched menu.")
            }

            Section {
                ForEach(settings.excludedApps, id: \.self) { bundleID in
                    LabeledContent(Self.name(for: bundleID)) {
                        Button("Remove", systemImage: "minus.circle") { settings.excludedApps.removeAll { $0 == bundleID } }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                    }
                }
                Button("Add App…", systemImage: "plus") { addApp() }
            } header: {
                Text("Never record copies from")
            } footer: {
                Text("This uses the app that was in front when you copied, so it can miss a copy made by a background app.")
            }

            Section {
                LabeledContent("Skipped always", value: "Items password managers mark as secret")
                LabeledContent("Not kept", value: "Text over 100 KB, images over 5 MB")
                LabeledContent("Stored", value: "On this Mac, in Application Support")
            } header: {
                Text("Privacy")
            } footer: {
                Text("The history is saved as plain files only you can read; it isn't encrypted, so don't copy anything you wouldn't want on disk, and use the exclusions or Clear on quit. Contents are never written to logs. macOS may ask whether Notched can read the clipboard; allow it, or the history stays empty. Notched never pastes for you.")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Clipboard")
        .onChange(of: settings.historyLength) { module?.settingsChanged() }
        .onChange(of: settings.excludedApps) { module?.settingsChanged() }
        .onChange(of: settings.clearOnQuit) { module?.settingsChanged() }
        .onChange(of: settings.hotkeyEnabled) { module?.settingsChanged() }
    }

    private static func name(for bundleID: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return bundleID }
        return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url, let id = Bundle(url: url)?.bundleIdentifier,
              !settings.excludedApps.contains(id) else { return }
        settings.excludedApps.append(id)
    }
}
