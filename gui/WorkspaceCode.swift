// Copyright (C) 2026 Orxooo
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import AppKit

extension WorkspaceView {
    // MARK: Code

    func regionFont(_ region: CodeRegion) -> Binding<String> {
        Binding(get: { model.codeSettings[region]?.font ?? "" },
                set: { selectedCodeRegion = region; model.codeSettings[region, default: CodeRegionSetting()].font = $0 })
    }

    func regionScale(_ region: CodeRegion) -> Binding<Double> {
        Binding(get: { model.codeSettings[region]?.scale ?? 100 },
                set: { selectedCodeRegion = region; model.codeSettings[region, default: CodeRegionSetting()].scale = $0 })
    }

    var code: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack(spacing: 4) {
                ForEach(CodeRegion.allCases) { region in
                    Button { withAnimation(motion) { selectedCodeRegion = region } } label: {
                        Text(region.title).font(.system(size: 13, weight: .medium))
                            .lineLimit(1).minimumScaleFactor(0.75)
                            .foregroundStyle(selectedCodeRegion == region ? accent : .secondary)
                            .padding(.horizontal, 12).frame(maxWidth: .infinity).frame(height: 38)
                            .background {
                                if selectedCodeRegion == region {
                                    RoundedRectangle(cornerRadius: 12).fill(surface)
                                        .matchedGeometryEffect(id: "region-selection", in: previewSelection)
                                }
                            }
                            .contentShape(RoundedRectangle(cornerRadius: 12))
                    }.buttonStyle(.plain).focusEffectDisabled()
                        .accessibilityAddTraits(selectedCodeRegion == region ? .isSelected : [])
                }
            }
            .padding(5).background(ink.opacity(0.045), in: RoundedRectangle(cornerRadius: 12))
            .animation(motion, value: selectedCodeRegion)
            codeRegionPreview
            sectionTitle(l("通用代码设置", "Shared code settings"), symbol: "curlybraces")
            panel {
                settingsRow(t("code.font"), subtitle: t("code.desc")) {
                    WorkspaceDropdown(title: t("code.font"), selection: $model.fontMono,
                        options: fontOptions(model.monoFonts, selected: model.fontMono, emptyTitle: t("code.keep")),
                        searchable: true).frame(width: 220)
                }
                if !model.fontMono.isEmpty {
                    Divider()
                    sizeRow(t("code.size"), $model.fontMonoScale)
                }
            }
            sectionTitle(l("代码排版", "Code typography"), symbol: "text.alignleft")
            panel {
                layoutRow(l("代码行距", "Code line height"), key: "code_line_height", range: 1.2...2.4, step: 0.1, unit: "×")
                Divider()
                settingsRow(l("代码连字", "Code ligatures"), subtitle: l("仅改变字体支持的组合字形，不改代码内容。", "Uses combined glyphs when the selected font supports them.")) {
                    WorkspaceDropdown(title: l("代码连字", "Code ligatures"), selection: appearanceString("code_ligatures"), options: [
                        WorkspaceOption(value: "default", title: l("跟随原样", "Keep original")),
                        WorkspaceOption(value: "on", title: l("开启", "On")), WorkspaceOption(value: "off", title: l("关闭", "Off"))]).frame(width: 220)
                }
            }
            sectionTitle(l("各区域独立设置", "Region overrides"), symbol: "slider.horizontal.3")
            Text(l("留空时跟随现有字体；100% 保持区域原来的字号。预览为示例内容。",
                   "Follow existing fonts or override each region. 100% keeps its original size. Previews use sample content."))
                .font(.callout).foregroundStyle(.secondary)
            ForEach(CodeRegion.allCases) { region in
                panel {
                    settingsRow(region.title) {
                        let choices = region == .reply ? model.fonts + model.latinFonts : model.monoFonts
                        WorkspaceDropdown(title: region.title, selection: regionFont(region),
                            options: fontOptions(choices, selected: regionFont(region).wrappedValue,
                                emptyTitle: l("跟随现有字体", "Follow existing font")),
                            searchable: true).frame(width: 220)
                    }
                    Divider()
                    sizeRow(l("字号", "Size"), regionScale(region))
                }
            }
            Text(l("预览为示例内容，各区域的实际效果需在所选 Claude 中核验。终端设置仅在资源结构匹配时适配；无法识别会中止应用。",
                   "These are sample previews. Verify each region in the selected Claude app. Terminal settings require a recognized resource structure; unsupported structures stop the apply operation."))
                .font(.caption).foregroundStyle(.secondary)
        }
        .disabled(model.busy)
    }

    var codeRegionPreview: some View {
        let region = selectedCodeRegion
        let setting = model.codeSettings[region] ?? CodeRegionSetting()
        let fallback = region == .reply ? model.fontFamily : (model.fontMono.isEmpty ? "Menlo" : model.fontMono)
        let font = setting.font.isEmpty ? fallback : setting.font
        let baseScale = setting.font.isEmpty ? (region == .reply ? model.fontScale : (model.fontMono.isEmpty ? 100 : model.fontMonoScale)) : 100
        let size = 16 * baseScale / 100 * setting.scale / 100
        return HStack(alignment: .center, spacing: 22) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: region == .terminal ? "terminal" : "curlybraces")
                    Text(previewFile(region)).lineLimit(1)
                    Spacer(minLength: 8)
                    Text(l("预览", "Preview")).foregroundStyle(Color(hex: 0x9D9992))
                }
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(Color(hex: 0xCAC6BF))
                .padding(.horizontal, 16).frame(height: 36)
                .background(Color.white.opacity(0.035))
                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)
                ScrollView(.horizontal) {
                    previewContent(region, font: font, size: size)
                        .padding(16).frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
                }
                .scrollIndicators(.hidden)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(themeColor(StyleSchema.palette(model.appearance)?["code"] ?? "#252525"), in: RoundedRectangle(cornerRadius: 18))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.white.opacity(0.07)))
            .id(region)
            .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 5)))
            VStack(alignment: .center, spacing: 8) {
                Text(region.title).font(.system(size: 12, weight: .semibold))
                    .multilineTextAlignment(.center).lineLimit(2)
                    .frame(maxWidth: .infinity)
                Text("\(Int(setting.scale))%")
                    .font(.system(size: 25, weight: .medium, design: .rounded)).monospacedDigit()
            }
            .foregroundStyle(accent).padding(16).frame(width: 124, height: 104)
            .background(accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 20))
        }
        .padding(24)
        .background(surface, in: RoundedRectangle(cornerRadius: 32))
        .shadow(color: .black.opacity(colorScheme == .dark ? 0.1 : 0.035), radius: 12, y: 4)
        .animation(motion, value: selectedCodeRegion)
        .animation(motion, value: setting.scale)
        .animation(motion, value: appearanceNumber("code_line_height").wrappedValue)
    }

    func previewFile(_ region: CodeRegion) -> String {
        switch region {
        case .reply: return "Claude · " + region.title
        case .block: return "swift"
        case .diff: return "greeting.swift · diff"
        case .editor: return "greeting.swift"
        case .terminal: return "zsh"
        }
    }

    func previewContent(_ region: CodeRegion, font: String, size: Double) -> some View {
        let lines = region.sample.components(separatedBy: "\n")
        let factor = appearanceNumber("code_line_height").wrappedValue
        let spacing = region == .reply ? max(8, (appearanceNumber("body_line_height").wrappedValue - 1) * size) : factor == 0 ? 8 : max(0, (factor - 1.2) * size)
        return VStack(alignment: .leading, spacing: spacing) {
            ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    if region == .editor {
                        Text(String(index + 1)).foregroundStyle(Color(hex: 0x77736D))
                            .font(.system(size: size, design: .monospaced)).frame(width: 22, alignment: .trailing)
                    }
                    Text(previewText(region == .editor ? String(line.dropFirst(4)) : line, region: region))
                        .font(.custom(font, size: size)).textSelection(.enabled)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .padding(.horizontal, region == .diff ? 8 : 0)
                .padding(.vertical, region == .diff ? 5 : 0)
                .background(region == .diff ? (StyleSchema.palette(model.appearance).map { themeColor($0[line.hasPrefix("+") ? "added" : "removed"]!) } ?? (line.hasPrefix("+") ? Color.green.opacity(0.12) : Color.red.opacity(0.12))) : Color.clear,
                            in: RoundedRectangle(cornerRadius: 6))
            }
            if region == .block || region == .editor {
                WorkspaceLigatureSample(fontName: font, size: size, ligatures: appearanceString("code_ligatures").wrappedValue,
                    color: NSColor(themeColor(StyleSchema.palette(model.appearance)?["text"] ?? "#E6E2DA")))
                    .frame(height: size * (factor == 0 ? 1.6 : factor))
            }
        }
    }

    func previewText(_ line: String, region: CodeRegion) -> AttributedString {
        var text = AttributedString(line)
        text.foregroundColor = themeColor(StyleSchema.palette(model.appearance)?["text"] ?? "#E6E2DA")
        if region == .diff {
            text.foregroundColor = StyleSchema.palette(model.appearance).map { themeColor($0["text"]!) } ?? Color(hex: line.hasPrefix("+") ? 0xB7D7A8 : 0xE0A7A0)
        } else if region == .terminal {
            text.foregroundColor = Color(hex: line.hasPrefix("$") ? 0xB7D7A8 : 0xB5B1A9)
        } else if region == .block || region == .editor {
            for keyword in ["let", "func", "print"] {
                if let range = text.range(of: keyword) { text[range].foregroundColor = Color(hex: 0xDCA6BA) }
            }
            if let range = text.range(of: "\"Hello, 字体\"") { text[range].foregroundColor = Color(hex: 0xD9C497) }
        }
        return text
    }
}
