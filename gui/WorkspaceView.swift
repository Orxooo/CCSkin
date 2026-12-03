// Copyright (C) 2026 Orxooo
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import AppKit

// The workspace owns presentation only. Model remains the sole owner of CLI work.
enum WorkspaceTab: String, CaseIterable, Identifiable {
    case overview, fonts, code, background, themes, mods, logs
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .overview: "square.grid.2x2"
        case .fonts: "textformat"
        case .code: "curlybraces"
        case .background: "circle.lefthalf.filled"
        case .themes: "square.stack.3d.up"
        case .mods: "puzzlepiece.extension"
        case .logs: "list.bullet.rectangle"
        }
    }
    func title(_ lang: Lang) -> String {
        switch (self, lang) {
        case (.overview, .zh): "概览"
        case (.fonts, .zh): "字体"
        case (.code, .zh): "代码"
        case (.background, .zh): "背景"
        case (.themes, .zh): "主题"
        case (.mods, .zh): "Mods"
        case (.logs, .zh): "日志"
        case (.overview, _): "Overview"
        case (.fonts, _): "Fonts"
        case (.code, _): "Code"
        case (.background, _): "Background"
        case (.themes, _): "Themes"
        case (.mods, _): "Mods"
        case (.logs, _): "Logs"
        }
    }
}

enum WorkspaceCommand: Hashable { case doctor, open, restore, help, about }

