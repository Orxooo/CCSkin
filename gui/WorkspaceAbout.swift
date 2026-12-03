// Copyright (C) 2026 Orxooo
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import AppKit

struct WorkspaceAboutView: View {
    @ObservedObject private var copy = Copy.shared
    @AppStorage("autoCheckUpdates") private var autoCheck = true

    var body: some View {
        VStack(alignment: .leading, spacing: 21) {
            HStack(alignment: .center, spacing: 22) {
                Image(nsImage: NSApplication.shared.applicationIconImage)
                    .resizable().frame(width: 76, height: 76)
                VStack(alignment: .leading, spacing: 6) {
                    Text("CC#Skin").font(.system(size: 26, weight: .semibold))
                    Text(t("about.version", [
                        "{v}": Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—",
                        "{b}": Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
                    ]))
                    .font(.system(size: 12, design: .monospaced)).foregroundStyle(.secondary)
                }
                Spacer()
            }
            Text(t("about.tagline"))
                .font(.system(size: 14)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            HStack(spacing: 13) {
                aboutPillar("textformat", l("字体", "Type"))
                aboutPillar("curlybraces", l("代码", "Code"))
                aboutPillar("circle.lefthalf.filled", l("背景", "Background"))
            }
            Divider()
            HStack {
                Text(t("about.lang"))
                Spacer()
                WorkspaceDropdown(title: t("about.lang"), selection: $copy.lang, options: [
                    WorkspaceOption(value: Lang.auto, title: t("about.lang.auto")),
                    WorkspaceOption(value: Lang.zh, title: "简体中文"),
                    WorkspaceOption(value: Lang.en, title: "English")
                ]).frame(width: 180)
            }
            Toggle(t("update.auto"), isOn: $autoCheck).toggleStyle(.switch)
            UpdateCheckButton()
            Text(t("about.footer"))
                .font(.system(size: 11.5)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(29)
        .frame(width: 490)
        .tint(WorkspaceDesign.accent)
        .focusEffectDisabled()
    }

    private func aboutPillar(_ symbol: String, _ title: String) -> some View {
        VStack(spacing: 9) {
            Image(systemName: symbol).font(.system(size: 19))
            Text(title).font(.system(size: 12, weight: .medium))
        }
        .foregroundStyle(WorkspaceDesign.accent)
        .frame(maxWidth: .infinity).frame(height: 80)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 24))
    }
}
