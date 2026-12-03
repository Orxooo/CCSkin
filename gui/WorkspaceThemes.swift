// Copyright (C) 2026 Orxooo
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import AppKit

extension WorkspaceView {
    // MARK: Themes

    var themes: some View {
        VStack(alignment: .leading, spacing: 24) {
            readingPreview
            HStack(spacing: 12) {
                Button(l("保存当前主题", "Save current theme")) {
                    model.themeError = false; themeDraft = WorkspaceThemeDraft(name: model.uniqueThemeName(l("我的主题", "My theme")))
                }.buttonStyle(WorkspaceActionStyle(prominent: true))
                Button(l("导入", "Import")) { model.importTheme() }.buttonStyle(WorkspaceActionStyle())
                Button(l("导出当前设置", "Export current settings")) {
                    model.exportTheme(ThemeDocument(name: l("当前主题", "Current theme"), settings: model.settingsSnapshot))
                }.buttonStyle(WorkspaceActionStyle())
                Spacer()
            }
            Text(l("分享文件只包含字体、字号、排版和配色。载入主题后仍需点击“应用设置”。", "Shared files contain fonts, scale, typography and colors. Load a theme, then choose Apply settings."))
                .font(.callout).foregroundStyle(.secondary)
            if !model.themeMessage.isEmpty {
                alertStrip(model.themeError ? "exclamationmark.triangle" : "checkmark.circle", l("主题", "Themes"), model.themeMessage, color: model.themeError ? .red : accent)
            }
            if !model.missingStyleFonts.isEmpty {
                alertStrip("textformat", l("部分字体未安装", "Some fonts are missing"), model.missingStyleFonts.joined(separator: "、"), color: accent)
            }
            VStack(alignment: .leading, spacing: 14) {
                sectionTitle(l("推荐起点", "Starting points"), symbol: "sparkles")
                HStack(spacing: 12) {
                    ForEach(Array(model.recommendedThemes.enumerated()), id: \.element.id) { index, theme in
                        let selected = theme.settings == model.settingsSnapshot
                        Button { withAnimation(motion) { model.selectTheme(theme) } } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: ["text.book.closed", "curlybraces", "textformat.size"][index])
                                    .font(.system(size: 20, weight: .light)).foregroundStyle(accent).frame(width: 26)
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(theme.name).font(.system(size: 14, weight: .semibold)).foregroundStyle(ink)
                                    Text([l("舒展行距 · 暖色底色", "Roomy text · Warm palette"),
                                          l("等宽字形 · 清晰 Diff", "Monospace · Clear diffs"),
                                          l("大字阅读 · 清晰界面", "Larger text · Clear UI")][index])
                                        .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(20).frame(maxWidth: .infinity, minHeight: 96, alignment: .leading)
                            .background(selected ? accent.opacity(0.10) : surface, in: RoundedRectangle(cornerRadius: 24))
                            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(selected ? accent.opacity(0.45) : ink.opacity(0.06)))
                            .contentShape(RoundedRectangle(cornerRadius: 24))
                        }.buttonStyle(.plain).focusEffectDisabled().accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }
            sectionTitle(l("已保存主题", "Saved themes"), symbol: "square.stack.3d.up")
            if model.themes.isEmpty {
                panel {
                    Text(l("把当前组合保存成第一个主题。", "Save your current settings as your first theme."))
                        .font(.system(size: 14)).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading).frame(minHeight: 96)
                }
            }
            ForEach(model.themes) { theme in
                panel {
                    HStack(spacing: 16) {
                        let selected = theme.settings == model.settingsSnapshot
                        Image(systemName: selected ? "checkmark.circle.fill" : "circle.lefthalf.filled").foregroundStyle(accent)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(theme.name).font(.system(size: 15, weight: .semibold))
                            Text(theme.settings["font"] ?? "").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button(selected ? l("已载入", "Loaded") : l("载入", "Load")) { withAnimation(motion) { model.selectTheme(theme) } }
                            .buttonStyle(WorkspaceActionStyle()).disabled(selected)
                        WorkspaceDropdown<WorkspaceThemeAction?>(title: l("主题操作", "Theme actions"),
                            selection: Binding(get: { nil }, set: { action in
                                switch action {
                                case .rename: model.themeError = false; themeDraft = WorkspaceThemeDraft(name: theme.name, replacing: theme.name)
                                case .duplicate: model.duplicateTheme(theme)
                                case .export: model.exportTheme(theme)
                                case .delete: deleteTheme = theme
                                case nil: break
                                }
                            }), options: [
                                WorkspaceOption(value: .rename, title: l("重命名", "Rename")),
                                WorkspaceOption(value: .duplicate, title: l("复制", "Duplicate")),
                                WorkspaceOption(value: .export, title: l("导出", "Export")),
                                WorkspaceOption(value: .delete, title: l("删除", "Delete"), destructive: true)
                            ], symbol: "ellipsis").frame(width: 62).accessibilityLabel(theme.name + l("主题操作", " theme actions"))
                    }
                    .padding(.vertical, 20).frame(minHeight: 96)
                }
            }
        }
        .disabled(model.busy)
    }
}

enum WorkspaceThemeAction: Hashable { case rename, duplicate, export, delete }

struct WorkspaceThemeDraft: Identifiable {
    let id = UUID()
    let name: String
    var replacing: String? = nil
}

struct WorkspaceThemeNameSheet: View {
    @ObservedObject var model: Model
    let draft: WorkspaceThemeDraft
    @State private var name: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    init(model: Model, draft: WorkspaceThemeDraft) {
        self.model = model; self.draft = draft; _name = State(initialValue: draft.name)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(draft.replacing == nil ? l("保存主题", "Save theme") : l("重命名主题", "Rename theme"))
                .font(.system(size: 22, weight: .semibold))
            TextField(l("主题名称", "Theme name"), text: $name).modifier(WorkspaceInputStyle())
            HStack {
                Spacer()
                Button(t("sheet.cancel")) { dismiss() }.buttonStyle(WorkspaceActionStyle())
                Button(l("保存", "Save")) { model.saveTheme(name: name, replacing: draft.replacing); if !model.themeError { dismiss() } }
                    .buttonStyle(WorkspaceActionStyle(prominent: true))
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || name.count > 60)
            }
            if model.themeError { Text(model.themeMessage).font(.caption).foregroundStyle(.red) }
        }.padding(28).frame(width: 420).background(WorkspaceDesign.surface(scheme))
    }
}
