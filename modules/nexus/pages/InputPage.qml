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

    property var opts: ({
        naturalScroll: true,
        tapToClick: true,
        disableWhileTyping: true,
        scrollFactor: 1,
        sensitivity: 0,
        kbLayout: "us",
        repeatRate: 25,
        repeatDelay: 600,
        followMouse: 1
    })

    readonly property list<MenuItem> layoutItems: [
        MenuItem { text: "US"; value: "us" },
        MenuItem { text: "Indonesia"; value: "id" },
        MenuItem { text: "UK"; value: "gb" }
    ]

    readonly property list<MenuItem> followItems: [
        MenuItem { text: Tr.tr("Click to focus"); value: 0 },
        MenuItem { text: Tr.tr("Hover to focus"); value: 1 },
        MenuItem { text: Tr.tr("Hover, click raises"); value: 2 }
    ]

    function lua(): string {
        const o = opts;
        return `hl.config({ input = { kb_layout = "${o.kbLayout}", follow_mouse = ${o.followMouse}, sensitivity = ${o.sensitivity}, repeat_rate = ${o.repeatRate}, repeat_delay = ${o.repeatDelay}, touchpad = { natural_scroll = ${o.naturalScroll}, tap_to_click = ${o.tapToClick}, disable_while_typing = ${o.disableWhileTyping}, scroll_factor = ${o.scrollFactor} } } })\n`;
    }

    function apply(): void {
        const text = lua();
        Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" > \"$HOME/.config/hypr/input.lua\"", "sh", text]);
        Quickshell.execDetached(["hyprctl", "eval", text.trim()]);
    }

    function set(key: string, value: var): void {
        const next = Object.assign({}, opts);
        next[key] = value;
        opts = next;
        apply();
    }

    property Process fetchProc: Process {
        command: ["sh", "-c", "for o in input:touchpad:natural_scroll input:touchpad:tap_to_click input:touchpad:disable_while_typing input:touchpad:scroll_factor input:sensitivity input:kb_layout input:repeat_rate input:repeat_delay input:follow_mouse; do hyprctl getoption $o -j; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {};
                for (const line of text.trim().split("\n")) {
                    try {
                        const j = JSON.parse(line);
                        map[j.option] = j.bool ?? j.float ?? j.int ?? j.str;
                    } catch (e) {}
                }
                root.opts = {
                    naturalScroll: map["input:touchpad:natural_scroll"] ?? true,
                    tapToClick: map["input:touchpad:tap_to_click"] ?? true,
                    disableWhileTyping: map["input:touchpad:disable_while_typing"] ?? true,
                    scrollFactor: map["input:touchpad:scroll_factor"] ?? 1,
                    sensitivity: map["input:sensitivity"] ?? 0,
                    kbLayout: map["input:kb_layout"] ?? "us",
                    repeatRate: map["input:repeat_rate"] ?? 25,
                    repeatDelay: map["input:repeat_delay"] ?? 600,
                    followMouse: map["input:follow_mouse"] ?? 1
                };
            }
        }
    }

    Component.onCompleted: fetchProc.running = true

    title: Tr.tr("Input")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: Tr.tr("Touchpad")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Natural scroll")
            subtext: Tr.tr("Content follows your fingers, like a touchscreen")
            checked: root.opts.naturalScroll
            onToggled: root.set("naturalScroll", checked)
        }

        ToggleRow {
            text: Tr.tr("Tap to click")
            checked: root.opts.tapToClick
            onToggled: root.set("tapToClick", checked)
        }

        ToggleRow {
            text: Tr.tr("Disable while typing")
            checked: root.opts.disableWhileTyping
            onToggled: root.set("disableWhileTyping", checked)
        }

        StepperRow {
            last: true
            label: Tr.tr("Scroll speed")
            value: root.opts.scrollFactor
            from: 0.1
            to: 3
            stepSize: 0.1
            onMoved: value => root.set("scrollFactor", Math.round(value * 10) / 10)
        }

        SectionHeader {
            text: Tr.tr("Mouse")
        }

        StepperRow {
            first: true
            label: Tr.tr("Pointer speed")
            subtext: Tr.tr("-1 is slowest, 1 is fastest")
            value: root.opts.sensitivity
            from: -1
            to: 1
            stepSize: 0.1
            onMoved: value => root.set("sensitivity", Math.round(value * 10) / 10)
        }

        SelectRow {
            last: true
            label: Tr.tr("Window focus")
            menuItems: root.followItems
            active: root.followItems.find(i => i.value === root.opts.followMouse)
            onSelected: item => root.set("followMouse", item.value)
        }

        SectionHeader {
            text: Tr.tr("Keyboard")
        }

        SelectRow {
            first: true
            label: Tr.tr("Layout")
            menuItems: root.layoutItems
            active: root.layoutItems.find(i => i.value === root.opts.kbLayout)
            fallbackText: root.opts.kbLayout
            onSelected: item => root.set("kbLayout", item.value)
        }

        StepperRow {
            label: Tr.tr("Key repeat rate")
            subtext: Tr.tr("Repeats per second while holding a key")
            value: root.opts.repeatRate
            from: 1
            to: 100
            stepSize: 1
            onMoved: value => root.set("repeatRate", Math.round(value))
        }

        StepperRow {
            last: true
            label: Tr.tr("Key repeat delay")
            subtext: Tr.tr("Milliseconds before repeating starts")
            value: root.opts.repeatDelay
            from: 100
            to: 2000
            stepSize: 50
            onMoved: value => root.set("repeatDelay", Math.round(value))
        }
    }
}
