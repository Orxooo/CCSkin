// Copyright (C) 2026 Orxooo
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import AppKit

extension WorkspaceView {
    // MARK: Overview

    var permissionCard: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: model.appMgmtDenied ? "lock.shield" :
                    permissionGranted == true ? "checkmark.shield" : "shield")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(model.appMgmtDenied ? .red : accent)
                .frame(width: 24, height: 28, alignment: .center)
            VStack(alignment: .leading, spacing: 5) {
                Text(model.appMgmtDenied ? l("需要 App 管理权限", "App Management access required") :
                        l("App 管理权限", "App Management access"))
                    .font(.system(size: 14, weight: .semibold))
                Text(model.appMgmtDenied ? t("appmgmt.body") :
                        permissionGranted == true ? l("已确认允许修改目标应用。", "Write access to the target app is confirmed.") :
                        permissionGranted == false ? l("未能确认权限，请查看日志。", "Could not confirm access. Check the log.") :
                        l("权限由 macOS 保存。点击“检测权限”确认当前是否允许修改 Claude；首次检测可能需要授权。",
                          "macOS saves your permission. Choose Check access to verify it; the first check may ask for approval."))
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if model.appMgmtDenied {
                    Button(t("appmgmt.recheck")) {
                        model.doctor { permissionGranted = $0 }
                    }
                    .buttonStyle(.link)
                    .disabled(model.busy)
                } else if permissionGranted == false {
                    Button(l("查看日志", "View log")) { tab = .logs }
                        .buttonStyle(.link)
                }
            }
            Spacer(minLength: 12)
            if model.appMgmtDenied {
                Button(t("appmgmt.open")) { openAppManagementSettings() }
                    .buttonStyle(WorkspaceActionStyle(prominent: true))
            } else {
                Button(permissionGranted == true ? l("重新检测", "Check again") : l("检测权限", "Check access")) {
                    model.doctor { permissionGranted = $0 }
                }
                .buttonStyle(WorkspaceActionStyle())
                .disabled(model.busy || !model.exists(model.target))
            }
        }
        .padding(18)
        .background(model.appMgmtDenied ? Color.red.opacity(0.09) : surface,
                    in: RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(ink.opacity(0.04)))
    }

    func openAppManagementSettings() {
        guard let url = URL(string:
            "x-apple.systempreferences:com.apple.preference.security?Privacy_AppBundles") else { return }
        NSWorkspace.shared.open(url)
    }

    var overview: some View {
        VStack(alignment: .leading, spacing: 26) {
            permissionCard
            if !model.current.canApply && !model.current.reason.isEmpty {
                alertStrip("exclamationmark.triangle", l("当前目标无法应用", "Cannot apply to this target"), targetReason, color: accent)
                if model.current.reason.hasPrefix("Existing foreign font patch:") {
                    Button(l("接续已有修改", "Continue previous changes")) { model.migratePrevious() }
                        .disabled(model.busy)
                } else if model.current.reason.hasPrefix("Terminal resource adapter unavailable") && !terminalUsesDefaults {
                    Button(l("恢复终端默认设置", "Reset terminal settings")) {
                        model.codeSettings[.terminal] = CodeRegionSetting()
                    }
                    .disabled(model.busy)
                }
            } else if model.current.state == "previous" {
                alertStrip("arrow.triangle.branch", l("已接续旧版修改", "Previous changes connected"),
                           l("已导入字体、配色和主题，当前 Claude 保持原样。点击“应用设置”后转为本版管理。", "Fonts, colors and themes are imported. Claude retains its previous changes until you choose Apply changes."), color: accent)
            } else if model.current.stale {
                alertStrip("arrow.clockwise", t("stale.title"), t("stale.body"), color: accent)
            }
            if !model.current.helperOK {
                alertStrip("exclamationmark.triangle", t("helper.title"), t("helper.body"), color: .red)
            }
            if let release = updates.available {
                alertStrip("arrow.down.circle", t("update.title", ["{tag}": release.tag]),
                           t("update.body"), color: accent)
                HStack(spacing: 14) {
                    Button(t("update.download")) { NSWorkspace.shared.open(release.page) }
                    Button(t("update.later")) { updates.skip() }
                }
            }
            overviewHero
            compatibilityPanel
            VStack(alignment: .leading, spacing: 13) {
                sectionTitle(l("选择目标", "Choose an app"), symbol: "macwindow")
                HStack(spacing: 12) {
                    targetButton(.production)
                    targetButton(.testCopy)
                }
                HStack(spacing: 16) {
                    Button(model.exists(.testCopy) ? t("target.rebuild") : t("target.create")) {
                        showTestConfirm = true
                    }
                    if model.exists(.testCopy) {
                        Button(t("target.delete"), role: .destructive) { showRemoveConfirm = true }
                    }
                    Spacer()
                    Button(t("target.choose")) { chooseCustomApp() }
                }
                .buttonStyle(.link)
                .font(.system(size: 12))
                .disabled(model.busy)
                if !model.customAppPath.isEmpty {
                    targetButton(.custom)
                    Button(t("target.forget")) {
                        if model.target == .custom { model.target = .production }
                        model.customAppPath = ""
                    }
                    .buttonStyle(.link)
                    .font(.system(size: 12))
                }
            }
            HStack(spacing: 15) {
                launchCard(.fonts, number: "01", headline: l("设置字体", "Type"),
                           detail: l("中英文字体和字号", "Fonts and scale"))
                launchCard(.code, number: "02", headline: l("整理代码", "Code"),
                           detail: l("清晰的等宽字形", "Monospace type"))
                launchCard(.background, number: "03", headline: l("选择配色", "Colors"),
                           detail: l("轻浅的阅读底色", "Reading surfaces"))
            }
        }
    }

    var overviewHero: some View {
        HStack(alignment: .center, spacing: 22) {
            Image(systemName: model.current.patched ? "checkmark.seal.fill" : "circle.dotted")
                .font(.system(size: 33, weight: .light))
                .foregroundStyle(model.current.patched ? accent : .secondary)
                .frame(width: 58, height: 58)
                .background(accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 24))
            VStack(alignment: .leading, spacing: 8) {
                Text(statusTitle)
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(ink)
                Text(model.target.label + "  ·  " + model.current.version)
                    .font(.system(size: 13)).foregroundStyle(.secondary)
                Text(model.current.font.isEmpty ? l("尚无已应用字体", "No applied typeface") : model.current.font)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(accent)
            }
            Spacer()
        }
        .padding(27)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 32)
                .fill(surface)
        }
    }

    var statusTitle: String {
        let s = model.current
        if s.missing { return t("status.missing") }
        if !s.loaded { return t("status.loading") }
        if s.state == "unsupported" { return l("目标暂不支持", "Target unsupported") }
        if s.state == "unavailable" { return l("状态无法读取", "Status unavailable") }
        if s.state == "previous" { return l("已接续旧版修改", "Previous changes connected") }
        if s.stale { return t("status.stale") }
        return t(s.patched ? "status.applied" : "status.none")
    }

    func targetButton(_ target: Target) -> some View {
        let selected = model.target == target
        return Button { model.target = target; model.refresh(target) } label: {
            HStack(spacing: 12) {
                Image(systemName: target == .testCopy ? "square.on.square" : "macwindow")
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(selected ? accent : ink)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 3) {
                    Text(target.label).font(.system(size: 14, weight: .semibold))
                    Text(model.exists(target) ? model.displayPath(target) : t("target.none"))
                        .font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 2)
                Image(systemName: "checkmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(accent).opacity(selected ? 1 : 0).frame(width: 18)
            }
            .padding(.horizontal, 17).frame(maxWidth: .infinity).frame(height: 74)
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .background(selected ? accent.opacity(0.10) : surface,
                    in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(selected ? accent.opacity(0.45) : ink.opacity(0.08), lineWidth: 1)
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
        .animation(motion, value: selected)
        .disabled(model.busy)
    }

    func launchCard(_ destination: WorkspaceTab, number: String,
                            headline: String, detail: String) -> some View {
        Button { tab = destination } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: destination.symbol).font(.system(size: 18, weight: .medium))
                    .foregroundStyle(accent)
                Spacer()
                Text(headline).font(.system(size: 18, weight: .semibold)).foregroundStyle(ink)
                Text(detail).font(.system(size: 12)).foregroundStyle(.secondary)
                HStack { Spacer(); Image(systemName: "arrow.up.right").foregroundStyle(accent) }
            }
            .padding(20).frame(maxWidth: .infinity, minHeight: 136, alignment: .leading)
            .background(surface, in: RoundedRectangle(cornerRadius: 28))
        }
        .buttonStyle(.plain).focusEffectDisabled()
    }
}
