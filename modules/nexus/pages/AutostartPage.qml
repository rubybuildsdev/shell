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

    property var apps: []
    property string newName: ""
    property string newExec: ""
    property string statusText: ""

    function parseApps(text: string): var {
        const out = [];
        for (const block of text.split("\n@@FILE@@ ")) {
            const trimmed = block.trim();
            if (!trimmed)
                continue;
            const nl = trimmed.indexOf("\n");
            const file = nl === -1 ? trimmed : trimmed.slice(0, nl).trim();
            const body = nl === -1 ? "" : trimmed.slice(nl + 1);
            const fields = {};
            let inEntry = false;
            for (const line of body.split("\n")) {
                const t = line.trim();
                if (t.startsWith("["))
                    inEntry = t === "[Desktop Entry]";
                else if (inEntry && t.includes("=")) {
                    const eq = t.indexOf("=");
                    fields[t.slice(0, eq)] = t.slice(eq + 1);
                }
            }
            const hidden = (fields["Hidden"] ?? "false").toLowerCase() === "true";
            const gnome = (fields["X-GNOME-Autostart-enabled"] ?? "true").toLowerCase() !== "false";
            out.push({
                file: file,
                name: fields["Name"] ?? file.split("/").pop().replace(".desktop", ""),
                exec: fields["Exec"] ?? "",
                enabled: !hidden && gnome,
                custom: (fields["X-Caelestia-Custom"] ?? "false").toLowerCase() === "true"
            });
        }
        return out.sort((a, b) => a.name.localeCompare(b.name));
    }

    function setEnabled(app: var, enabled: bool): void {
        Quickshell.execDetached(["sh", "-c", "f=\"$1\"; v=\"$2\"; sed -i '/^Hidden=/d; /^X-GNOME-Autostart-enabled=/d' \"$f\"; sed -i \"s/^\\[Desktop Entry\\]/[Desktop Entry]\\nHidden=$v/\" \"$f\"", "sh", app.file, enabled ? "false" : "true"]);
        apps = apps.map(a => a.file === app.file ? Object.assign({}, a, {
            enabled: enabled
        }) : a);
    }

    function addApp(): void {
        const name = newName.trim();
        const exec = newExec.trim();
        if (!name || !exec) {
            statusText = Tr.tr("Fill in a name and a command first");
            return;
        }
        const slug = name.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "") || "custom-app";
        const content = `[Desktop Entry]\nType=Application\nName=${name}\nExec=${exec}\nX-GNOME-Autostart-enabled=true\nHidden=false\nX-Caelestia-Custom=true\n`;
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$HOME/.config/autostart\" && printf %s \"$2\" > \"$HOME/.config/autostart/$1.desktop\"", "sh", slug, content]);
        statusText = Tr.tr("Added %1").arg(name);
        newName = "";
        newExec = "";
        refreshTimer.restart();
    }

    function removeApp(app: var): void {
        Quickshell.execDetached(["rm", "-f", app.file]);
        apps = apps.filter(a => a.file !== app.file);
        statusText = Tr.tr("Removed %1").arg(app.name);
    }

    property Timer refreshTimer: Timer {
        interval: 600
        onTriggered: fetchProc.running = true
    }

    property Process fetchProc: Process {
        command: ["sh", "-c", "for f in \"$HOME\"/.config/autostart/*.desktop; do [ -f \"$f\" ] || continue; printf '\\n@@FILE@@ %s\\n' \"$f\"; cat \"$f\"; done"]
        stdout: StdioCollector {
            onStreamFinished: root.apps = root.parseApps(text)
        }
    }

    Component.onCompleted: fetchProc.running = true

    title: Tr.tr("Autostart")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: Tr.tr("Start on login")
        }

        InfoRow {
            visible: root.apps.length === 0
            first: true
            last: true
            icon: "rocket_launch"
            label: Tr.tr("No autostart apps")
            subtext: Tr.tr("Add one below")
        }

        Repeater {
            model: root.apps

            ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Tokens.spacing.extraSmall / 2

                ToggleRow {
                    text: modelData.name
                    subtext: modelData.exec
                    checked: modelData.enabled
                    onToggled: root.setEnabled(modelData, checked)
                }

                RowButton {
                    visible: modelData.custom
                    icon: "delete"
                    text: Tr.tr("Remove %1").arg(modelData.name)
                    onClicked: root.removeApp(modelData)
                }
            }
        }

        SectionHeader {
            text: Tr.tr("Add an app")
        }

        TextFieldRow {
            first: true
            label: Tr.tr("Name")
            placeholderText: Tr.tr("App name")
            onValueEdited: value => root.newName = value
        }

        TextFieldRow {
            label: Tr.tr("Command")
            subtext: Tr.tr("The command to run on login")
            placeholderText: Tr.tr("For example firefox")
            onValueEdited: value => root.newExec = value
            onEditingFinished: value => {
                root.newExec = value;
                root.addApp();
            }
        }

        RowButton {
            last: true
            icon: "add"
            text: Tr.tr("Add to autostart")
            onClicked: root.addApp()
        }

        InfoRow {
            visible: root.statusText
            icon: "check"
            label: root.statusText
        }
    }
}
