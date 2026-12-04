// Copyright (C) 2026 Orxooo
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import AppKit

enum WorkspaceDesign {
    static let accent = Color(hex: 0xA75E46)
    static func ink(_ scheme: ColorScheme) -> Color { Color(hex: scheme == .dark ? 0xEEEAE4 : 0x292A2C) }
    static func canvas(_ scheme: ColorScheme) -> Color { Color(hex: scheme == .dark ? 0x222222 : 0xF5F3EF) }
    static func surface(_ scheme: ColorScheme) -> Color { Color(hex: scheme == .dark ? 0x2D2D2D : 0xFFFEFC) }
    static let radius: CGFloat = 28
}

struct WorkspaceActionStyle: ButtonStyle {
    var prominent = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var enabled
    @Environment(\.isFocused) private var focused
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(prominent ? .white : Color.primary)
            .padding(.horizontal, 20)
            .frame(minHeight: 40)
            .background(prominent ? WorkspaceDesign.accent : WorkspaceDesign.surface(colorScheme),
                        in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(
                focused ? WorkspaceDesign.accent : Color.primary.opacity(prominent ? 0 : 0.08), lineWidth: focused ? 1.5 : 1))
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(enabled ? (configuration.isPressed ? 0.85 : 1) : 0.4)
            .focusEffectDisabled()
            .animation(reduceMotion ? nil : .smooth(duration: 0.18), value: configuration.isPressed)
    }
}

struct WorkspaceInputStyle: ViewModifier {
    @FocusState private var focused: Bool
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        content.textFieldStyle(.plain).font(.system(size: 13))
            .focused($focused).focusEffectDisabled()
            .padding(.horizontal, 14).frame(height: 40)
            .background(WorkspaceDesign.canvas(scheme), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(
                focused ? WorkspaceDesign.accent : Color.primary.opacity(0.08), lineWidth: focused ? 1.5 : 1))
            .tint(WorkspaceDesign.accent)
    }
}

final class WorkspaceScaleCell: NSSliderCell {
    override func drawBar(inside rect: NSRect, flipped: Bool) {
        let track = NSRect(x: rect.minX, y: rect.midY - 2.5, width: rect.width, height: 5)
        NSColor.labelColor.withAlphaComponent(0.09).setFill()
        NSBezierPath(roundedRect: track, xRadius: 2.5, yRadius: 2.5).fill()
        let progress = CGFloat((doubleValue - minValue) / (maxValue - minValue))
        let fill = NSRect(x: track.minX, y: track.minY, width: track.width * progress, height: track.height)
        NSColor(calibratedRed: 0.655, green: 0.369, blue: 0.275, alpha: 1).setFill()
        NSBezierPath(roundedRect: fill, xRadius: 2.5, yRadius: 2.5).fill()
    }

    override func drawKnob(_ knobRect: NSRect) {
        let thumb = NSRect(x: knobRect.midX - 7, y: knobRect.midY - 10, width: 14, height: 20)
        let path = NSBezierPath(roundedRect: thumb, xRadius: 5, yRadius: 5)
        NSColor.controlBackgroundColor.setFill(); path.fill()
        NSColor(calibratedRed: 0.655, green: 0.369, blue: 0.275, alpha: 0.8).setStroke()
        path.lineWidth = 1.5; path.stroke()
        NSColor(calibratedRed: 0.655, green: 0.369, blue: 0.275, alpha: 0.65).setFill()
        NSBezierPath(roundedRect: NSRect(x: thumb.midX - 1, y: thumb.midY - 4, width: 2, height: 8),
                     xRadius: 1, yRadius: 1).fill()
    }
}

final class WorkspaceScaleControl: NSSlider {
    override func keyDown(with event: NSEvent) {
        let direction: Double
        switch event.keyCode {
        case 123, 125: direction = -1
        case 124, 126: direction = 1
        default: super.keyDown(with: event); return
        }
        guard isEnabled else { return }
        doubleValue = min(maxValue, max(minValue, doubleValue + direction * altIncrementValue))
        if let action { sendAction(action, to: target) }
    }
}

struct WorkspaceScaleSlider: NSViewRepresentable {
    @Binding var value: Double
    var range: ClosedRange<Double> = 80...150
    var step: Double = 5
    @Environment(\.isEnabled) private var enabled

