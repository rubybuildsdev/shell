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

        InfoRow {
            icon: "info"
            label: Tr.tr("Takes effect after restarting the shell")
        }
    }
}
