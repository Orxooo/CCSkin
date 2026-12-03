// Copyright (C) 2026 Orxooo
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import AppKit

extension WorkspaceView {
    // MARK: Fonts

    var fonts: some View {
        VStack(alignment: .leading, spacing: 24) {
            typeSpecimen
            readingPreview
            typographyPanel
            HStack {
                Text(l("需要一个起点？", "Need a starting point?"))
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                Button(l("使用经典主题", "Use Classic theme")) { chooseClassicPreset() }
            .buttonStyle(WorkspaceActionStyle())
                Spacer()
            }
            sectionTitle(l("替换范围", "Replacement scope"), symbol: "textformat")
            panel {
                settingsRow(l("语言", "Languages"), subtitle: t("font.scope.desc")) {
                    WorkspaceDropdown(title: l("替换语言", "Replacement languages"), selection: $model.scope,
                        options: [WorkspaceOption(value: "cjk", title: t("font.scope.cjk")),
                                  WorkspaceOption(value: "latin", title: t("font.scope.latin")),
                                  WorkspaceOption(value: "both", title: t("font.scope.both"))]).frame(width: 220)
                }
                if model.replacesLatin {
                    Divider()
                    settingsRow(l("英文覆盖位置", "English coverage"), subtitle: t("font.latin.where.desc")) {
                        WorkspaceDropdown(title: l("英文覆盖位置", "English coverage"), selection: $model.latinScope,
                            options: [WorkspaceOption(value: "body", title: t("font.latin.body")),
                                      WorkspaceOption(value: "all", title: t("font.latin.all"))]).frame(width: 220)
                    }
                }
            }
            if model.replacesCJK {
                sectionTitle(l("中文字体设置", "Chinese font settings"), symbol: "character")
                panel {
                    settingsRow(t("font.cjk")) { fontPicker($model.fontFamily, model.fonts, title: t("font.cjk")) }
                    Divider()
                    sizeRow(t("font.cjk.size"), $model.fontScale)
                }
            }
            if model.replacesLatin {
                sectionTitle(l("英文字体设置", "English font settings"), symbol: "textformat.abc")
                panel {
                    settingsRow(t("font.latin")) { fontPicker($model.fontLatin, model.latinFonts, title: t("font.latin")) }
                    Divider()
                    sizeRow(t("font.latin.size"), $model.fontScaleLatin)
                }
            }
            if model.replacesCJK || model.uiScaleApplies {
                sectionTitle(l("界面字号", "Interface scale"), symbol: "sidebar.left")
                panel { sizeRow(t("font.ui.size"), $model.fontScaleUI) }
            }
            panel {
                settingsRow(t("font.mode"), subtitle: t("font.mode.desc")) {
                    WorkspaceDropdown(title: t("font.mode"), selection: $model.mode,
                        options: [WorkspaceOption(value: "auto", title: t("font.mode.std")),
                                  WorkspaceOption(value: "brute", title: t("font.mode.ext"))]).frame(width: 220)
                }
            }
        }
        .disabled(model.busy)
    }

    var typeSpecimen: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 20) {
                Text(l("中文预览", "Chinese preview"))
                    .font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                Text(t("font.preview.cjk"))
                    .font(.custom(model.replacesCJK ? model.fontFamily : "PingFang SC",
                                  size: 32 * (model.replacesCJK ? model.fontScale : 100) / 100))
                    .foregroundStyle(ink).lineLimit(2).minimumScaleFactor(0.65)
                Text(model.replacesCJK ? model.fontFamily : l("默认字体", "Default font"))
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            .padding(26).frame(maxWidth: .infinity, alignment: .leading).frame(height: 194)
            .background(surface, in: RoundedRectangle(cornerRadius: 32))
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.1 : 0.035), radius: 12, y: 4)
            VStack(alignment: .leading, spacing: 18) {
                Text(l("英文预览", "English preview"))
                    .font(.system(size: 11, weight: .semibold)).foregroundStyle(accent)
                Text("Aa Bb Cc\n0123456789")
                    .font(.custom(model.replacesLatin ? model.fontLatin : "Helvetica Neue",
                                  size: 23 * (model.replacesLatin ? model.fontScaleLatin : 100) / 100))
                    .foregroundStyle(ink).lineLimit(2).minimumScaleFactor(0.6)
            }
            .padding(26).frame(width: 240, alignment: .leading).frame(height: 194)
            .background(accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 32))
        }
        .animation(motion, value: model.fontScale)
        .animation(motion, value: model.fontScaleLatin)
    }
}