    final class Coordinator: NSObject {
        var parent: WorkspaceScaleSlider
        init(_ parent: WorkspaceScaleSlider) { self.parent = parent }
        @objc func changed(_ sender: NSSlider) {
            let snapped = min(parent.range.upperBound, max(parent.range.lowerBound, (sender.doubleValue / parent.step).rounded() * parent.step))
            sender.doubleValue = snapped
            parent.value = snapped
        }
    }
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeNSView(context: Context) -> NSSlider {
        let slider = WorkspaceScaleControl()
        slider.cell = WorkspaceScaleCell()
        slider.minValue = range.lowerBound; slider.maxValue = range.upperBound
        slider.altIncrementValue = step
        slider.numberOfTickMarks = 0
        slider.isContinuous = true
        slider.focusRingType = .none
        slider.target = context.coordinator; slider.action = #selector(Coordinator.changed(_:))
        return slider
    }
    func updateNSView(_ slider: NSSlider, context: Context) {
        context.coordinator.parent = self
        slider.minValue = range.lowerBound; slider.maxValue = range.upperBound
        slider.altIncrementValue = step
        slider.doubleValue = min(range.upperBound, max(range.lowerBound, value)); slider.isEnabled = enabled
        slider.needsDisplay = true
    }
}

struct WorkspaceOption<Value: Hashable>: Identifiable {
    let value: Value
    let title: String
    var enabled = true
    var destructive = false
    var id: Value { value }
}

struct WorkspaceOptionRow: View {
    let title: String
    let selected: Bool
    var enabled = true
    var destructive = false
    let action: () -> Void
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(title).lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: "checkmark").font(.system(size: 11, weight: .semibold))
                    .opacity(selected ? 1 : 0).frame(width: 16)
            }
            .font(.system(size: 13, weight: selected ? .semibold : .regular))
            .foregroundStyle(destructive ? .red : selected ? WorkspaceDesign.accent : Color.primary)
            .padding(.horizontal, 12).frame(height: 34)
            .background(WorkspaceDesign.accent.opacity(selected ? 0.10 : hovered ? 0.05 : 0),
                        in: RoundedRectangle(cornerRadius: 12))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
        .onHover { hovered = $0 }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct WorkspaceDropdown<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let options: [WorkspaceOption<Value>]
    var searchable = false
    var symbol: String? = nil
    @State private var expanded = false
    @State private var query = ""
    @Environment(\.colorScheme) private var colorScheme

    private var selectedTitle: String { options.first { $0.value == selection }?.title ?? "—" }
    private var filtered: [WorkspaceOption<Value>] {
        query.isEmpty ? options : options.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        Button { query = ""; expanded.toggle() } label: {
            HStack(spacing: 10) {
                if let symbol { Image(systemName: symbol).frame(width: 18) }
                else { Text(selectedTitle).lineLimit(1).truncationMode(.middle) }
                Spacer(minLength: symbol == nil ? 4 : 0)
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold))
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(WorkspaceDesign.ink(colorScheme))
            .padding(.horizontal, 14).frame(width: symbol == nil ? nil : 62, height: 38)
            .background(WorkspaceDesign.canvas(colorScheme), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.primary.opacity(expanded ? 0.18 : 0.08), lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityLabel(title)
        .accessibilityValue(selectedTitle)
        .popover(isPresented: $expanded, attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                    .padding(.horizontal, 12).padding(.top, 4)
                if searchable {
                    TextField(l("搜索字体", "Search fonts"), text: $query)
                        .modifier(WorkspaceInputStyle())
                }
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 3) {
                            if filtered.isEmpty {
                                Text(l("没有匹配的字体", "No matching fonts"))
                                    .font(.system(size: 12)).foregroundStyle(.secondary).padding(12)
                            }
                            ForEach(filtered) { option in
                                WorkspaceOptionRow(title: option.title, selected: option.value == selection,
                                                   enabled: option.enabled, destructive: option.destructive) {
                                    selection = option.value
                                    expanded = false
                                }.id(option.value)
                            }
                        }
                    }
                    .frame(height: min(CGFloat(max(1, filtered.count)) * 37, 296))
                    .onAppear { proxy.scrollTo(selection, anchor: .center) }
                }
            }
            .padding(10).frame(width: searchable ? 286 : 220)
            .background(WorkspaceDesign.surface(colorScheme), in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Color.primary.opacity(0.10)))
            .tint(WorkspaceDesign.accent)
            .presentationBackground(WorkspaceDesign.surface(colorScheme))
        }
    }
}

