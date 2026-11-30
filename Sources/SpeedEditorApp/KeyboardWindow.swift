import SwiftUI
import SpeedEditorCore

/// The Speed Editor drawn roughly as it looks, with each key's current function.
struct KeyboardWindow: View {
    @ObservedObject var model: AppModel

    private let left: [[SpeedEditorKey]] = [
        [.smartInsert, .append, .rippleOverwrite],
        [.closeUp, .placeOnTop, .sourceOverwrite],
        [.markIn, .markOut],
        [.trimIn, .trimOut, .roll],
        [.slipSource, .slipDestination, .transitionDuration],
        [.cut, .dissolve, .smoothCut],
    ]
    private let middle: [[SpeedEditorKey]] = [
        [.escape, .syncBin, .audioLevel, .fullView],
        [.transition, .split, .snap, .rippleDelete],
        [.cam7, .cam8, .cam9, .liveOverwrite],
        [.cam4, .cam5, .cam6, .videoOnly],
        [.cam1, .cam2, .cam3, .audioOnly],
        [.stopPlay],
    ]
    private let right: [[SpeedEditorKey]] = [[.source, .timeline], [.shuttle, .jog, .scroll]]

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                StatusBar(model: model)
                HStack(alignment: .top, spacing: 22) {
                    block(left)
                    block(middle)
                    VStack(spacing: 8) {
                        block(right)
                        Circle()
                            .fill(.quaternary)
                            .overlay(Circle().stroke(.secondary.opacity(0.4), lineWidth: 1))
                            .overlay(Text(L("Wheel") + "\n" + model.wheelMode.rawValue.uppercased()).font(.caption).multilineTextAlignment(.center))
                            .frame(width: 170, height: 170)
                            .padding(.top, 10)
                    }
                }
                Text(L("Click a key here, or press it on the Speed Editor while this window is in front."))
                    .font(.callout).foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
            .padding(20)
            Divider()
            KeyDetail(model: model)
                .frame(width: 360)
        }
    }

    private func block(_ rows: [[SpeedEditorKey]]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(rows.indices, id: \.self) { i in
                HStack(spacing: 6) {
                    ForEach(rows[i]) { key in
                        Button { model.selectedKey = key } label: {
                            KeyCap(key: key,
                                   action: model.profile.action(for: key),
                                   isStandard: model.profile.action(for: key).isSameFunction(as: model.profile.standardAction(for: key)),
                                   selected: model.selectedKey == key,
                                   held: model.heldKeys.contains(key),
                                   wide: key == .stopPlay)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(key.label)
                    }
                }
            }
        }
    }
}

struct KeyCap: View {
    let key: SpeedEditorKey
    let action: Action
    let isStandard: Bool
    let selected: Bool
    let held: Bool
    var wide = false

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(key.label).font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary)
            Text(action.displayTitle)
                .font(.system(size: 11))
                .lineLimit(4)
                .foregroundStyle(action.kind == .none ? .tertiary : .primary)
            Spacer(minLength: 0)
        }
        .padding(6)
        .frame(width: wide ? 312 : 96, height: 78, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 6).fill(fill))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(selected ? Color.accentColor : .secondary.opacity(0.3), lineWidth: selected ? 2.5 : 1))
        .contentShape(Rectangle())
        .help(key.label + ": " + action.displayTitle)
    }

    private var fill: Color {
        if held { return .orange.opacity(0.5) }
        if !isStandard { return .teal.opacity(0.22) }
        return Color(nsColor: .controlBackgroundColor)
    }
}

struct StatusBar: View {
    @ObservedObject var model: AppModel
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: model.statusSymbol)
            Text(model.statusText).bold()
            if let b = model.battery { Text(b.charging ? LF("Battery %d %% (charging)", b.percent) : LF("Battery %d %%", b.percent)).foregroundStyle(.secondary) }
            if !Resolve.hasAccessibility {
                Button(L("Grant permission (Accessibility)")) { Resolve.askForAccessibility() }
            }
            Spacer()
            Text(model.lastEvent).foregroundStyle(.secondary).lineLimit(1)
        }
    }
}

