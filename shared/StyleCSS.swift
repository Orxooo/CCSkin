// Copyright (C) 2026 Orxooo
// SPDX-License-Identifier: GPL-3.0-only
import Foundation
import CoreText

enum StyleCSS {
    static let zones: [String: String] = [
        "reply": ".font-claude-response, [data-testid=assistant-message]",
        "block": "pre, :not(pre) > code",
        "diff": "[data-diff], [data-diff-container]",
        "editor": ".cm-content, .cm-gutters"
    ]
    // Attributes that can make an existing element start matching a zone selector.
    static let zoneAttributes = ["class", "data-diff", "data-diff-container", "data-testid"]

    static func make(_ input: [String: Any]) throws -> String {
        let config = try StyleSchema.validated(StyleSchema.portable(input))
        func string(_ key: String) -> String { config[key] as? String ?? "" }
        func numeric(_ key: String) -> Double { StyleSchema.number(config, key) }
        func css(_ value: Double) -> String { StyleSchema.cssNumber(value) }
        func quoted(_ text: String) -> String {
            "\"" + text.replacingOccurrences(of:"\\",with:"\\\\").replacingOccurrences(of:"\"",with:"\\\"") + "\""
        }
        var rules: [String] = ["/* claudefont stylesheet 1 */"]
        func face(_ alias: String, family: String, range: String, scale: Double) {
            guard !family.isEmpty else { return }
            // CSS local() identifies a font face by PostScript/full name, while
            // the client selects a family. Resolve that face through CoreText.
            let font = CTFontCreateWithName(family as CFString,12,nil)
            let resolved = [CTFontCopyPostScriptName(font) as String,CTFontCopyFullName(font) as String,CTFontCopyFamilyName(font) as String]
            let matches = resolved.contains { $0.caseInsensitiveCompare(family) == .orderedSame }
            let names = matches ? Array(resolved.prefix(2)) + [family] : [family]
            var seen = Set<String>()
            let sources = names.filter { seen.insert($0).inserted }.map { "local(\(quoted($0)))" }.joined(separator:",")
            rules.append("@font-face{font-family:\(quoted(alias));src:\(sources);unicode-range:\(range);size-adjust:\(css(scale))%;font-display:swap;}")
        }
        let han = "U+2E80-2EFF,U+3000-303F,U+3400-4DBF,U+4E00-9FFF,U+F900-FAFF,U+FF00-FFEF"
        let latinBody = "U+0020-007E,U+00C0-024F"
        let scope = string("scope")
        var bodyFaces: [String] = [], uiFaces: [String] = []
        if scope != "latin" {
            face("CFHanBody", family: string("font"), range: han, scale: numeric("font_scale"))
            face("CFHanUI", family: string("font"), range: han, scale: numeric("font_scale_ui"))
            bodyFaces.append("CFHanBody"); uiFaces.append("CFHanUI")
        }
        if scope != "cjk", !string("font_latin").isEmpty {
            face("CFLatinBody", family: string("font_latin"), range: latinBody, scale: numeric("font_scale_latin"))
            bodyFaces.append("CFLatinBody")
            if string("latin_scope") == "all" {
                face("CFLatinUI", family: string("font_latin"), range: "U+0020-007E", scale: numeric("font_scale_ui"))
                uiFaces.append("CFLatinUI")
            }
        }
        func stack(_ faces: [String], suffix: String) -> String {
            (faces.map(quoted) + [suffix]).joined(separator: ",")
        }
        if !bodyFaces.isEmpty {
            rules.append(":root{--font-anthropic-serif:\(stack(bodyFaces,suffix:"anthropic-serif,Georgia,serif")) !important;}")
        }
        if !uiFaces.isEmpty {
            rules.append(":root{--font-anthropic-sans:\(stack(uiFaces,suffix:"anthropic-sans,system-ui,sans-serif")) !important;}")
            let systemFallback = "ui-sans-serif,system-ui,-apple-system,Segoe UI,Roboto,PingFang SC,PingFang TC,Hiragino Sans,Anthropic Ratio Fallback,Apple SD Gothic Neo,sans-serif"
            let systemStack = stack(uiFaces,suffix:systemFallback)
            rules.append(":root{--font-sans:\(systemStack) !important;--cds-font-system:\(systemStack) !important;}")
        }
        let prose = zones["reply"]!
        if string("mode") == "brute", !bodyFaces.isEmpty {
            rules.append("\(prose){font-family:\(stack(bodyFaces,suffix:"anthropic-serif,Georgia,serif")) !important;}")
        }
        if !string("font_mono").isEmpty {
            rules.append("[data-claudefont-mono]{font-family:\(quoted(string("font_mono"))),monospace !important;font-size:calc(var(--cf-natural-size,1em) * \(css(numeric("font_mono_scale")/100))) !important;}")
        }
        if numeric("body_line_height") > 0 {
            rules.append("\(prose){line-height:\(css(numeric("body_line_height"))) !important;}")
        }
        if numeric("paragraph_spacing") > 0 {
            rules.append(".font-claude-response p,[data-testid=assistant-message] p{margin-block:\(css(numeric("paragraph_spacing")))px !important;}")
        }
        if numeric("reading_width") > 0 {
            rules.append("\(prose){max-width:min(100%,\(css(numeric("reading_width")))px) !important;}")
        }
        if numeric("code_line_height") > 0 {
            rules.append("pre,code,.cm-content{line-height:\(css(numeric("code_line_height"))) !important;}")
        }
        switch string("code_ligatures") {
        case "on": rules.append("pre,code,.cm-content{font-variant-ligatures:normal !important;font-feature-settings:\"liga\" 1,\"calt\" 1 !important;}")
        case "off": rules.append("pre,code,.cm-content{font-variant-ligatures:none !important;font-feature-settings:\"liga\" 0,\"calt\" 0 !important;}")
        default: break
        }
        for zone in ["reply", "block", "diff", "editor"] {
            let family = string("code_font_" + zone)
            let scale = numeric("code_scale_" + zone)
            guard !family.isEmpty || scale != 100 else { continue }
            var declarations = "font-size:calc(var(--cf-natural-size,1em) * \(css(scale/100))) !important;"
            if !family.isEmpty { declarations += "font-family:\(quoted(family)),monospace !important;" }
            rules.append("[data-claudefont-zone=\(zone)]{\(declarations)}")
        }
        func pageSurfaces(_ root: String, color: String, light: Bool = false) {
            let scope = light ? ":not([data-mode=dark]):not([data-mode=dark] *)" : ""
            // Code's composer surround, masking shadows and scroll fades consume
            // page tokens rather than body background. Keep raised surfaces intact.
            rules.append("\(root),\(root) .cds-root\(scope){--cds-page-bg:\(color) !important;--epitaxy-transcript-surface:\(color) !important;}")
            // Desktop and web frame variants redeclare their sidebar tokens locally.
            rules.append("\(root) .dframe-root\(scope),\(root) .dframe-sidebar\(scope),\(root) .dframe-sidebar-body\(scope){--df-sidebar-bg:\(color) !important;--df-web-sidebar-bg:\(color) !important;--df-web-sidebar-bg-image:none !important;}")
            // Mods such as paneline draw code panels in an open shadow root. Its
            // semantic panel token inherits through the plugin host; syntax colors
            // and the native code/input surfaces retain their own styles.
            rules.append("\(root) [data-plugin-drawn]\(scope){--cds-surface-panel:\(color) !important;--cds-surface-1:\(color) !important;}")
        }
        if !string("bg_color").isEmpty {
            let light = ":root:not(.dark):not([data-theme=dark]):not([data-mode=dark])"
            rules.append("\(light) body,\(light) main,\(light) .bg-bg-000{background-color:\(string("bg_color")) !important;}")
            pageSurfaces(light,color:string("bg_color"),light:true)
        }
        if let palette = StyleSchema.palette(config) {
            let selectors = [":root.dark", ":root[data-theme=dark]", ":root[data-mode=dark]", ":host-context(.dark)", ":host-context([data-theme=dark])", ":host-context([data-mode=dark])"]
            for root in selectors {
                pageSurfaces(root,color:palette["bg"]!)
                rules.append("\(root) body,\(root) main,\(root) .bg-bg-000{background-color:\(palette["bg"]!) !important;color:\(palette["text"]!) !important;}")
                rules.append("\(root) a{color:\(palette["link"]!) !important;}")
                rules.append("\(root) pre,\(root) pre code,\(root) .cm-editor{background-color:\(palette["code"]!) !important;color:\(palette["text"]!) !important;}")
                rules.append("\(root) [data-line-type=addition],\(root) [data-line-type=change-addition]{background-color:\(palette["added"]!) !important;}")
                rules.append("\(root) [data-line-type=deletion],\(root) [data-line-type=change-deletion]{background-color:\(palette["removed"]!) !important;}")
            }
        }
        rules.append("[data-claudefont-mono] code,[data-claudefont-zone=block] code{font-family:inherit !important;font-size:inherit !important;line-height:inherit !important;}")
        return rules.joined(separator: "\n") + "\n"
    }
}

