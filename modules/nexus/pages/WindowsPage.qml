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
        gapsIn: 5, gapsOut: 20, borderSize: 2, rounding: 10,
        blur: true, blurSize: 8, blurPasses: 3, shadow: true,
        activeOpacity: 1, inactiveOpacity: 1, dimInactive: false, animations: true
    })

    function lua(): string {
        const o = opts;
        return `hl.config({ general = { gaps_in = ${o.gapsIn}, gaps_out = ${o.gapsOut}, border_size = ${o.borderSize} }, decoration = { rounding = ${o.rounding}, active_opacity = ${o.activeOpacity}, inactive_opacity = ${o.inactiveOpacity}, dim_inactive = ${o.dimInactive}, blur = { enabled = ${o.blur}, size = ${o.blurSize}, passes = ${o.blurPasses} }, shadow = { enabled = ${o.shadow} } }, animations = { enabled = ${o.animations} } })\n`;
    }

    function apply(): void {
        const text = lua();
        Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" > \"$HOME/.config/hypr/windows.lua\"", "sh", text]);
        Quickshell.execDetached(["hyprctl", "eval", text.trim()]);
    }

    function set(key: string, value: var): void {
        const next = Object.assign({}, opts);
        next[key] = value;
        opts = next;
        apply();
    }

    property Process fetchProc: Process {
        command: ["sh", "-c", "for o in general:gaps_in general:gaps_out general:border_size decoration:rounding decoration:blur:enabled decoration:blur:size decoration:blur:passes decoration:shadow:enabled decoration:active_opacity decoration:inactive_opacity decoration:dim_inactive animations:enabled; do hyprctl getoption $o -j; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {};
                for (const line of text.trim().split("\n")) {
                    try {
                        const j = JSON.parse(line);
                        map[j.option] = j.bool ?? j.float ?? j.int ?? (j.css ? parseInt(j.css) : undefined);
                    } catch (e) {}
                }
                root.opts = {
                    gapsIn: map["general:gaps_in"] ?? 5,
                    gapsOut: map["general:gaps_out"] ?? 20,
                    borderSize: map["general:border_size"] ?? 2,
                    rounding: map["decoration:rounding"] ?? 10,
                    blur: map["decoration:blur:enabled"] ?? true,
                    blurSize: map["decoration:blur:size"] ?? 8,
                    blurPasses: map["decoration:blur:passes"] ?? 3,
                    shadow: map["decoration:shadow:enabled"] ?? true,
                    activeOpacity: map["decoration:active_opacity"] ?? 1,
                    inactiveOpacity: map["decoration:inactive_opacity"] ?? 1,
                    dimInactive: map["decoration:dim_inactive"] ?? false,
                    animations: map["animations:enabled"] ?? true
                };
            }
        }
    }

    Component.onCompleted: fetchProc.running = true

    isSubPage: true
    title: Tr.tr("Windows")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: Tr.tr("Spacing and borders")
        }

        SliderRow {
            first: true
            label: Tr.tr("Gap between windows")
            value: root.opts.gapsIn
            from: 0
            to: 50
            stepSize: 1
            suffix: " px"
            onMoved: value => root.set("gapsIn", Math.round(value))
        }

        SliderRow {
            label: Tr.tr("Gap to screen edge")
            value: root.opts.gapsOut
            from: 0
            to: 100
            stepSize: 1
            suffix: " px"
            onMoved: value => root.set("gapsOut", Math.round(value))
        }

        SliderRow {
            label: Tr.tr("Border thickness")
            value: root.opts.borderSize
            from: 0
            to: 10
            stepSize: 1
            suffix: " px"
            onMoved: value => root.set("borderSize", Math.round(value))
        }

        SliderRow {
            last: true
            label: Tr.tr("Corner rounding")
            value: root.opts.rounding
            from: 0
            to: 40
            stepSize: 1
            suffix: " px"
            onMoved: value => root.set("rounding", Math.round(value))
        }

        SectionHeader {
            text: Tr.tr("Effects")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Blur")
            checked: root.opts.blur
            onToggled: root.set("blur", checked)
        }

        SliderRow {
            label: Tr.tr("Blur strength")
            value: root.opts.blurSize
            from: 1
            to: 20
            stepSize: 1
            onMoved: value => root.set("blurSize", Math.round(value))
        }

        StepperRow {
            label: Tr.tr("Blur passes")
            subtext: Tr.tr("More passes look smoother but use more GPU")
            value: root.opts.blurPasses
            from: 1
            to: 6
            onMoved: value => root.set("blurPasses", Math.round(value))
        }

        ToggleRow {
            text: Tr.tr("Window shadow")
            checked: root.opts.shadow
            onToggled: root.set("shadow", checked)
        }

        ToggleRow {
            text: Tr.tr("Animations")
            checked: root.opts.animations
            onToggled: root.set("animations", checked)
        }

        ToggleRow {
            last: true
            text: Tr.tr("Dim inactive windows")
            checked: root.opts.dimInactive
            onToggled: root.set("dimInactive", checked)
        }

        SectionHeader {
            text: Tr.tr("Opacity")
        }

        SliderRow {
            first: true
            label: Tr.tr("Active window")
            value: root.opts.activeOpacity
            from: 0.5
            to: 1
            stepSize: 0.05
            valueMultiplier: 100
            decimals: 0
            suffix: "%"
            onMoved: value => root.set("activeOpacity", Math.round(value * 100) / 100)
        }

        SliderRow {
            last: true
            label: Tr.tr("Inactive windows")
            value: root.opts.inactiveOpacity
            from: 0.5
            to: 1
            stepSize: 0.05
            valueMultiplier: 100
            decimals: 0
            suffix: "%"
            onMoved: value => root.set("inactiveOpacity", Math.round(value * 100) / 100)
        }
    }
}
