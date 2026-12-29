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

    property var opts: ({ lock: 180, dpms: 300, suspend: 600 })

    function apply(): void {
        const json = JSON.stringify([
            { timeout: opts.lock, idleAction: "lock" },
            { timeout: opts.dpms, idleAction: "dpms off" },
            { timeout: opts.suspend, idleAction: ["suspendThenHibernate"] }
        ]);
        Quickshell.execDetached(["sh", "-c", "python3 -c 'import json,pathlib,sys; p=pathlib.Path.home()/\".config/caelestia/shell.json\"; d=json.loads(p.read_text()) if p.exists() else {}; d.setdefault(\"general\",{})[\"idle\"]={\"timeouts\":json.loads(sys.argv[1])}; p.write_text(json.dumps(d,indent=4))' \"$1\"", "sh", json]);
    }

    function set(key: string, minutes: real): void {
        const next = Object.assign({}, opts);
        next[key] = Math.round(minutes) * 60;
        opts = next;
        apply();
    }

    property Process fetchProc: Process {
        command: ["sh", "-c", "cat ~/.config/caelestia/shell.json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const timeouts = JSON.parse(text)?.general?.idle?.timeouts ?? [];
                    const find = action => timeouts.find(t => JSON.stringify(t.idleAction).includes(action))?.timeout;
                    root.opts = {
                        lock: find("lock") ?? 180,
                        dpms: find("dpms") ?? 300,
                        suspend: find("suspend") ?? 600
                    };
                } catch (e) {}
            }
        }
    }

    Component.onCompleted: fetchProc.running = true

    title: Tr.tr("Lock and idle")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: Tr.tr("Idle timeouts")
        }

        StepperRow {
            first: true
            label: Tr.tr("Lock screen after")
            subtext: Tr.tr("Minutes of inactivity, 0 disables")
            value: root.opts.lock / 60
            from: 0
            to: 60
            onMoved: value => root.set("lock", value)
        }

        StepperRow {
            label: Tr.tr("Turn screen off after")
            subtext: Tr.tr("Minutes of inactivity, 0 disables")
            value: root.opts.dpms / 60
            from: 0
            to: 60
            onMoved: value => root.set("dpms", value)
        }

        StepperRow {
            last: true
            label: Tr.tr("Suspend after")
            subtext: Tr.tr("Minutes of inactivity, 0 disables")
            value: root.opts.suspend / 60
            from: 0
            to: 120
            onMoved: value => root.set("suspend", value)
        }

        SectionHeader {
            text: Tr.tr("Lock screen")
        }

        SelectRow {
            first: true
            label: Tr.tr("Profile picture shape")
            subtext: Tr.tr("Shape of the photo on the lock screen")
            menuItems: [
                MenuItem { text: "ClamShell"; value: "ClamShell" },
                MenuItem { text: "Circle"; value: "Circle" },
                MenuItem { text: "Square"; value: "Square" },
                MenuItem { text: "Arch"; value: "Arch" },
                MenuItem { text: "Diamond"; value: "Diamond" },
                MenuItem { text: "Pentagon"; value: "Pentagon" },
                MenuItem { text: "Gem"; value: "Gem" },
                MenuItem { text: "Sunny"; value: "Sunny" },
                MenuItem { text: "VerySunny"; value: "VerySunny" },
                MenuItem { text: "Cookie4Sided"; value: "Cookie4Sided" },
                MenuItem { text: "Cookie9Sided"; value: "Cookie9Sided" },
                MenuItem { text: "Clover4Leaf"; value: "Clover4Leaf" },
                MenuItem { text: "SoftBurst"; value: "SoftBurst" },
                MenuItem { text: "Ghostish"; value: "Ghostish" },
                MenuItem { text: "Fan"; value: "Fan" },
                MenuItem { text: "Slanted"; value: "Slanted" }
            ]
            active: menuItems.find(i => i.value === GlobalConfig.lock.profileShape)
            fallbackText: GlobalConfig.lock.profileShape
            onSelected: item => GlobalConfig.lock.profileShape = item.value
        }

        SliderRow {
            label: Tr.tr("Rotation speed")
            subtext: Tr.tr("Seconds for one full turn, bigger is slower")
            value: GlobalConfig.lock.profileRotateSeconds
            from: 4
            to: 60
            stepSize: 1
            suffix: " s"
            onMoved: value => GlobalConfig.lock.profileRotateSeconds = Math.round(value)
        }

        SliderRow {
            label: Tr.tr("Profile picture size")
            value: GlobalConfig.lock.profileSizePercent
            from: 40
            to: 100
            stepSize: 1
            suffix: "%"
            onMoved: value => GlobalConfig.lock.profileSizePercent = Math.round(value)
        }

        ToggleRow {
            last: true
            text: Tr.tr("Rotate profile picture shape")
            subtext: Tr.tr("Slowly spin the shape, photo stays still")
            checked: GlobalConfig.lock.profileRotate
            onToggled: GlobalConfig.lock.profileRotate = checked
        }

        InfoRow {
            icon: "info"
            label: Tr.tr("Takes effect after restarting the shell")
        }
    }
}
