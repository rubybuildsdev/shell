pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.modules.nexus.common

PageBase {
    id: root

    property var monitors: []
    property string statusText: ""
    property string previousLua: ""
    property string pendingLua: ""
    property bool awaitingConfirm: false
    property int confirmSeconds: 15
    property bool identifying: false
    property string customScaleFor: ""
    property var queuedApply: null

    readonly property var primary: monitors.find(m => m.name.startsWith("eDP")) ?? monitors[0] ?? null
    readonly property var external: monitors.find(m => primary && m.name !== primary.name) ?? null
    readonly property bool hasExternal: external !== null

    readonly property string currentMode: {
        if (!hasExternal)
            return "primary";
        if (external.disabled)
            return "primary";
        if (primary.disabled)
            return "external";
        if (external.mirrorOf !== "none" || primary.mirrorOf !== "none")
            return "mirror";
        return "extended";
    }

    readonly property list<MenuItem> modeItems: [
        MenuItem { text: Tr.tr("Extended"); value: "extended" },
        MenuItem { text: Tr.tr("Mirror"); value: "mirror" },
        MenuItem { text: Tr.tr("External only"); value: "external" },
        MenuItem { text: Tr.tr("Primary only"); value: "primary" }
    ]

    readonly property list<MenuItem> arrangementItems: [
        MenuItem { text: Tr.tr("External on the left"); value: "left" },
        MenuItem { text: Tr.tr("External on the right"); value: "right" },
        MenuItem { text: Tr.tr("External above"); value: "above" },
        MenuItem { text: Tr.tr("External below"); value: "below" }
    ]

    function validScales(m: var): var {
        const out = [];
        for (let percent = 50; percent <= 300; percent += 5) {
            const scale = percent / 100;
            if (Number.isInteger(m.width / scale) && Number.isInteger(m.height / scale))
                out.push(percent);
        }
        return out;
    }

    function nearestValidScale(m: var, percent: real): real {
        const valid = validScales(m);
        return valid.reduce((best, v) => Math.abs(v - percent) < Math.abs(best - percent) ? v : best, valid[0] ?? 100);
    }

    function modeOf(m: var): string {
        if (m.width > 0 && m.height > 0 && m.refreshRate > 0)
            return `${m.width}x${m.height}@${m.refreshRate.toFixed(2)}`;
        return (m.availableModes?.[0] ?? "1920x1080@60.00Hz").replace("Hz", "");
    }

    function logicalSize(m: var): var {
        const swapped = m.transform % 2 === 1;
        const scale = m.scale > 0 ? m.scale : 1;
        const parts = modeOf(m).split("x");
        const w = m.width > 0 ? m.width : parseInt(parts[0]);
        const h = m.height > 0 ? m.height : parseInt(parts[1]);
        return {
            w: Math.round((swapped ? h : w) / scale),
            h: Math.round((swapped ? w : h) / scale)
        };
    }

    function luaFor(list: var): string {
        return list.map(c => {
            if (c.disabled)
                return `hl.monitor({ output = "${c.output}", disabled = true })`;
            let s = `hl.monitor({ output = "${c.output}", disabled = false, mode = "${c.mode}", position = "${c.position}", scale = ${c.scale}, transform = ${c.transform}`;
            if (c.mirror)
                s += `, mirror = "${c.mirror}"`;
            return s + " })";
        }).join("\n") + "\n";
    }

    function apply(list: var, onlyOutput: string): void {
        queuedApply = [list, onlyOutput];
        applyTimer.restart();
    }

    function applyNow(list: var, onlyOutput: string): void {
        if (!awaitingConfirm)
            previousLua = luaFor(monitors.map(m => {
            const c = baseConfig(m);
            if (currentMode === "mirror" && m.name !== primary.name)
                c.mirror = primary.name;
            return c;
            }));
        pendingLua = luaFor(list);
        const lines = list.filter(c => !onlyOutput || c.output === onlyOutput).map(c => luaFor([c]).trim());
        if (lines.length)
            Quickshell.execDetached(["hyprctl", "eval", lines.join("\n")]);
        statusText = Tr.tr("Keep these display settings?");
        awaitingConfirm = true;
        confirmSeconds = 15;
        confirmTimer.restart();
        refreshTimer.restart();
    }

    function baseConfig(m: var): var {
        return {
            output: m.name,
            mode: modeOf(m),
            position: `${m.x}x${m.y}`,
            scale: m.scale,
            transform: m.transform,
            disabled: m.disabled,
            mirror: ""
        };
    }

    function applyMode(mode: string): void {
        if (!hasExternal)
            return;
        const p = baseConfig(primary);
        const e = baseConfig(external);
        const ps = logicalSize(primary);
        const es = logicalSize(external);
        if (mode === "primary") {
            p.disabled = false;
            p.position = "0x0";
            e.disabled = true;
        } else if (mode === "external") {
            e.disabled = false;
            e.position = "0x0";
            p.disabled = true;
        } else if (mode === "mirror") {
            p.disabled = false;
            p.position = "0x0";
            e.disabled = false;
            e.position = "0x0";
            e.mirror = primary.name;
        } else {
            p.disabled = false;
            e.disabled = false;
            if (external.x < primary.x) {
                e.position = "0x0";
                p.position = `${es.w}x0`;
            } else if (external.y < primary.y) {
                e.position = "0x0";
                p.position = `0x${es.h}`;
            } else if (external.y > primary.y) {
                p.position = "0x0";
                e.position = `0x${ps.h}`;
            } else {
                p.position = "0x0";
                e.position = `${ps.w}x0`;
            }
        }
        const rest = monitors.filter(m => m.name !== primary.name && m.name !== external.name).map(m => {
            const c = baseConfig(m);
            if (mode === "primary")
                c.disabled = true;
            else if (mode === "mirror") {
                c.disabled = false;
                c.position = "0x0";
                c.mirror = primary.name;
            } else
                c.disabled = false;
            return c;
        });
        apply([p, e, ...rest]);
    }

    function applyArrangement(where: string): void {
        if (!hasExternal)
            return;
        const p = baseConfig(primary);
        const e = baseConfig(external);
        const ps = logicalSize(primary);
        const es = logicalSize(external);
        p.disabled = false;
        e.disabled = false;
        if (where === "left") {
            e.position = "0x0";
            p.position = `${es.w}x0`;
        } else if (where === "above") {
            e.position = "0x0";
            p.position = `0x${es.h}`;
        } else if (where === "below") {
            p.position = "0x0";
            e.position = `0x${ps.h}`;
        } else {
            p.position = "0x0";
            e.position = `${ps.w}x0`;
        }
        apply([p, e]);
    }

    function updateMonitor(m: var, changes: var): void {
        const list = monitors.map(mon => {
            const c = baseConfig(mon);
            if (mon.name === m.name || changes.transform !== undefined && currentMode === "mirror")
                Object.assign(c, changes);
            if (currentMode === "mirror" && mon.name !== primary.name)
                c.mirror = primary.name;
            return c;
        });
        if ((changes.transform !== undefined || changes.scale !== undefined || changes.mode !== undefined) && currentMode === "extended") {
            const changed = list.find(c => c.output === m.name);
            const swapped = changed.transform % 2 === 1;
            const parts = changed.mode.split("x");
            const w = Math.round((swapped ? parseInt(parts[1]) : parseInt(parts[0])) / changed.scale);
            const h = Math.round((swapped ? parseInt(parts[0]) : parseInt(parts[1].split("@")[0])) / changed.scale);
            let x = 0;
            const ordered = [...list].sort((a, b) => {
                const ma = monitors.find(mon => mon.name === a.output);
                const mb = monitors.find(mon => mon.name === b.output);
                return ma.y !== mb.y ? ma.y - mb.y : ma.x - mb.x;
            });
            for (const c of ordered) {
                if (c.disabled)
                    continue;
                c.position = `${x}x0`;
                const cs = c.output === m.name ? { w, h } : logicalSize(monitors.find(mon => mon.name === c.output));
                x += cs.w;
            }
            apply(list);
            return;
        }
        apply(list, currentMode === "mirror" && changes.transform !== undefined ? "" : m.name);
    }

    function revert(): void {
        confirmTimer.stop();
        awaitingConfirm = false;
        Quickshell.execDetached(["hyprctl", "eval", previousLua.trim()]);
        statusText = Tr.tr("Reverted");
        refreshTimer.restart();
    }

    property Timer applyTimer: Timer {
        interval: 350
        onTriggered: if (root.queuedApply) root.applyNow(root.queuedApply[0], root.queuedApply[1])
    }

    property Timer identifyTimer: Timer {
        interval: 3000
        onTriggered: root.identifying = false
    }

    property Timer confirmTimer: Timer {
        interval: 1000
        repeat: true
        onTriggered: {
            root.confirmSeconds--;
            if (root.confirmSeconds <= 0)
                root.revert();
        }
    }

    property Timer refreshTimer: Timer {
        interval: 900
        onTriggered: fetchProc.running = true
    }

    property Process fetchProc: Process {
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text);
                    const pick = list => JSON.stringify(list.map(m => [m.name, m.width, m.height, m.refreshRate, m.x, m.y, m.scale, m.transform, m.disabled, m.mirrorOf]));
                    if (pick(parsed) !== pick(root.monitors))
                        root.monitors = parsed;
                } catch (e) {
                    root.statusText = Tr.tr("Could not read displays");
                }
            }
        }
    }

    property Timer pollTimer: Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: fetchProc.running = true
    }

    Component.onCompleted: fetchProc.running = true

    title: Tr.tr("Display")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            visible: root.hasExternal
            text: Tr.tr("Mode")
        }

        SelectRow {
            first: true
            visible: root.hasExternal
            label: Tr.tr("Display mode")
            subtext: root.hasExternal ? Tr.tr("How the external display is used") : Tr.tr("Connect an external display to change this")
            menuItems: root.modeItems
            active: root.modeItems.find(i => i.value === root.currentMode)
            onSelected: item => root.applyMode(item.value)
        }

        RowButton {
            visible: root.hasExternal
            icon: "monitor"
            text: Tr.tr("Identify displays")
            subtext: Tr.tr("Show a big number on each display")
            onClicked: {
                root.identifying = true;
                root.identifyTimer.restart();
            }
        }

        SelectRow {
            last: true
            visible: root.hasExternal && root.currentMode === "extended"
            label: Tr.tr("Arrangement")
            subtext: Tr.tr("Where the external display sits")
            menuItems: root.arrangementItems
            active: root.arrangementItems.find(i => i.value === (root.external?.x < root.primary?.x ? "left" : root.external?.y < root.primary?.y ? "above" : root.external?.y > root.primary?.y ? "below" : "right"))
            onSelected: item => root.applyArrangement(item.value)
        }


        Item {
            id: canvas
            visible: root.hasExternal && root.currentMode === "extended"
            Layout.fillWidth: true
            Layout.preferredHeight: 230

            readonly property var enabledMonitors: root.monitors.filter(m => !m.disabled)
            readonly property real minX: enabledMonitors.length ? Math.min(...enabledMonitors.map(m => m.x)) : 0
            readonly property real minY: enabledMonitors.length ? Math.min(...enabledMonitors.map(m => m.y)) : 0
            readonly property real maxX: enabledMonitors.length ? Math.max(...enabledMonitors.map(m => m.x + root.logicalSize(m).w)) : 1
            readonly property real maxY: enabledMonitors.length ? Math.max(...enabledMonitors.map(m => m.y + root.logicalSize(m).h)) : 1
            readonly property real factor: Math.min((width - 32) / Math.max(1, maxX - minX), (height - 32) / Math.max(1, maxY - minY))

            Repeater {
                model: canvas.enabledMonitors

                Rectangle {
                    id: box
                    required property var modelData
                    readonly property var size: root.logicalSize(modelData)
                    x: 16 + (modelData.x - canvas.minX) * canvas.factor
                    y: 16 + (modelData.y - canvas.minY) * canvas.factor
                    width: size.w * canvas.factor
                    height: size.h * canvas.factor
                    radius: Tokens.rounding.medium
                    color: Colours.palette.primaryContainer
                    border.width: 2
                    border.color: Colours.palette.primary
                    z: dragArea.drag.active ? 2 : 1

                    StyledText {
                        anchors.centerIn: parent
                        text: box.modelData?.name
                        color: Colours.palette.onPrimaryContainer
                        font: Tokens.font.label.medium
                    }

                    MouseArea {
                        id: dragArea
                        anchors.fill: parent
                        drag.target: box
                        cursorShape: Qt.SizeAllCursor
                        onReleased: {
                            let nx = canvas.minX + (box.x - 16) / canvas.factor;
                            let ny = canvas.minY + (box.y - 16) / canvas.factor;
                            const others = canvas.enabledMonitors.filter(m => m.name !== box.modelData?.name);
                            for (const o of others) {
                                const os = root.logicalSize(o);
                                const bs = root.logicalSize(box.modelData);
                                if (Math.abs(nx - (o.x + os.w)) < 60) nx = o.x + os.w;
                                if (Math.abs(nx + bs.w - o.x) < 60) nx = o.x - bs.w;
                                if (Math.abs(nx - o.x) < 60) nx = o.x;
                                if (Math.abs(ny - (o.y + os.h)) < 60) ny = o.y + os.h;
                                if (Math.abs(ny + bs.h - o.y) < 60) ny = o.y - bs.h;
                                if (Math.abs(ny - o.y) < 60) ny = o.y;
                            }
                            const bs2 = root.logicalSize(box.modelData);
                            for (const o of others) {
                                const os2 = root.logicalSize(o);
                                if (nx < o.x + os2.w && nx + bs2.w > o.x && ny < o.y + os2.h && ny + bs2.h > o.y) {
                                    const pushLeft = Math.abs(nx + bs2.w - o.x);
                                    const pushRight = Math.abs(nx - (o.x + os2.w));
                                    const pushUp = Math.abs(ny + bs2.h - o.y);
                                    const pushDown = Math.abs(ny - (o.y + os2.h));
                                    const nearest = Math.min(pushLeft, pushRight, pushUp, pushDown);
                                    if (nearest === pushLeft) nx = o.x - bs2.w;
                                    else if (nearest === pushRight) nx = o.x + os2.w;
                                    else if (nearest === pushUp) ny = o.y - bs2.h;
                                    else ny = o.y + os2.h;
                                }
                            }
                            const positions = {};
                            for (const m of root.monitors)
                                positions[m.name] = m.name === box.modelData?.name ? { x: Math.round(nx), y: Math.round(ny) } : { x: m.x, y: m.y };
                            const offX = Math.min(...Object.values(positions).map(v => v.x));
                            const offY = Math.min(...Object.values(positions).map(v => v.y));
                            const list = root.monitors.map(m => {
                                const c = root.baseConfig(m);
                                c.position = `${positions[m.name].x - offX}x${positions[m.name].y - offY}`;
                                return c;
                            });
                            root.apply(list);
                        }
                    }
                }
            }
        }

        Repeater {
            model: root.monitors

            ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Tokens.spacing.extraSmall / 2

                SectionHeader {
                    text: `${modelData?.name} · ${modelData.description}`
                }

                InfoRow {
                    first: true
                    icon: "monitor"
                    label: modelData.disabled ? Tr.tr("Off") : `${modelData.width}×${modelData.height} @ ${Math.round(modelData.refreshRate)} Hz`
                    subtext: modelData.mirrorOf !== "none" ? Tr.tr("Mirroring") : Tr.tr("Position %1, %2").arg(modelData.x).arg(modelData.y)
                    value: `${Math.round(modelData.scale * 100)}%`
                }

                SelectRow {
                    label: Tr.tr("Resolution")
                    menuItems: modeVariants.instances
                    active: modeVariants.instances.find(i => i.modelData === root.modeOf(modelData))
                    onSelected: item => root.updateMonitor(modelData, { mode: item.modelData })

                    Variants {
                        id: modeVariants
                        model: [...new Set(modelData.availableModes.map(m => m.replace("Hz", "")))]
                        MenuItem {
                            required property string modelData
                            text: modelData.replace("@", " @ ") + " Hz"
                        }
                    }
                }

                SelectRow {
                    label: Tr.tr("Scale")
                    subtext: Tr.tr("Only scales that fit this resolution cleanly")
                    menuItems: [...scaleVariants.instances, customScaleItem]
                    active: scaleVariants.instances.find(i => parseInt(i.modelData) === Math.round(modelData.scale * 100))
                    fallbackText: `${Math.round(modelData.scale * 100)}%`
                    onSelected: item => {
                        if (item === customScaleItem)
                            root.customScaleFor = modelData?.name;
                        else {
                            root.customScaleFor = "";
                            root.updateMonitor(modelData, { scale: parseInt(item.modelData) / 100 });
                        }
                    }

                    Variants {
                        id: scaleVariants
                        model: root.validScales(modelData).map(v => `${v}`)
                        MenuItem {
                            required property string modelData
                            text: `${modelData}%`
                        }
                    }

                    MenuItem {
                        id: customScaleItem
                        text: Tr.tr("Custom...")
                    }
                }

                TextFieldRow {
                    visible: root.customScaleFor === modelData?.name
                    label: Tr.tr("Custom scale")
                    subtext: Tr.tr("Percent, rounded to the nearest scale that fits")
                    placeholderText: `${Math.round(modelData.scale * 100)}%`
                    smallField: true
                    onEditingFinished: value => {
                        const percent = parseFloat(value.replace("%", ""));
                        if (!isNaN(percent) && percent >= 50 && percent <= 300) {
                            root.customScaleFor = "";
                            root.updateMonitor(modelData, { scale: root.nearestValidScale(modelData, percent) / 100 });
                        }
                    }
                }

                SelectRow {
                    last: true
                    menuOnTop: true
                    label: Tr.tr("Orientation")
                    menuItems: orientationVariants.instances
                    active: orientationVariants.instances.find(i => parseInt(i.modelData) === modelData.transform)
                    onSelected: item => root.updateMonitor(modelData, { transform: item.value })

                    Variants {
                        id: orientationVariants
                        model: ["0", "1", "2", "3"]
                        MenuItem {
                            required property string modelData
                            text: [Tr.tr("Landscape"), Tr.tr("Portrait"), Tr.tr("Landscape (flipped)"), Tr.tr("Portrait (flipped)")][parseInt(modelData)]
                            value: parseInt(modelData)
                        }
                    }
                }
            }
        }

        InfoRow {
            visible: root.statusText
            icon: root.awaitingConfirm ? "timer" : "check"
            label: root.awaitingConfirm ? `${root.statusText} (${root.confirmSeconds})` : root.statusText
        }

        RowButton {
            visible: root.awaitingConfirm
            icon: "check"
            text: Tr.tr("Keep")
            onClicked: {
                root.confirmTimer.stop();
                root.awaitingConfirm = false;
                Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" > \"$HOME/.config/hypr/monitors.lua\"", "sh", root.pendingLua]);
                root.statusText = Tr.tr("Applied");
            }
        }

        RowButton {
            visible: root.awaitingConfirm
            last: true
            icon: "undo"
            text: Tr.tr("Revert")
            onClicked: root.revert()
        }

        Variants {
                model: root.identifying ? Quickshell.screens : []

                PanelWindow {
                    required property ShellScreen modelData
                    screen: modelData
                    visible: root.identifying
                    color: "transparent"
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 24

                        Repeater {
                            model: root.monitors.filter(m => !m.disabled && (m.name === modelData.name || m.mirrorOf !== "none" && m.mirrorOf === modelData.name))

                            Rectangle {
                                required property var modelData
                                Layout.preferredWidth: 260
                                Layout.preferredHeight: 260
                                radius: Tokens.rounding.extraLarge
                                color: Colours.palette.primaryContainer
                                border.width: 3
                                border.color: Colours.palette.primary

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 0

                                    StyledText {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: `${root.monitors.findIndex(m => m.name === modelData.name) + 1}`
                                        color: Colours.palette.onPrimaryContainer
                                        font.pixelSize: 120
                                        font.bold: true
                                    }

                                    StyledText {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: modelData.name
                                        color: Colours.palette.onPrimaryContainer
                                        font: Tokens.font.title.medium
                                    }
                                }
                            }
                        }
                    }
                }
            }
    }
}
