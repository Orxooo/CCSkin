// Copyright (C) 2026 Orxooo
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import AppKit

extension WorkspaceView {
    // MARK: Background

    var background: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack {
                sectionTitle(l("配色预览", "Color preview"), symbol: "circle.lefthalf.filled")
                Spacer()
                WorkspaceDropdown(title: l("预览模式", "Preview appearance"), selection: $previewDark,
                    options: [WorkspaceOption(value: false, title: l("浅色", "Light")), WorkspaceOption(value: true, title: l("深色", "Dark"))]).frame(width: 140)
            }
            backgroundPreview
            if !model.appearanceValid {
                alertStrip("exclamationmark.triangle", l("配色对比度不足", "Color contrast too low"),
                    l("正文和链接需要足够清晰。请调整色块后再应用。", "Adjust the swatches so text and links are readable before applying."), color: .red)
            }
            if !model.bgColor.isEmpty && !bgReadable(model.bgColor) {
                alertStrip("exclamationmark.triangle", l("底色过深", "Background too dark"),
                           t("look.bg.toodark"), color: .red)
            }
            HStack {
                sectionTitle(l("选择浅色底色", "Light backgrounds"), symbol: "paintpalette")
                Spacer()
                Text(l("仅在浅色模式生效", "Light mode only"))
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                backgroundChoice("", t("look.bg.off"), fallback: 0xF7F5F2)
                backgroundChoice("#F0EEE6", t("look.bg.classic"), fallback: 0xF0EEE6)
                backgroundChoice("#F7F4EC", t("look.bg.light"), fallback: 0xF7F4EC)
                backgroundChoice("#F2F1EC", t("look.bg.grey"), fallback: 0xF2F1EC)
                backgroundChoice("#E9F1F7", t("look.bg.blue"), fallback: 0xE9F1F7)
                customBackgroundChoice
            }
            if colorScheme == .dark {
                Text(t("look.bg.darknow"))
                    .font(.system(size: 12)).foregroundStyle(.secondary)
            }
            Text(t("look.bg.desc"))
                .font(.system(size: 12)).foregroundStyle(.secondary)
            darkThemePanel
        }
        .disabled(model.busy)
    }

    var backgroundPreview: some View {
        let palette = StyleSchema.palette(model.appearance) ?? StyleSchema.palette(["dark_theme": "graphite"])!
        let color = previewDark ? themeColor(palette["bg"]!) : Color(hex: UInt32(model.bgColor.dropFirst(), radix: 16) ?? 0xF7F5F2)
        let textColor = previewDark ? themeColor(palette["text"]!) : Color(hex: 0x252B32)
        return HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: "line.3.horizontal.decrease")
                Rectangle().fill(.primary.opacity(0.09)).frame(height: 7)
                Rectangle().fill(.primary.opacity(0.09)).frame(width: 75, height: 7)
                Spacer()
                Image(systemName: "plus")
            }
            .frame(width: 114, height: 225)
            .padding(19)
            .background(.black.opacity(0.035))
            VStack(alignment: .leading, spacing: 14) {
                Text(l("预览", "Preview"))
                    .font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                Spacer()
                Text(l("在文字之间，留一点呼吸感。", "Give every word a little room to breathe."))
                    .font(.system(size: 21, weight: .medium, design: .serif))
                    .foregroundStyle(textColor)
                Text(l("预览跟随当前选择，点击“应用设置”后生效。", "Preview reflects your choices. Apply settings to use them in Claude."))
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                Spacer()
                HStack(spacing: 12) {
                    Text("let readable = true").font(.system(size: 12, design: .monospaced))
                    Spacer()
                    Text("+ 1").padding(5).background(previewDark ? themeColor(palette["added"]!) : .green.opacity(0.12), in: RoundedRectangle(cornerRadius: 5))
                    Text("− 1").padding(5).background(previewDark ? themeColor(palette["removed"]!) : .red.opacity(0.12), in: RoundedRectangle(cornerRadius: 5))
                }
                .padding(10).foregroundStyle(textColor)
                .background(previewDark ? themeColor(palette["code"]!) : .white.opacity(0.7), in: RoundedRectangle(cornerRadius: 12))
                Text(l("链接示例", "Example link")).font(.system(size: 12))
                    .foregroundStyle(previewDark ? themeColor(palette["link"]!) : accent)
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color, in: RoundedRectangle(cornerRadius: 32))
        .clipShape(RoundedRectangle(cornerRadius: 32))
        .foregroundStyle(textColor)
        .environment(\.colorScheme, previewDark ? .dark : .light)
        .animation(motion, value: model.bgColor)
        .animation(motion, value: previewDark)
        .animation(motion, value: appearanceString("dark_theme").wrappedValue)
    }

    func backgroundChoice(_ value: String, _ label: String, fallback: UInt32) -> some View {
        let selected = model.bgColor.uppercased() == value.uppercased()
        return Button { model.bgColor = value } label: {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10).fill(Color(hex: fallback))
                    .frame(width: 38, height: 38)
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.black.opacity(0.08)))
                Text(label).font(.system(size: 13, weight: .medium))
                Spacer(minLength: 0)
                if selected { Image(systemName: "checkmark").foregroundStyle(accent) }
            }
            .padding(14).frame(maxWidth: .infinity, minHeight: 95)
            .background(selected ? accent.opacity(0.10) : surface,
                        in: RoundedRectangle(cornerRadius: 24))
            .overlay {
                RoundedRectangle(cornerRadius: 24)
                    .strokeBorder(selected ? accent.opacity(0.45) : ink.opacity(0.06), lineWidth: 1)
            }
        }
        .buttonStyle(.plain).focusEffectDisabled()
    }

    var customBackgroundChoice: some View {
        let presetColors = ["", "#F0EEE6", "#F7F4EC", "#F2F1EC", "#E9F1F7"]
        let selected = !presetColors.contains(where: { $0.caseInsensitiveCompare(model.bgColor) == .orderedSame })
        let customColor = Color(hex: UInt32(model.bgColor.dropFirst(), radix: 16) ?? 0xF0EEE6)
        return Button {
            backgroundPicker.open(Binding(
                get: { Color(hex: UInt32(model.bgColor.dropFirst(), radix: 16) ?? 0xF0EEE6) },
                set: { model.bgColor = $0.hexString }
            ))
        } label: {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(customColor)
                    .frame(width: 38, height: 38)
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.black.opacity(0.08)))
                Text(t("look.bg.custom")).font(.system(size: 13, weight: .medium))
                Spacer(minLength: 0)
                if selected { Image(systemName: "checkmark").foregroundStyle(accent) }
            }
            .padding(14).frame(maxWidth: .infinity, minHeight: 95)
            .background(selected ? accent.opacity(0.10) : surface,
                        in: RoundedRectangle(cornerRadius: 24))
            .overlay {
                RoundedRectangle(cornerRadius: 24)
                    .strokeBorder(selected ? accent.opacity(0.45) : ink.opacity(0.06), lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: 24))
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityAddTraits(selected ? .isSelected : [])
        .help(l("点击选择自定颜色", "Choose a custom background color"))
    }

    // MARK: Reading and appearance

    func appearanceString(_ key: String) -> Binding<String> {
        Binding(get: { model.appearance[key] as? String ?? "" }, set: { model.appearance[key] = $0 })
    }
    func appearanceNumber(_ key: String) -> Binding<Double> {
        Binding(get: { StyleSchema.number(model.appearance, key) }, set: { model.appearance[key] = $0 })
    }
    func themeColor(_ hex: String) -> Color { Color(hex: UInt32(hex.dropFirst(), radix: 16) ?? 0) }

    func layoutRow(_ title: String, key: String, range: ClosedRange<Double>, step: Double, unit: String) -> some View {
        let value = appearanceNumber(key)
        return settingsRow(title) {
            WorkspaceScaleSlider(value: value, range: range, step: step)
                .frame(width: 170, height: 28).accessibilityLabel(title)
            Text(value.wrappedValue == 0 ? l("原样", "Original") : StyleSchema.cssNumber(value.wrappedValue) + unit)
                .font(.system(size: 12, design: .monospaced)).monospacedDigit().frame(width: 70, alignment: .trailing)
            Button { value.wrappedValue = 0 } label: { Image(systemName: "arrow.counterclockwise") }
                .buttonStyle(.plain).focusEffectDisabled().disabled(value.wrappedValue == 0)
                .help(l("恢复原样", "Keep original")).accessibilityLabel(title + l("恢复原样", " reset"))
        }
    }
    var typographyPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle(l("阅读排版", "Reading typography"), symbol: "text.alignleft")
            panel {
                layoutRow(l("正文行距", "Body line height"), key: "body_line_height", range: 1.2...2.4, step: 0.1, unit: "×")
                Divider()
                layoutRow(l("段落间距", "Paragraph spacing"), key: "paragraph_spacing", range: 4...40, step: 2, unit: " px")
                Divider()
                layoutRow(l("阅读宽度", "Reading width"), key: "reading_width", range: 480...1100, step: 20, unit: " px")
            }
            Text(l("恢复原样时沿用 Claude 的排版。窄窗口会自动收窄阅读宽度。", "Original keeps Claude’s typography. Reading width adapts to narrower windows."))
                .font(.caption).foregroundStyle(.secondary)
        }
    }
    var readingPreview: some View {
        let size = 16 * (model.replacesCJK ? model.fontScale : 100) / 100
        let line = appearanceNumber("body_line_height").wrappedValue
        let gap = appearanceNumber("paragraph_spacing").wrappedValue
        let width = appearanceNumber("reading_width").wrappedValue
        return VStack(alignment: .leading, spacing: 14) {
            Text(l("阅读预览", "Reading preview")).font(.system(size: 11, weight: .semibold)).foregroundStyle(accent)
            VStack(alignment: .leading, spacing: gap == 0 ? 12 : gap) {
                Text(l("先理解问题，再让每一步清晰可读。长篇解释需要舒适的行距，也需要适当的阅读宽度。", "Understand the problem, then make each step clear. Longer explanations benefit from comfortable line height and a considered reading width."))
                Text(l("这里可以预览段落之间的留白。代码保留自己的字形，正文也有自己的节奏。", "Preview the space between paragraphs. Code keeps its own type, while the body has its own rhythm."))
            }
            .font(.custom(model.replacesCJK ? model.fontFamily : "Helvetica Neue", size: size))
            .lineSpacing(line == 0 ? 4 : max(0, (line - 1.2) * size))
            .frame(maxWidth: width == 0 ? .infinity : width, alignment: .leading)
            .textSelection(.enabled)
        }
        .padding(26).frame(maxWidth: .infinity, alignment: .leading)
        .background(surface, in: RoundedRectangle(cornerRadius: 32))
        .animation(motion, value: model.settingsSnapshot)
    }
    var darkThemePanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle(l("深色主题", "Dark themes"), symbol: "moon")
            panel {
                settingsRow(l("深色配色", "Dark palette"), subtitle: l("仅在 Claude 深色模式生效。", "Applies when Claude uses dark appearance.")) {
                    WorkspaceDropdown(title: l("深色配色", "Dark palette"), selection: Binding(
                        get: { appearanceString("dark_theme").wrappedValue },
                        set: { value in withAnimation(motion) { model.appearance["dark_theme"] = value; previewDark = true } }), options: [
                            WorkspaceOption(value: "default", title: l("跟随原样", "Keep original")),
                            WorkspaceOption(value: "graphite", title: l("石墨灰", "Graphite")),
                            WorkspaceOption(value: "warm", title: l("暖黑", "Warm black")),
                            WorkspaceOption(value: "custom", title: l("自选配色", "Custom palette"))]).frame(width: 220)
                }
                if appearanceString("dark_theme").wrappedValue == "custom" {
                    ForEach(["bg","text","link","code","added","removed"], id: \.self) { key in
                        Divider()
                        settingsRow(darkColorTitle(key)) {
                            ColorPicker(darkColorTitle(key), selection: Binding(
                                get: { themeColor(appearanceString("dark_" + key).wrappedValue) },
                                set: { model.appearance["dark_" + key] = $0.hexString }), supportsOpacity: false).labelsHidden()
                            Text(appearanceString("dark_" + key).wrappedValue).font(.system(size: 12, design: .monospaced)).frame(width: 90)
                        }
                    }
                }
            }
            Text(l("正文、链接、代码和 diff 增删底色一起调整；终端保留自己的配色。", "Coordinates text, links, code and diff backgrounds. The terminal keeps its own palette."))
                .font(.caption).foregroundStyle(.secondary)
        }
    }
    func darkColorTitle(_ key: String) -> String {
        switch key {
        case "bg": return l("页面底色", "Page background")
        case "text": return l("正文", "Body text")
        case "link": return l("链接", "Links")
        case "code": return l("代码底色", "Code background")
        case "added": return l("Diff 新增", "Diff additions")
        default: return l("Diff 删除", "Diff deletions")
        }
    }
}
