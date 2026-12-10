# Changelog

[简体中文](CHANGELOG.md) · [Latest release](https://github.com/Orxooo/CCSkin/releases/latest)

## [1.2.3](https://github.com/Orxooo/CCSkin/releases/tag/v1.2.3) · 2026-12-10

- Fix startup after applying settings to Claude 18.57950.2. The local signature omits the vendor’s associated-domains entitlement. Restoring Claude recovers its original signature and entitlements.
- Apply the selected fonts to the sidebar, composer, and buttons after signing in to Claude. Reapply saved settings after updating from the earlier build.
- Support Electron frameworks containing both arm64 and x86_64. Update the enabled ASAR digest in each architecture.
- Load the font list in the background and queue operations that share a target. Use the Logs page to remove older backups that restoration no longer uses.

## [1.2.2](https://github.com/Orxooo/CCSkin/releases/tag/v1.2.2) · 2026-12-03

- Fix building the source with Xcode 26: the long string concatenation behind each Mods row footnote exceeded the type-checker limit. The footnote is now built in parts, with unchanged text.
- GitHub Actions builds the client on the macos-26 runner (default Xcode 26.6) and runs the engine, framework integrity, theme, style generation and Mods checks. Startup checks now run locally only.
- The injected script is unchanged from 1.2.1. Upgrading from 1.2.1 needs no reapply; when upgrading from an earlier version, apply again when prompted.

## [1.2.1](https://github.com/Orxooo/CCSkin/releases/tag/v1.2.1) · 2026-12-03

- The injected script handles only newly added nodes instead of rescanning the page and toggling its stylesheet on every change. On a synthetic page with about 39,000 elements, the extra cost per streamed update fell from about 11.9 ms to 0.16 ms. Targets with an earlier script show pending changes; apply again to update them.
- Prefix the injected script with a semicolon so it remains a separate statement after any preload ending.
- Fix guaranteed apply failures when Claude or the data directory is under `/tmp` or `/var`; process checks recognize both path spellings.
- Read signing entitlements with `codesign --xml` instead of the deprecated `:-` form.
- The docs and the apply confirmation explain that re-signing can stop Claude's built-in updates; restore before updating Claude.
- Keep the version in `shared/Version.swift`, split the workspace UI into per-page files, use one `l()` helper for inline bilingual copy, add GitHub Actions checks and remove an unused legacy icon.

## [1.2.0](https://github.com/Orxooo/CCSkin/releases/tag/v1.2.0) · 2026-10-31

- Support terminal fonts and scaling in Claude 4.4212.0's `ion-dist.asar` resources.
- Synchronize archive hashes and the enabled Electron 41+ framework integrity digest without disabling integrity validation.
- Sign affected Electron dependencies and Helpers with a consistent Apple certificate, preserving Helper entitlements and library validation. These targets require a local signing certificate.
- Separate write-access probing from style compatibility, fix misleading permission failures, and explain blocked application with a terminal-default reset action.
- Preserve complete backups, failed-startup rollback and exact vendor-signature restoration. Terminal scaling at 105%, startup and full restoration were verified on an independent Claude copy; actual session appearance still needs confirmation.

## [1.1.0](https://github.com/Orxooo/CCSkin/releases/tag/v1.1.0) · 2026-10-26

- Rename the app to CC#Skin and replace its icon.
- Add Mods management with 156 entries across four sources and custom repositories.
- Filter by source, category and installation status; sort by stars, updates or local views.
- Queue plugin installs, enable/disable, updates and removal.
- Align sidebar labels and filter controls; update repository and download links.
- Fix built-in terminal scaling: 110% and other scales now apply to both the loading placeholder and live terminal while keeping the vendor font and zoom logic.
- Extend the selected background to the composer surround, scroll fades, sidebar and plugin code panels in light and dark modes.

## [1.0.0](https://github.com/Orxooo/CCSkin/releases/tag/v1.0.0) · 2026-10-03

- Initial release with fonts, typography, colors and themes.
- Test copies, backup/restore, logs and release checks.
- Fix local font loading, startup after signing and test-copy execution.
