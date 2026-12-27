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

    property string family: ""

    readonly property list<MenuItem> fontItems: [
        MenuItem { text: "Rubik"; value: "Rubik" },
        MenuItem { text: "Inter"; value: "Inter" },
        MenuItem { text: "Adwaita Sans"; value: "Adwaita Sans" },
        MenuItem { text: "DejaVu Sans"; value: "DejaVu Sans" },
        MenuItem { text: "CaskaydiaCove Nerd Font"; value: "CaskaydiaCove Nerd Font" }
    ]

    function apply(name: string): void {
        family = name;
        Quickshell.execDetached(["sh", "-c", "python3 -c 'import json,pathlib,sys; p=pathlib.Path.home()/\".config/caelestia/shell.json\"; d=json.loads(p.read_text()) if p.exists() else {}; font=d.setdefault(\"appearance\",{}).setdefault(\"font\",{}); [font.setdefault(s,{}).setdefault(z,{}) .update({\"family\":sys.argv[1]}) for s in (\"headline\",\"title\",\"body\",\"label\") for z in (\"large\",\"medium\",\"small\")]; p.write_text(json.dumps(d,indent=4))' \"$1\"", "sh", name]);
    }

    property Process fetchProc: Process {
        command: ["sh", "-c", "cat ~/.config/caelestia/shell.json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.family = JSON.parse(text)?.appearance?.font?.body?.medium?.family ?? "";
                } catch (e) {}
            }
        }
    }

    Component.onCompleted: fetchProc.running = true

    isSubPage: true
    title: Tr.tr("Font")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: Tr.tr("Shell font")
        }

        SelectRow {
            first: true
            label: Tr.tr("Font family")
            subtext: Tr.tr("Used across the whole shell")
            menuItems: root.fontItems
            active: root.fontItems.find(i => i.value === root.family)
            fallbackText: root.family || "Rubik"
            onSelected: item => root.apply(item.value)
        }

        TextFieldRow {
            label: Tr.tr("Custom font")
            subtext: Tr.tr("Exact installed font family name, press Enter")
            placeholderText: "Font name"
            onEditingFinished: value => {
                if (value.trim())
                    root.apply(value.trim());
            }
        }

        InfoRow {
            last: true
            icon: "info"
            label: Tr.tr("Takes effect after restarting the shell")
        }
    }
}