// Renderer preload payload: styles and DOM attributes only, no network or application APIs.
enum RendererScript {
    static let marker = "/* claudefont-renderer-1 */"
    static func make(css: String) -> String {
        func json(_ object: Any, _ fallback: String) -> String {
            (try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])).map { String(decoding: $0, as: UTF8.self) } ?? fallback
        }
        let encoded = Data(css.utf8).base64EncodedString()
        // The leading semicolon keeps the payload a separate statement whatever the preload ends with.
        return "\n" + marker + "\n;" + #"""
        (() => {
          if (typeof document === 'undefined') return;
          const sheet = new TextDecoder().decode(Uint8Array.from(atob('__ENCODED__'), character => character.charCodeAt(0)));
          const zones = Object.entries(__SELECTORS__);
          const roots = new WeakSet(), placed = new WeakMap(), sheets = new Set();
          const dirty = new Set(), added = new Set(), changed = new Set();
          let queued = false;
          const nested = element => element.tagName === 'CODE' && element.closest('pre');
          const containerOf = root => root === document ? document.head : root;
          // Keep one stylesheet last in each root so it follows the page's own styles.
          const place = root => {
            const container = containerOf(root);
            if (!container) return;
            let style = placed.get(container);
            if (!style || !container.contains(style)) {
              style = container.querySelector('style[data-claudefont-sheet]');
              if (!style) {
                style = document.createElement('style');
                style.setAttribute('data-claudefont-sheet', '1');
                style.textContent = sheet;
                container.append(style);
              }
              placed.set(container, style);
              sheets.add(style);
            }
            if (style.parentNode === container && container.lastChild !== style) container.append(style);
          };
          const inspect = (element, mono, zoned) => {
            if (element.matches('pre,code') && !nested(element)) mono.add(element);
            for (const [zone, selector] of zones) {
              if (element.matches(selector) && !(zone === 'block' && nested(element))) zoned.set(element, zone);
            }
          };
          // Only added subtrees are scanned, so streamed text never rescans the page.
          const collect = (node, mono, zoned, hosts) => {
            const within = selector => {
              const found = Array.from(node.querySelectorAll(selector));
              if (node.nodeType === 1 && node.matches(selector)) found.unshift(node);
              return found;
            };
            within('pre,code').forEach(element => { if (!nested(element)) mono.add(element); });
            for (const [zone, selector] of zones) {
              within(selector).forEach(element => { if (!(zone === 'block' && nested(element))) zoned.set(element, zone); });
            }
            within('*').forEach(element => { if (element.shadowRoot && !roots.has(element.shadowRoot)) hosts.add(element); });
          };
          const mark = (mono, zoned) => {
            const pending = [...new Set([...mono, ...zoned.keys()])].filter(element => !element.style.getPropertyValue('--cf-natural-size'));
            if (pending.length) {
              // Measure unstyled sizes with every sheet off, including nodes below scaled ancestors.
              sheets.forEach(style => { if (!style.isConnected) sheets.delete(style); });
              const active = [...sheets].filter(style => style.sheet && !style.sheet.disabled);
              active.forEach(style => { style.sheet.disabled = true; });
              const sizes = pending.map(element => getComputedStyle(element).fontSize);
              active.forEach(style => { style.sheet.disabled = false; });
              pending.forEach((element, index) => element.style.setProperty('--cf-natural-size', sizes[index]));
            }
            mono.forEach(element => { if (element.getAttribute('data-claudefont-mono') !== '1') element.setAttribute('data-claudefont-mono', '1'); });
            zoned.forEach((zone, element) => { if (element.getAttribute('data-claudefont-zone') !== zone) element.setAttribute('data-claudefont-zone', zone); });
          };
          const attach = root => {
            if (!root || roots.has(root) || !containerOf(root)) return;
            roots.add(root);
            new MutationObserver(records => {
              for (const record of records) {
                if (record.type === 'childList') record.addedNodes.forEach(node => { if (node.nodeType === 1) added.add(node); });
                else changed.add(record.target);
              }
              dirty.add(root);
              if (!queued) { queued = true; queueMicrotask(flush); }
            }).observe(root, { childList: true, subtree: true, attributes: true, attributeFilter: __ATTRIBUTES__ });
            dirty.add(root);
            added.add(root);
          };
          const flush = () => {
            queued = false;
            while (dirty.size || added.size || changed.size) {
              const scopes = [...dirty], nodes = [...added], elements = [...changed];
              dirty.clear(); added.clear(); changed.clear();
              scopes.forEach(place);
              const mono = new Set(), zoned = new Map(), hosts = new Set();
              nodes.forEach(node => { if (node.isConnected) collect(node, mono, zoned, hosts); });
              elements.forEach(element => { if (element.isConnected) inspect(element, mono, zoned); });
              mark(mono, zoned);
              hosts.forEach(host => attach(host.shadowRoot));
            }
          };
          // attachShadow on an existing host emits no mutation, so look for new roots once a second.
          const discover = root => {
            for (const element of root.querySelectorAll('*')) {
              const shadow = element.shadowRoot;
              if (shadow) { if (roots.has(shadow)) discover(shadow); else attach(shadow); }
            }
          };
          const start = () => { attach(document); flush(); };
          if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start, { once: true });
          else start();
          setInterval(() => { if (roots.has(document)) discover(document); else attach(document); flush(); }, 1000);
        })();
        """#.replacingOccurrences(of: "__ENCODED__", with: encoded)
            .replacingOccurrences(of: "__SELECTORS__", with: json(StyleCSS.zones, "{}"))
            .replacingOccurrences(of: "__ATTRIBUTES__", with: json(StyleCSS.zoneAttributes, "[]")) + "\n"
    }
}
