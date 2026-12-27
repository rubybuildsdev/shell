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
    property bool awaitingConfirm: false
    property int confirmSeconds: 15
    property bool identifying: false
    property string customScaleFor: ""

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

    readonly property list<MenuItem> scaleItems: [
        MenuItem { text: "100%"; value: 1 },
        MenuItem { text: "125%"; value: 1.25 },
        MenuItem { text: "150%"; value: 1.5 },
        MenuItem { text: "175%"; value: 1.75 },
        MenuItem { text: "200%"; value: 2 }
    ]

    readonly property list<MenuItem> orientationItems: [
        MenuItem { text: Tr.tr("Landscape"); value: 0 },
        MenuItem { text: Tr.tr("Portrait"); value: 1 },
        MenuItem { text: Tr.tr("Landscape (flipped)"); value: 2 },
        MenuItem { text: Tr.tr("Portrait (flipped)"); value: 3 }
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
        return `${m.width}x${m.height}@${Math.round(m.refreshRate)}`;
    }

    function logicalSize(m: var): var {
        const swapped = m.transform % 2 === 1;
        return {
            w: Math.round((swapped ? m.height : m.width) / m.scale),
            h: Math.round((swapped ? m.width : m.height) / m.scale)
        };
    }

    function luaFor(list: var): string {
        return list.map(c => {
            if (c.disabled)
                return `hl.monitor({ output = "${c.output}", disabled = true })`;
            let s = `hl.monitor({ output = "${c.output}", mode = "${c.mode}", position = "${c.position}", scale = ${c.scale}, transform = ${c.transform}`;
            if (c.mirror)
                s += `, mirror = "${c.mirror}"`;
            return s + " })";
        }).join("\n") + "\n";
    }

    function apply(list: var): void {
        previousLua = luaFor(monitors.map(m => {
            const c = baseConfig(m);
            if (currentMode === "mirror" && external && m.name === external.name)
                c.mirror = primary.name;
            return c;
        }));
        const lua = luaFor(list);
        Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" > \"$HOME/.config/hypr/monitors.lua\"", "sh", lua]);
        for (const line of lua.trim().split("\n"))
            Quickshell.execDetached(["hyprctl", "eval", line]);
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
        apply([p, e]);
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
            if (mon.name === m.name)
                Object.assign(c, changes);
            if (currentMode === "mirror" && external && mon.name === external.name)
                c.mirror = primary.name;
            return c;
        });
        apply(list);
    }

    function revert(): void {
        confirmTimer.stop();
        awaitingConfirm = false;
        Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" > \"$HOME/.config/hypr/monitors.lua\"", "sh", previousLua]);
        for (const line of previousLua.trim().split("\n"))
            Quickshell.execDetached(["hyprctl", "eval", line]);
        statusText = Tr.tr("Reverted");
        refreshTimer.restart();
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
                    root.monitors = JSON.parse(text);
                } catch (e) {
                    root.statusText = Tr.tr("Could not read displays");
                }
            }
        }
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
            active: root.arrangementItems.find(i => i.value === "right")
            onSelected: item => root.applyArrangement(item.value)
        }


        Item {
            id: canvas
            visible: root.hasExternal && root.currentMode === "extended"
            Layout.fillWidth: true
            Layout.preferredHeight: 230

            readonly property var enabledMonitors: root.monitors.filter(m => !m.disabled)
            readonly property real minX: Math.min(...enabledMonitors.map(m => m.x))
            readonly property real minY: Math.min(...enabledMonitors.map(m => m.y))
            readonly property real maxX: Math.max(...enabledMonitors.map(m => m.x + root.logicalSize(m).w))
            readonly property real maxY: Math.max(...enabledMonitors.map(m => m.y + root.logicalSize(m).h))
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
                        text: box.modelData.name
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
                            const others = canvas.enabledMonitors.filter(m => m.name !== box.modelData.name);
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
                            const positions = {};
                            for (const m of root.monitors)
                                positions[m.name] = m.name === box.modelData.name ? { x: Math.round(nx), y: Math.round(ny) } : { x: m.x, y: m.y };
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
                    text: `${modelData.name} · ${modelData.description}`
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
                        model: modelData.availableModes.map(m => m.replace("Hz", ""))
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
                    active: scaleVariants.instances.find(i => i.modelData === Math.round(modelData.scale * 100))
                    fallbackText: `${Math.round(modelData.scale * 100)}%`
                    onSelected: item => {
                        if (item === customScaleItem)
                            root.customScaleFor = modelData.name;
                        else {
                            root.customScaleFor = "";
                            root.updateMonitor(modelData, { scale: item.modelData / 100 });
                        }
                    }

                    Variants {
                        id: scaleVariants
                        model: root.validScales(modelData)
                        MenuItem {
                            required property int modelData
                            text: `${modelData}%`
                        }
                    }

                    MenuItem {
                        id: customScaleItem
                        text: Tr.tr("Custom...")
                    }
                }

                TextFieldRow {
                    visible: root.customScaleFor === modelData.name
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
                    label: Tr.tr("Orientation")
                    menuItems: root.orientationItems
                    active: root.orientationItems.find(i => i.value === modelData.transform)
                    onSelected: item => root.updateMonitor(modelData, { transform: item.value })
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
                root.statusText = Tr.tr("Applied");
            }
        }

        RowButton {
            visible: root.awaitingConfirm
            last: true
            icon: "undo"
            text: Tr.tr("Revert")
            onClicked: root.revert()
        
        Item {
                visible: false
        
            Variants {
                model: Quickshell.screens
        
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
        
                    Rectangle {
                        anchors.centerIn: parent
                        width: 260
                        height: 260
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
