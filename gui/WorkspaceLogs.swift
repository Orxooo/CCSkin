// Copyright (C) 2026 Orxooo
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import AppKit

extension WorkspaceView {
    // MARK: Compatibility

    var terminalUsesDefaults: Bool {
        let setting = model.codeSettings[.terminal] ?? CodeRegionSetting()
        return setting.font.isEmpty && setting.scale == 100
    }

    var targetReason: String {
        let reason = model.current.reason
        if reason.hasPrefix("Existing foreign font patch:") {
            return l("检测到之前的字体修改。选择“接续已有修改”，导入同版本原版备份和设置后即可继续应用。", "Earlier font changes were detected. Choose Continue previous changes to import the same-version pristine backup and settings, then apply your changes.")
        }
        if reason.hasPrefix("Terminal resource adapter unavailable") {
            return terminalUsesDefaults
                ? l("终端已恢复默认。点击“应用设置”应用其他区域的样式。", "Terminal settings are now at defaults. Apply changes to style the other regions.")
                : l("当前 Claude 版本的终端暂未适配。恢复终端默认设置后，可继续应用其他字体、字号和配色。", "This Claude version's terminal is not supported. Reset terminal settings to apply fonts, sizes and colors to the other regions.")
        }
        return reason
    }

    var compatibilityPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                sectionTitle(l("更新兼容性", "Update compatibility"), symbol: "checkmark.shield")
                Spacer()
                Button(l("重新检查", "Check again")) { model.refresh(model.target) }
                    .buttonStyle(WorkspaceActionStyle()).disabled(model.busy || !model.exists(model.target))
            }
            panel {
                if let report = model.current.compatibility {
                    VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Claude " + report.version).font(.system(size: 14, weight: .semibold))
                        Spacer()
                        Text(report.versionEvidence == "region_adapter_tested" ? l("字体适配有隔离测试记录", "Font adapter has isolated test evidence") : l("此版本未验证", "Version unverified"))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Divider()
                    ForEach(CodeRegion.allCases) { region in
                        HStack {
                            Text(region.title).font(.system(size: 13))
                            Spacer()
                            Text(report.regions[region.rawValue] == "matched" ? l("结构匹配", "Structure matched") : l("需核验适配", "Adapter unverified"))
                                .font(.system(size: 12)).foregroundStyle(.secondary)
                            Text(report.installedRegions[region.rawValue] == true ? l("已写入覆盖", "Override written") : l("未写入覆盖", "No override written"))
                                .font(.system(size: 12)).foregroundStyle(accent).frame(width: 120, alignment: .trailing)
                        }.padding(.vertical, 5)
                    }
                    Divider()
                    Text(model.current.state == "previous" ? l("旧版样式仍保留，应用设置后将使用已导入的设置重新写入。", "Previous styles are preserved. Apply changes to write the imported settings.") : report.injection ? ((report.settingsMatch && !model.hasUnapplied) ? l("当前设置与写入样式一致。", "Current settings match the written styles.") : l("已有样式注入，当前设置与写入内容不同。", "Styles are injected. Current settings differ from the written styles.")) : l("当前未检测到本工具的样式注入。", "No style injection from this tool was detected."))
                        .font(.caption).foregroundStyle(.secondary)
                    Text(report.canReapply ? l("基础应用结构匹配，可尝试在测试副本重新应用。各区域实际显示仍需在 Claude 中核验。", "Base app structure matches. Try reapplying to a test copy, then check each region in Claude.") : l("当前设置无法安全匹配，请检查目标或恢复终端默认设置后再试。", "Current settings cannot be matched safely. Check the target or restore default terminal settings."))
                        .font(.caption).foregroundStyle(.secondary)
                    }.padding(.vertical, 20)
                } else {
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: model.current.missing ? "macwindow" : "arrow.triangle.2.circlepath")
                            .font(.system(size: 22, weight: .light)).foregroundStyle(accent)
                            .frame(width: 38, height: 38).background(accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 6) {
                            Text(model.current.missing ? l("选择 Claude 后即可检查", "Choose Claude to check compatibility") : model.current.loaded ? l("兼容性尚未确认", "Compatibility not confirmed") : l("正在读取目标状态", "Reading target status"))
                                .font(.system(size: 14, weight: .semibold))
                            Text(model.current.missing ? l("检查当前版本、区域适配和已写入的样式。若 Claude 安装在其他位置，请选择它的应用文件。", "Check the current version, region adapters and written styles. If Claude is installed elsewhere, choose its app file.") : model.current.loaded ? (model.current.reason.isEmpty ? l("请查看日志中的检查结果。", "See the check results in Logs.") : targetReason) : l("检查结果将在这里显示。", "Results will appear here."))
                                .font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 12)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 22)
                }
            }
        }
    }

    // MARK: Logs

    var logs: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(spacing: 12) {
                metric(l("签名", "Signature"), value: !model.current.loaded || model.current.missing ? "—"
                       : model.current.signOK.map { $0 ? l("通过", "Valid") : l("失败", "Failed") } ?? l("未检查", "Not checked"))
                metric(l("完整性", "Integrity"), value: !model.current.loaded || model.current.missing ? "—"
                       : model.current.integrityOK.map { $0 ? l("通过", "Valid") : l("失败", "Failed") } ?? l("未检查", "Not checked"))
                metric(l("备份", "Backups"), value: model.current.loaded && !model.current.missing
                       ? "\(model.current.backups.count)" : "—")
            }
            HStack {
                sectionTitle(l("运行记录", "Session log"), symbol: "terminal")
                Spacer()
                Button(t("action.doctor")) { model.doctor() }.disabled(model.busy)
                Button(t("log.clear")) { model.log = "" }.disabled(model.log.isEmpty)
            }
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 7) {
                        if model.logLines.isEmpty {
                            Text(l("暂无记录。执行自检后可在这里查看结果。",
                                   "No activity yet. Run a diagnosis to see results here."))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        ForEach(Array(model.logLines.enumerated()), id: \.offset) { i, line in
                            Text(line)
                                .foregroundStyle(line.hasPrefix("✗") ? Color(hex: 0xF29488) : .white.opacity(0.82))
                                .id(i)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(23)
                }
                .frame(minHeight: 260, maxHeight: 360)
                .onChange(of: model.logLines.count) { _, count in
                    if count > 0 { proxy.scrollTo(count - 1, anchor: .bottom) }
                }
            }
            .font(.system(size: 12, design: .monospaced))
            .textSelection(.enabled)
            .background(Color(hex: 0x1C2229), in: RoundedRectangle(cornerRadius: 28))
            panel {
                settingsRow(l("最近检查", "Last checked")) {
                    Text(model.current.checkedAt.isEmpty ? "—" : model.current.checkedAt)
                        .foregroundStyle(.secondary)
                }
                Divider()
                settingsRow(l("可用空间", "Free space")) { Text(model.diskFree).foregroundStyle(.secondary) }
                Divider()
                settingsRow(l("完整备份", "Full backups")) {
                    Button(l("查看详情", "Details")) {
                        showDetails.toggle()
                        if showDetails { model.loadBackups(model.target) }
                    }
                }
                if showDetails {
                    Divider()
                    settingsRow(model.backupInfo[model.target]?.summary ?? "—") {
                        if let count = model.backupInfo[model.target]?.prunable, count > 0 {
                            Button(t("detail.prune", ["{n}": String(count)])) {
                                model.pruneBackups(model.target)
                            }
                        }
                    }
                }
            }
        }
    }
}