// A native color well owns the shared panel connection, so other ColorPickers
// can take over normally. The visible entry point is the entire background card.
final class WorkspaceBackgroundPicker: NSObject, ObservableObject {
    private let well = NSColorWell()
    private var selection: Binding<Color>?

    func open(_ selection: Binding<Color>) {
        self.selection = selection
        well.color = NSColor(selection.wrappedValue)
        well.target = self
        well.action = #selector(colorChanged(_:))
        well.supportsAlpha = false
        well.activate(true)
        NSColorPanel.shared.makeKeyAndOrderFront(nil)
    }

    @objc private func colorChanged(_ sender: NSColorWell) {
        selection?.wrappedValue = Color(nsColor: sender.color)
    }
}

struct WorkspaceLigatureSample: NSViewRepresentable {
    let fontName: String
    let size: Double
    let ligatures: String
    let color: NSColor
    func makeNSView(context: Context) -> NSTextField {
        let label = NSTextField(labelWithString: "")
        label.isSelectable = true; label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }
    func updateNSView(_ label: NSTextField, context: Context) {
        var attrs: [NSAttributedString.Key:Any] = [.font:NSFont(name: fontName, size: size) ?? NSFont.monospacedSystemFont(ofSize:size,weight:.regular), .foregroundColor:color]
        if ligatures != "default" { attrs[.ligature] = ligatures == "on" ? 1 : 0 }
        label.attributedStringValue = NSAttributedString(string:"a != b   value == result   x => y",attributes:attrs)
        label.setAccessibilityLabel("a != b, value == result, x => y")
    }
}

extension WorkspaceView {
    // MARK: Shared presentation

    func sectionTitle(_ text: String, symbol: String) -> some View {
        Label(text, systemImage: symbol)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(ink)
    }

    func panel<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) { content() }
            .padding(.horizontal, 21)
            .background(surface, in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(ink.opacity(0.035)))
    }

    func settingsRow<Control: View>(_ title: String, subtitle: String? = nil,
                                            @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(ink)
                if let subtitle { Text(subtitle).font(.system(size: 11.5)).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 20)
            control()
        }
        .padding(.vertical, 15)
    }

    func sizeRow(_ title: String, _ value: Binding<Double>) -> some View {
        settingsRow(title) {
            WorkspaceScaleSlider(value: value).frame(width: 170, height: 28).accessibilityLabel(title)
            Text("\(Int(value.wrappedValue))%")
                .font(.system(size: 12, design: .monospaced))
                .monospacedDigit().frame(width: 44, alignment: .trailing)
            Button { value.wrappedValue = 100 } label: { Image(systemName: "arrow.counterclockwise") }
                .buttonStyle(.plain).focusEffectDisabled().disabled(value.wrappedValue == 100)
                .help(t("font.reset")).accessibilityLabel(l("恢复 100%", "Reset to 100%"))
        }
    }

    func fontOptions(_ choices: [FontChoice], selected: String,
                             emptyTitle: String? = nil) -> [WorkspaceOption<String>] {
        var seen = Set<String>()
        var options = choices.filter { seen.insert($0.family).inserted }
            .map { WorkspaceOption(value: $0.family, title: $0.localized ?? $0.family) }
        if !selected.isEmpty && !seen.contains(selected) {
            options.insert(WorkspaceOption(value: selected, title: selected + (model.fontsLoaded ? l("（未安装）", " (not installed)") : "")), at: 0)
        }
        if let emptyTitle { options.insert(WorkspaceOption(value: "", title: emptyTitle), at: 0) }
        return options
    }

    func fontPicker(_ value: Binding<String>, _ choices: [FontChoice], title: String) -> some View {
        WorkspaceDropdown(title: title, selection: value,
            options: fontOptions(choices, selected: value.wrappedValue), searchable: true).frame(width: 220)
    }

    func metric(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title).font(.system(size: 11)).foregroundStyle(.secondary)
            Text(value).font(.system(size: 21, weight: .semibold, design: .rounded)).foregroundStyle(ink)
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(quiet, in: RoundedRectangle(cornerRadius: 24))
    }

    func alertStrip(_ symbol: String, _ title: String, _ body: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol).foregroundStyle(color)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(body).font(.system(size: 11.5)).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(16)
        .background(color.opacity(0.09), in: RoundedRectangle(cornerRadius: WorkspaceDesign.radius))
    }
}