/// Right-hand panel: what the selected key does, and the list to pick a new function from.
struct KeyDetail: View {
    @ObservedObject var model: AppModel
    @State private var search = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let key = model.selectedKey {
                let action = model.profile.action(for: key)
                let standard = model.profile.standardAction(for: key)
                Text(key.label).font(.title2.bold())
                Text(action.displayTitle).font(.headline)
                if !action.isSameFunction(as: standard) {
                    HStack {
                        Text(LF("Default: %@", standard.displayTitle)).font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button(L("Reset")) { model.assign(standard, to: key) }
                    }
                }
                HStack {
                    Button(L("Try in Resolve")) { tryInResolve(action) }
                        .disabled(action.kind == .none)
                    Button(L("No function")) { model.assign(.unassigned, to: key) }
                }
                TextField(L("Search functions, e.g. marker or zoom"), text: $search)
                    .textFieldStyle(.roundedBorder)
                List {
                    ForEach(Catalog.categories) { cat in
                        let items = cat.actions.filter(matches)
                        if !items.isEmpty {
                            Section(cat.name) {
                                ForEach(items) { a in row(a, key: key, current: action) }
                            }
                        }
                    }
                    Section(LF("All menu items in Resolve (%d)", model.resolveMenuItems.count)) {
                        if model.resolveMenuItems.isEmpty {
                            Button(L("Load the menu items from Resolve")) { model.refreshResolveMenus() }
                                .disabled(!Resolve.isRunning)
                            if !Resolve.isRunning { Text(L("Start Resolve first.")).font(.caption) }
                        } else {
                            ForEach(model.resolveMenuItems.filter { search.isEmpty || $0.joined(separator: " ").localizedCaseInsensitiveContains(search) }.prefix(300), id: \.self) { path in
                                row(.resolveMenu(path), key: key, current: action)
                            }
                        }
                    }
                }
                .listStyle(.inset)
            } else {
                Text(L("Choose a key on the left.")).foregroundStyle(.secondary)
            }
            Divider()
            HStack {
                Text(L("Wheel speed in JOG"))
                Slider(value: Binding(get: { model.profile.jogSensitivity }, set: { model.setSensitivity($0) }), in: 0.25...4)
                Text(String(format: "%.2g×", model.profile.jogSensitivity)).monospacedDigit().frame(width: 36)
            }
            Text(model.menuCheck).font(.caption).foregroundStyle(.secondary)
            if !model.missingMenus.isEmpty {
                Text(L("Missing in your Resolve: ") + model.missingMenus.map { $0.joined(separator: " › ") }.joined(separator: ", "))
                    .font(.caption).foregroundStyle(.red)
            }
            Button(L("Reset all keys…")) { confirmResetAll() }
        }
        .padding(16)
        .onAppear { if Resolve.isRunning && model.resolveMenuItems.isEmpty { model.refreshResolveMenus() } }
    }

    private func matches(_ a: Action) -> Bool {
        search.isEmpty || a.displayTitle.localizedCaseInsensitiveContains(search) || (a.menuPath?.joined(separator: " ").localizedCaseInsensitiveContains(search) ?? false)
    }

    private func row(_ a: Action, key: SpeedEditorKey, current: Action) -> some View {
        Button { model.assign(a, to: key) } label: {
            HStack {
                Text(a.displayTitle)
                Spacer()
                if a.id == current.id { Image(systemName: "checkmark") }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func tryInResolve(_ action: Action) {
        guard Resolve.isRunning else { model.lastEvent = L("Resolve is not running"); return }
        Resolve.app?.activate()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { model.perform(action, from: model.selectedKey) }
    }

    private func confirmResetAll() {
        let alert = NSAlert()
        alert.messageText = L("Reset all keys?")
        alert.informativeText = L("All keys get their default functions back. Your own choices are lost.")
        alert.addButton(withTitle: L("Reset"))
        alert.addButton(withTitle: L("Cancel"))
        if alert.runModal() == .alertFirstButtonReturn { model.resetAll() }
    }
}