struct WorkspaceView: View {
    @StateObject var model = Model()
    @StateObject var mods = ModsStore()
    @StateObject var updates = UpdateWatcher()
    @StateObject var backgroundPicker = WorkspaceBackgroundPicker()
    @ObservedObject var copy = Copy.shared
    @State var tab: WorkspaceTab = .overview
    @State var showHelp = false
    @State var showApplyConfirm = false
    @State var showNeedsQuit = false
    @State var showRestoreConfirm = false
    @State var showTestConfirm = false
    @State var showRemoveConfirm = false
    @State var showApplying = false
    @State var showSuccess = false
    @State var showDetails = false
    @State var themeDraft: WorkspaceThemeDraft?
    @State var deleteTheme: ThemeDocument?
    @State var previewDark = false
    @State var includeStyleChanges = false
    @State var applyingSelection = false
    @State var permissionGranted: Bool?
    @State var selectedCodeRegion: CodeRegion = .reply
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.openWindow) var openWindow
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Namespace var navigationSelection
    @Namespace var previewSelection

    var ink: Color { WorkspaceDesign.ink(colorScheme) }
    let accent = WorkspaceDesign.accent
    var quiet: Color { WorkspaceDesign.canvas(colorScheme) }
    var surface: Color { WorkspaceDesign.surface(colorScheme) }
    var motion: Animation? { reduceMotion ? nil : .smooth(duration: 0.26) }
    var lang: Lang { copy.effective }

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 6) {
                ForEach(WorkspaceTab.allCases) { item in
                    Button { withAnimation(motion) { tab = item } } label: {
                        HStack(spacing: 10) {
                            Image(systemName: item.symbol)
                                .frame(width: 20, height: 20)
                                .accessibilityHidden(true)
                            Text(item.title(lang))
                                .lineLimit(1)
                        }
                            .font(.system(size: 14, weight: tab == item ? .semibold : .medium))
                            .foregroundStyle(tab == item ? accent : ink.opacity(0.75))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16).frame(height: 44)
                            .background {
                                if tab == item {
                                    RoundedRectangle(cornerRadius: 14).fill(accent.opacity(0.11))
                                        .matchedGeometryEffect(id: "selected-tab", in: navigationSelection)
                                }
                            }
                            .contentShape(RoundedRectangle(cornerRadius: 14))
                    }.buttonStyle(.plain).focusEffectDisabled()
                        .accessibilityLabel(item.title(lang))
                        .accessibilityAddTraits(tab == item ? .isSelected : [])
                }
                Spacer()
            }
            .padding(.horizontal, 10).padding(.top, 16)
            .animation(motion, value: tab)
            .navigationSplitViewColumnWidth(min: 180, ideal: 205)
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 9) {
                    Image(nsImage: NSApplication.shared.applicationIconImage)
                        .resizable().frame(width: 27, height: 27)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("CC#Skin").font(.system(size: 12, weight: .semibold))
                        Text("V\(Updater.version)")
                            .font(.system(size: 10)).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(14)
            }
        } detail: {
            GeometryReader { geometry in
                // Both rails use the same parent width and leading edge. Reserve a stable
                // scrollbar lane so AppKit's changing scroller style cannot shift either rail.
                let lane = NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy)
                let available = max(0, geometry.size.width - 72 - lane)
                let railWidth = min(880, available)
                let railLeading = 36 + max(0, (available - railWidth) / 2)
            ZStack(alignment: .bottomLeading) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    heading
                    switch tab {
                    case .overview: overview
                    case .fonts: fonts
                    case .code: code
                    case .background: background
                    case .themes: themes
                    case .mods: ModsView(store:mods, zh:lang == .zh, locked:model.busy || applyingSelection)
                    case .logs: logs
                    }
                }
                .buttonStyle(WorkspaceActionStyle())
                .frame(width: railWidth, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, railLeading)
                .padding(.top, 30)
                .padding(.bottom, 132)
            }
            .id(tab)
            .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 8)))
            .background(quiet)
                HStack(spacing: 0) {
                    applyBar.frame(width: railWidth)
                    Spacer(minLength: 0)
                }
                .padding(.leading, railLeading)
                .padding(.bottom, 16)
            }
            .background(quiet)
            .animation(motion, value: tab)
            }
        }
        .frame(minWidth: 1040, minHeight: 640)
        .tint(accent)
        .focusEffectDisabled()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                HStack(spacing: 12) {
                    WorkspaceDropdown<WorkspaceCommand?>(title: l("更多操作", "More actions"),
                        selection: Binding(get: { nil }, set: { command in
                            switch command {
                            case .doctor: model.doctor(); tab = .logs
                            case .open: model.openTarget()
                            case .restore: showRestoreConfirm = true
                            case .help: showHelp = true
                            case .about: openWindow(id: "about")
                            case nil: break
                            }
                        }), options: [
                            WorkspaceOption(value: .doctor, title: t("action.doctor")),
                            WorkspaceOption(value: .open, title: t("action.open")),
                            WorkspaceOption(value: .restore, title: t("action.restore"),
                                enabled: !model.busy && model.exists(model.target), destructive: true),
                            WorkspaceOption(value: .help, title: t("help.title")),
                            WorkspaceOption(value: .about, title: t("about.title"))
                        ], symbol: "ellipsis").frame(width: 62).id("workspace-actions").accessibilityLabel(l("更多操作", "More actions"))

                    WorkspaceDropdown(title: l("界面语言", "Interface language"), selection: $copy.lang,
                        options: Lang.allCases.map { WorkspaceOption(value: $0, title: languageTitle($0)) },
                        symbol: "character.bubble").frame(width: 62).id("workspace-language").accessibilityLabel(l("界面语言", "Interface language"))
                }
                .frame(width: 136, height: 38)
                .accessibilityElement(children: .contain)
            }.sharedBackgroundVisibility(.hidden)
        }
        .disabled(applyingSelection || mods.busy)
        .onAppear {
            model.loadFonts()
            model.loadConfig()
            model.loadThemes()
            model.refreshAll()
            updates.checkIfDue()
        }
        .onChange(of: model.appMgmtDenied) { _, denied in
            if denied { tab = .overview }
        }
        .onChange(of: model.target) { _, _ in
            permissionGranted = nil
            model.appMgmtDenied = false
        }
        .alert(l("应用到正式 Claude？", "Apply to the main Claude?"), isPresented: $showApplyConfirm) {
            Button(t("sheet.cancel"), role: .cancel) {}
            Button(t("sheet.apply.go")) { runSelectedChanges() }
        } message: {
            Text(l("将先执行所选 Mods 更改，再备份 Claude、修改样式并重新签名。Mods 已完成的更改独立保留。重新签名后 Claude 自带的自动更新可能失效，更新 Claude 前请先还原。", "Selected Mods changes run first, followed by the Claude backup, style patch and signing. Completed Mods changes are kept independently. Signing can stop Claude's built-in updates; restore before updating Claude."))
        }
        .alert(l("请先退出 Claude", "Quit Claude first"), isPresented: $showNeedsQuit) {
            Button(l("知道了", "OK"), role: .cancel) {}
        } message: {
            Text(l("从 Claude 菜单选择“退出 Claude”，再点击“应用设置”。只关闭窗口不会退出应用。", "Choose Quit Claude from the Claude menu, then apply settings again. Closing the window does not quit the app."))
        }
        .alert(t("sheet.restore.title"), isPresented: $showRestoreConfirm) {
            Button(t("sheet.cancel"), role: .cancel) {}
            Button(t("action.restore"), role: .destructive) { model.uninstall(); tab = .logs }
        } message: { Text(t("sheet.restore.body", ["{target}": model.target.label])) }
        .alert(t("sheet.create.title"), isPresented: $showTestConfirm) {
            Button(t("sheet.cancel"), role: .cancel) {}
            Button(model.exists(.testCopy) ? t("target.rebuild") : t("target.create")) {
                model.rebuildTestCopy(); tab = .logs
            }
        } message: { Text(t("sheet.create.body")) }
        .alert(t("sheet.delete.title"), isPresented: $showRemoveConfirm) {
            Button(t("sheet.cancel"), role: .cancel) {}
            Button(t("sheet.delete.ok"), role: .destructive) {
                model.target = .production
                model.removeTestCopy(); tab = .logs
            }
        } message: { Text(t("sheet.delete.body")) }
        .alert(t("sheet.restart.title"), isPresented: $showSuccess) {
            Button(t("sheet.ok")) {}
        } message: { Text(t("sheet.restart.body")) }
        .sheet(item: $themeDraft) { draft in WorkspaceThemeNameSheet(model: model, draft: draft) }
        .alert(l("删除主题？", "Delete theme?"), isPresented: Binding(get: { deleteTheme != nil }, set: { if !$0 { deleteTheme = nil } })) {
            Button(t("sheet.cancel"), role: .cancel) { deleteTheme = nil }
            Button(l("删除", "Delete"), role: .destructive) {
                if let theme = deleteTheme { model.deleteTheme(theme) }; deleteTheme = nil
            }
        } message: { Text(deleteTheme?.name ?? "") }
        .sheet(isPresented: $showApplying) { applyingSheet }
        .sheet(isPresented: $showHelp) { helpSheet }
    }

    var heading: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(tab.title(lang))
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundStyle(ink)
                Text(subtitle)
                    .font(.system(size: 14)).foregroundStyle(.secondary)
            }
            Spacer()
            if tab != .overview && tab != .mods {
                WorkspaceDropdown(title: l("目标", "Target"), selection: Binding(
                    get: { model.target },
                    set: { model.target = $0; model.refresh($0) }
                ), options: availableTargets.map { WorkspaceOption(value: $0, title: $0.label) })
                .frame(width: 180)
            }
        }
    }

    var subtitle: String {
        switch tab {
        case .overview: l("先选目标，再调整显示效果。", "Choose an app, then shape how it looks.")
        case .fonts: l("正文、标题与界面字体，各自清楚可控。", "Tune text, titles and interface type.")
        case .code: l("代码使用自己的字形与比例。", "Give code its own type and scale.")
        case .background: l("浅色与深色，保持整套配色协调。", "Coordinate light and dark appearances.")
        case .themes: l("保存喜欢的组合，在不同工作场景间切换。", "Save your favorite styles and switch between workflows.")
        case .mods: l("发现现成扩展，通过官方插件系统安装和管理。", "Discover community extensions and manage them through the official plugin system.")
        case .logs: l("查看当前状态与本次运行记录。", "Review status and the current session.")
        }
    }

    var availableTargets: [Target] {
        model.customAppPath.isEmpty ? [.production, .testCopy] : [.production, .testCopy, .custom]
    }

    func languageTitle(_ choice: Lang) -> String {
        switch choice {
        case .auto: t("about.lang.auto")
        case .zh: "简体中文"
        case .en: "English"
        }
    }

    var applyBar: some View {
        Group {
            if tab == .mods { modsApplyBar }
            else { styleApplyBar }
        }
    }

    var styleApplyBar: some View {
        HStack(spacing: 16) {
            Image(systemName: model.hasUnapplied ? "circle.dotted" :
                    model.current.patched ? "checkmark" : "square.dashed")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 42, height: 42)
                .background(accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 3) {
                Text(model.hasUnapplied ? l("有设置尚未应用", "Changes are ready to apply") :
                        l("当前目标", "Current target"))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(model.hasUnapplied ? accent : .secondary)
                Text(model.target.label)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ink)
            }
            Spacer()
            Button { beginApply() } label: {
                Label(l("应用设置", "Apply changes"), systemImage: "arrow.down.to.line.compact")
                    .frame(minWidth: 130)
            }
            .buttonStyle(WorkspaceActionStyle(prominent: true))
            .help(t(model.current.patched ? "action.reapply" : "action.apply",
                    ["{target}": model.target.label]))
            .disabled(model.busy || mods.busy || applyingSelection || !styleEligible)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(surface)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(ink.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: .black.opacity(colorScheme == .dark ? 0.24 : 0.10), radius: 20, y: 8)
        .animation(motion, value: model.hasUnapplied)
    }

    var modsApplyBar: some View {
        HStack(spacing:14) {
            VStack(alignment:.leading, spacing:5) {
                Text(l("\(mods.queue.count) 项 Mods 更改", "\(mods.queue.count) Mods changes"))
                    .font(.system(size:14, weight:.semibold))
                Toggle(l("同时应用样式到 \(model.target.label)", "Also apply styles to \(model.target.label)"), isOn:$includeStyleChanges)
                    .toggleStyle(.checkbox).font(.system(size:11)).disabled(model.busy || mods.busy || applyingSelection)
            }
            Spacer()
            if applyingSelection || mods.busy { ProgressView().controlSize(.small) }
            Button { beginApply() } label: {
                Label(l("应用所选更改", "Apply selected changes"), systemImage:"arrow.down.to.line.compact")
            }.buttonStyle(WorkspaceActionStyle(prominent:true))
                .disabled(model.busy || mods.busy || applyingSelection ||
                    (mods.queue.isEmpty && !includeStyleChanges) ||
                    (!mods.queue.isEmpty && !mods.canMutate) ||
                    (includeStyleChanges && !styleEligible))
        }
        .padding(18).background(surface, in:RoundedRectangle(cornerRadius:20))
        .overlay(RoundedRectangle(cornerRadius:20).strokeBorder(ink.opacity(0.08)))
        .shadow(color:.black.opacity(colorScheme == .dark ? 0.24 : 0.10), radius:20, y:8)
    }

    // MARK: Actions and sheets

    func chooseCustomApp() {
        let picker = NSOpenPanel()
        picker.canChooseDirectories = false
        picker.canChooseFiles = true
        picker.allowedContentTypes = [.applicationBundle]
        picker.directoryURL = URL(fileURLWithPath: "/Applications")
        picker.message = t("target.choose.msg")
        guard picker.runModal() == .OK, let url = picker.url else { return }
        model.customAppPath = url.path
        model.target = .custom
        model.refresh(.custom)
    }

    func beginApply() {
        if (tab != .mods || includeStyleChanges) && model.targetRunning { showNeedsQuit = true; return }
        if (tab != .mods || includeStyleChanges) && model.target == .production { showApplyConfirm = true }
        else { runSelectedChanges() }
    }

    var styleEligible: Bool {
        model.exists(model.target) && model.appearanceValid && (model.current.canApply || model.hasUnsavedChanges)
    }

    func runSelectedChanges() {
        guard !applyingSelection && !model.busy && !mods.busy else { return }
        let applyStyles = tab != .mods || includeStyleChanges
        let selectedTarget = model.target
        let selectedStyle = model.settingsSnapshot
        // Other pages apply styles only; the Mods queue remains explicitly selected on its own page.
        let applyMods = tab == .mods && !mods.queue.isEmpty
        applyingSelection = true
        Task {
            if applyMods {
                let ok = await mods.apply()
                if !ok { applyingSelection = false; return }
                if applyStyles {
                    model.log = String((model.log + "\nMods\n" + mods.log + "\n/reload-plugins\n").suffix(250_000))
                }
            }
            if applyStyles {
                guard model.target == selectedTarget && model.settingsSnapshot == selectedStyle && styleEligible else {
                    mods.error = l("样式、目标或可应用状态在执行期间改变，请确认后重新应用。", "The style, target or apply eligibility changed during the operation. Review it and apply again.")
                    applyingSelection = false; tab = .mods; return
                }
                runApply()
            }
            applyingSelection = false
        }
    }

    func chooseClassicPreset() {
        model.scope = "cjk"
        model.fontFamily = ClassicPreset.font
        model.fontScale = ClassicPreset.scale
        model.bgColor = ClassicPreset.bg
        model.fontMono = ""
        model.fontMonoScale = 100
        model.codeSettings = Dictionary(uniqueKeysWithValues:
            CodeRegion.allCases.map { ($0, CodeRegionSetting()) })
        model.fontScaleUI = 100
        model.latinScope = "all"
        model.mode = "auto"
        model.appearance = StyleSchema.extraDefaults
    }

    func runApply() {
        guard !model.targetRunning else { showNeedsQuit = true; return }
        showApplying = true
        model.install { ok in
            showApplying = false
            tab = .logs
            if ok {
                model.openTarget()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { showSuccess = true }
            }
        }
    }

    var applyingSheet: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                ProgressView()
                Text(t("sheet.applying.title")).font(.system(size: 18, weight: .semibold))
            }
            Text(model.busyLabel).font(.system(size: 12)).foregroundStyle(.secondary)
            ScrollView {
                Text(model.log.isEmpty ? "…" : model.log)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(15)
            }
            .font(.system(size: 11, design: .monospaced))
            .frame(height: 180)
            .background(Color(hex: 0x1C2229).opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
            Text(t("sheet.applying.keychain"))
                .font(.system(size: 11.5)).foregroundStyle(.secondary)
        }
        .padding(25).frame(width: 520)
        .interactiveDismissDisabled()
    }

    var helpSheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(t("help.title"))
                        .font(.system(size: 24, weight: .semibold))
                    Text(l("按顺序完成设置，应用后在 Claude 中查看效果。",
                           "Set up your preferences, then check the result in Claude."))
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer()
                Button { showHelp = false } label: { Image(systemName: "xmark") }.buttonStyle(.plain).focusEffectDisabled()
            }
            .padding(.horizontal, 27).padding(.top, 25).padding(.bottom, 20)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    ForEach(helpSteps.indices, id: \.self) { step in
                        HStack(alignment: .top, spacing: 15) {
                            Text(String(format: "%02d", step + 1))
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundStyle(accent)
                                .frame(width: 28, alignment: .leading)
                            VStack(alignment: .leading, spacing: 7) {
                                Text(helpSteps[step].0)
                                    .font(.system(size: 14, weight: .semibold))
                                Text(helpSteps[step].1)
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
                .padding(27)
            }
            .frame(height: 350)
            Divider()
            HStack {
                Text(l("测试副本使用独立的新配置，不复制正式 Claude 的登录或会话。",
                       "A test copy uses a fresh profile without copying sign-in or sessions from the main Claude."))
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                Spacer()
                Button(t("sheet.ok")) { showHelp = false }
                    .buttonStyle(WorkspaceActionStyle(prominent: true))
            }
            .padding(.horizontal, 27).padding(.vertical, 16)
        }
        .frame(width: 620)
    }

    var helpSteps: [(String, String)] {
        [
            (l("检测权限", "Check access"),
             l("在“概览”点击“检测权限”，首次检测可能弹出授权请求。授权由 macOS 保存。若访问被拒绝，按提示前往“App 管理”设置，再重新检测。",
               "Choose Check access in Overview. The first check may ask for approval, which macOS saves. If access is denied, open App Management settings and check again.")),
            (l("选择目标", "Choose a target"),
             l("先选正式 Claude，或创建测试 Claude 副本验证效果。测试副本使用独立应用和配置目录。",
               "Select the main Claude or create a test copy to check the result. The copy has a separate app and profile.")),
            (l("调整样式", "Tune the appearance"),
             l("在“字体”“代码”“背景”页面调整。预览仅供参考，修改需要点击底部“应用设置”才会写入所选应用。",
               "Use Fonts, Code, and Background. Previews are local; choose Apply changes at the bottom to update the selected app.")),
            (l("应用与还原", "Apply and restore"),
             l("应用前会备份并确认正式版目标；进度见“日志”。Claude 更新后可再次点击“应用设置”。“更多操作”中可还原。",
               "The app backs up before applying and confirms main-app changes. See Logs for progress, apply again after Claude updates, or restore from More actions."))
        ]
    }
}
