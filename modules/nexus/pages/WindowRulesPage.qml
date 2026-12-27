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

    property var rules: []
    property string newClass: ""
    property string newAction: "float"

    readonly property list<MenuItem> actionItems: [
        MenuItem { text: Tr.tr("Always float"); value: "float" },
        MenuItem { text: Tr.tr("Always tile"); value: "tile" },
        MenuItem { text: Tr.tr("Open on workspace 1"); value: "workspace 1" },
        MenuItem { text: Tr.tr("Open on workspace 2"); value: "workspace 2" },
        MenuItem { text: Tr.tr("Open on workspace 3"); value: "workspace 3" },
        MenuItem { text: Tr.tr("Open maximized"); value: "maximize" }
    ]

    function lua(): string {
        return rules.map(r => `hl.window_rule({ match = { class = "^(${r.class})$" }, ${r.action === "float" ? "float = true" : r.action === "tile" ? "tile = true" : r.action === "maximize" ? "maximize = true" : `workspace = "${r.action.split(" ")[1]}"`} })`).join("\n") + "\n";
    }

    function apply(): void {
        const text = lua();
        Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" > \"$HOME/.config/hypr/windowrules.lua\"; printf %s \"$2\" > \"$HOME/.config/hypr/windowrules.json\"", "sh", text, JSON.stringify(rules)]);
        Quickshell.execDetached(["hyprctl", "reload"]);
    }

    property Process fetchProc: Process {
        command: ["sh", "-c", "cat ~/.config/hypr/windowrules.json 2>/dev/null || echo '[]'"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.rules = JSON.parse(text);
                } catch (e) {
                    root.rules = [];
                }
            }
        }
    }

    Component.onCompleted: fetchProc.running = true

    title: Tr.tr("Window rules")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: Tr.tr("Rules")
        }

        InfoRow {
            visible: root.rules.length === 0
            icon: "info"
            label: Tr.tr("No rules yet")
            subtext: Tr.tr("Add one below, for example class kitty or google-chrome")
        }

        Repeater {
            model: root.rules

            RowButton {
                required property var modelData
                required property int index
                icon: "web_asset"
                text: modelData.class
                subtext: modelData.action
                trailingIcon: "delete"
                onClicked: {
                    root.rules = root.rules.filter((r, i) => i !== index);
                    root.apply();
                }
            }
        }

        SectionHeader {
            text: Tr.tr("Add rule")
        }

        TextFieldRow {
            first: true
            label: Tr.tr("App class")
            subtext: Tr.tr("Window class, for example kitty")
            placeholderText: "kitty"
            onValueEdited: value => root.newClass = value.trim()
        }

        SelectRow {
            label: Tr.tr("Action")
            menuItems: root.actionItems
            active: root.actionItems.find(i => i.value === root.newAction)
            onSelected: item => root.newAction = item.value
        }

        RowButton {
            last: true
            icon: "add"
            text: Tr.tr("Add rule")
            disabled: !root.newClass
            onClicked: {
                root.rules = [...root.rules, { class: root.newClass, action: root.newAction }];
                root.apply();
            }
        }
    }
}
