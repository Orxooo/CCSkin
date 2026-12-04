# 构建与 CLI / Build and CLI

[简体中文 README](../README.md) · [English README](../README.en.md)

## 开发环境

- Apple Silicon Mac，macOS 26+。
- Xcode 26+（含 macOS SDK），已配置命令行工具。
- GUI 构建需要钥匙串中有效的 Apple Development 或 Developer ID Application 签名身份。
- 自动化检查另需 Python 3；浏览器检查使用 Node.js/npm 和 agent-browser。见 [验证记录](VERIFICATION.md)。

## 构建客户端

```sh
git clone https://github.com/Orxooo/CCSkin.git
cd CCSkin
./gui/build.sh
```

默认产物位于 `~/Library/Caches/claudefont/CCSkin-build/CC#Skin.app`。

`CLAUDEFONT_BUILD_DIR` 仅接受以下目录的子目录，且必须在仓库和 iCloud 外：

- `~/Library/Caches/claudefont/`
- `~/Library/Application Support/claudefont-development/`

有多个签名身份时，用 `CLAUDEFONT_SIGN_IDENTITY` 指定其中一个；没有签名身份时，应先配置证书。

## 构建 CLI

```sh
./cli/build.sh "$HOME/Library/Caches/claudefont/cli/claudefont"
CLAUDEFONT_SWIFT_BIN="$HOME/Library/Caches/claudefont/cli/claudefont" ./claudefont --help
```

发行包的 CLI 位于 `CC#Skin.app/Contents/Resources/claudefont`。

| 命令 | 用途 |
| --- | --- |
| `status` | 目标状态与兼容性；支持 `--json` |
| `doctor` | 诊断；通过临时探针检查写权限 |
| `install` | 备份并应用设置 |
| `uninstall` | 从完整备份还原 |
| `backups` | 查看及管理备份；支持 `--json` |
| `migrate` | 核验并导入设置与匹配的原版备份 |

使用 `--help` 查看完整参数。应用和还原前须退出目标。

配置读取路径可用 `CLAUDEFONT_CONFIG` 覆盖；备份与日志目录可用 `CLAUDEFONT_DATA_DIR` 覆盖。

## 新版 Electron 的完整性摘要

终端资源支持独立的 `ion-dist` 目录及 `ion-dist.asar` 归档。启用框架内摘要的 Electron 版本，会在重打包后同步更新 ASAR 哈希、`Info.plist` 和框架中的摘要；完整性校验保持开启。

这类目标需要本机 Apple Development 或 Developer ID Application 签名证书。只有一个可用身份时自动选择；有多个时通过 `CLAUDEFONT_TARGET_SIGN_IDENTITY` 指定。Electron 框架、它的运行时依赖与四类 Claude Helper 使用同一证书签名，并保留 Helper 的权限与库验证设置。还原操作仍恢复完整原版应用及其原厂签名。

聚焦检查（临时副本，不修改已安装的 Claude）：

```sh
swiftc cli/Support.swift cli/FrameworkIntegrity.swift tests/check_framework_integrity.swift -o /tmp/ccskin-integrity-check
/tmp/ccskin-integrity-check
python3 tests/engine/check.py
```

`ccskin-integrity-check /Applications/Claude.app` 可额外只读核验本机目标的摘要。

## 持续集成

推送到 `main` 或提交 Pull request 时，GitHub Actions 会在 `macos-26` 上以临时签名构建客户端，并运行引擎、框架摘要、主题、样式生成与 Mods 检查。启动检查 `tests/engine/startup.py` 依赖本机处理 dyld 拒绝的时序，只在本地运行。`tests/engine/check.py` 和 `startup.py` 默认把测试夹具放在 `~/Library/Caches/claudefont/engine-tests`，可用 `CLAUDEFONT_TEST_CACHE` 指定其他目录。版本号与构建号只在 `shared/Version.swift` 中修改。

## 发布

发行页上传 `CCSkin-macOS-arm64.zip`、源码 ZIP 和 `SHA256SUMS.txt`。安装包文件名不带版本号，README 的下载链接 `releases/latest/download/CCSkin-macOS-arm64.zip` 会始终指向最新版，所以发版时 README 和使用指南都无需修改。

## English

Development requires Apple Silicon, macOS 26+, Xcode 26+ with its macOS SDK and configured command-line tools. GUI builds need a valid Apple Development or Developer ID Application identity in Keychain.

Use the client and CLI commands above. Default app output is `~/Library/Caches/claudefont/CCSkin-build/CC#Skin.app`. Override `CLAUDEFONT_BUILD_DIR` only with a subdirectory of the two listed build roots, outside the repository and iCloud. Select a signing identity with `CLAUDEFONT_SIGN_IDENTITY` when several are available.

The bundled CLI supports status/diagnostics, apply/restore, backup management and validated import. `status` and `backups` offer JSON output. `doctor` probes write access with a temporary file. Quit the target before apply/restore. Use `--help` for flags.

`CLAUDEFONT_CONFIG` overrides the settings file; `CLAUDEFONT_DATA_DIR` overrides backups/logs. Test requirements and scope are in [VERIFICATION.md](VERIFICATION.md).

Terminal resources can reside in `ion-dist` or `ion-dist.asar`. For Electron builds with an enabled native integrity digest, updates retain integrity validation and synchronize both archive hashes, the plist and the embedded digest. These targets require a local Apple signing certificate (selected automatically when unique, or via `CLAUDEFONT_TARGET_SIGN_IDENTITY`). The framework, its runtime dependencies and Claude Helpers are signed consistently, preserving Helper entitlements and library validation. Restore recovers the complete original bundle and vendor signatures.

Pushes to `main` and pull requests run GitHub Actions on `macos-26`: an ad-hoc signed client build plus the engine, framework integrity, theme, style generation and Mods checks. Run `tests/engine/startup.py` locally; its dyld-rejection fixture depends on host crash-handling timing. `CLAUDEFONT_TEST_CACHE` relocates the fixtures used by `check.py` and `startup.py`. Change the version and build number only in `shared/Version.swift`.

Releases upload `CCSkin-macOS-arm64.zip`, a source ZIP and `SHA256SUMS.txt`. The app ZIP name carries no version, so the README link `releases/latest/download/CCSkin-macOS-arm64.zip` always points to the newest release and neither the README nor the user guide changes per release.
