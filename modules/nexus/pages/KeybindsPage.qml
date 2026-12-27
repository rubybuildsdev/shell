pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.modules.nexus.common

PageBase {
    id: root

    property var binds: []
    property var overrides: []
    property string filter: ""
    property int editingIndex: -1
    property string statusText: ""

    readonly property var visibleBinds: binds.filter(b => {
        const q = filter.trim().toLowerCase();
        return !q || b.key.toLowerCase().includes(q) || b.action.toLowerCase().includes(q);
    })

    function splitFirstArg(s: string): var {
        let depth = 0;
        let inQuote = false;
        for (let i = 0; i < s.length; i++) {
            const c = s[i];
            if (c === '"' && s[i - 1] !== "\\")
                inQuote = !inQuote;
            if (inQuote)
                continue;
            if (c === "(" || c === "{" || c === "[")
                depth++;
            else if (c === ")" || c === "}" || c === "]")
                depth--;
            else if (c === "," && depth === 0)
                return [s.slice(0, i).trim(), s.slice(i + 1).trim()];
        }
        return [s.trim(), ""];
    }

    function parseKey(expr: string, mainMod: string): string {
        const parts = expr.split("..").map(p => p.trim());
        return parts.map(p => {
            if (p === "mainMod")
                return mainMod;
            const m = p.match(/^"(.*)"$/);
            return m ? m[1] : p;
        }).join("").trim();
    }

    function parseBinds(text: string): var {
        const modMatch = text.match(/local\s+mainMod\s*=\s*"([^"]+)"/);
        const mainMod = modMatch ? modMatch[1] : "SUPER";
        const out = [];
        for (const rawLine of text.split("\n")) {
            const line = rawLine.trim();
            if (!line.startsWith("hl.bind(") || line.startsWith("--"))
                continue;
            const inner = line.slice("hl.bind(".length).replace(/\)\s*$/, "");
            const [keyExpr, rest] = splitFirstArg(inner);
            if (!rest)
                continue;
            const key = parseKey(keyExpr, mainMod);
            out.push({
                key: key,
                action: rest.replace(/\s+/g, " "),
                rest: rest,
                line: line
            });
        }
        return out;
    }

    function parseOverrides(text: string): var {
        const out = [];
        let pendingOld = "";
        for (const rawLine of text.split("\n")) {
            const line = rawLine.trim();
            const un = line.match(/^hl\.unbind\("([^"]+)"\)$/);
            if (un) {
                pendingOld = un[1];
                continue;
            }
            if (line.startsWith("hl.bind(") && pendingOld) {
                const inner = line.slice("hl.bind(".length).replace(/\)\s*$/, "");
                const [keyExpr, rest] = splitFirstArg(inner);
                const m = keyExpr.match(/^"(.*)"$/);
                out.push({
                    oldKey: pendingOld,
                    newKey: m ? m[1] : keyExpr,
                    rest: rest
                });
                pendingOld = "";
            }
        }
        return out;
    }

    function overridesLua(): string {
        return overrides.map(o => `hl.unbind("${o.oldKey}")\nhl.bind("${o.newKey}", ${o.rest})`).join("\n") + (overrides.length ? "\n" : "");
    }

    function saveOverride(bind: var, newKey: string): void {
        const trimmed = newKey.trim();
        if (!trimmed || trimmed === bind.key)
            return;
        const next = overrides.filter(o => o.oldKey !== bind.key && o.newKey !== bind.key);
        next.push({
            oldKey: bind.key,
            newKey: trimmed,
            rest: bind.rest
        });
        overrides = next;
        const text = overridesLua();
        Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" > \"$HOME/.config/hypr/keybinds.lua\"", "sh", text]);
        Quickshell.execDetached(["hyprctl", "eval", `hl.unbind("${bind.key}")`]);
        Quickshell.execDetached(["hyprctl", "eval", `hl.bind("${trimmed}", ${bind.rest})`]);
        binds = binds.map(b => b.key === bind.key ? Object.assign({}, b, {
            key: trimmed
        }) : b);
        editingIndex = -1;
        statusText = Tr.tr("Shortcut changed to %1").arg(trimmed);
    }

    property Process fetchProc: Process {
        command: ["sh", "-c", "cat \"$HOME/.config/hypr/hyprland.lua\"; printf '\\n@@OVERRIDES@@\\n'; cat \"$HOME/.config/hypr/keybinds.lua\" 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("\n@@OVERRIDES@@\n");
                root.overrides = root.parseOverrides(parts[1] ?? "");
                let parsed = root.parseBinds(parts[0] ?? "");
                for (const o of root.overrides)
                    parsed = parsed.map(b => b.key === o.oldKey ? Object.assign({}, b, {
                        key: o.newKey
                    }) : b);
                root.binds = parsed;
            }
        }
    }

    Component.onCompleted: fetchProc.running = true

    title: Tr.tr("Keyboard shortcuts")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: Tr.tr("Shortcuts")
        }

        TextFieldRow {
            first: true
            label: Tr.tr("Search")
            subtext: Tr.tr("Filter by key or action")
            placeholderText: Tr.tr("Search shortcuts")
            onValueEdited: value => root.filter = value
        }

        InfoRow {
            visible: root.statusText
            icon: "check"
            label: root.statusText
        }

        Repeater {
            model: root.visibleBinds

            ColumnLayout {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                spacing: Tokens.spacing.extraSmall / 2

                RowButton {
                    icon: "keyboard"
                    text: modelData.key
                    subtext: modelData.action
                    trailingIcon: root.editingIndex === index ? "close" : "edit"
                    onClicked: root.editingIndex = root.editingIndex === index ? -1 : index
                }

                TextFieldRow {
                    visible: root.editingIndex === index
                    label: Tr.tr("New shortcut")
                    subtext: Tr.tr("For example SUPER + T, press Enter to save")
                    placeholderText: modelData.key
                    onEditingFinished: value => root.saveOverride(modelData, value)
                }
            }
        }

        InfoRow {
            visible: root.visibleBinds.length === 0
            icon: "search_off"
            label: Tr.tr("No shortcuts found")
        }
    }
}
