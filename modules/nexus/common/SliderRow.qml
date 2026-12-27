pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.modules.nexus.common

ConnectedRect {
    id: root

    property alias icon: icon.text
    property alias label: label.text
    property string subtext
    property string valueLabel
    property real value
    property real from: 0
    property real to: 1
    property real stepSize: 0
    property string suffix: ""
    property int decimals: -1
    property real valueMultiplier: 1
    property var formatValue: null

    signal moved(value: real)

    function snapValue(v: real): real {
        const clamped = Math.min(root.to, Math.max(root.from, v));
        if (root.stepSize <= 0)
            return clamped;
        const steps = Math.round((clamped - root.from) / root.stepSize);
        const snapped = Math.min(root.to, Math.max(root.from, root.from + steps * root.stepSize));
        return Math.round(snapped * 1000000) / 1000000;
    }

    function formatDisplay(v: real): string {
        if (typeof root.formatValue === "function")
            return String(root.formatValue(v));
        const scaled = v * root.valueMultiplier;
        let d = root.decimals;
        if (d < 0) {
            if (root.stepSize > 0) {
                const scaledStep = root.stepSize * root.valueMultiplier;
                d = Math.abs(scaledStep - Math.round(scaledStep)) < 1e-6 ? 0 : Math.min(3, Math.max(0, Math.ceil(-Math.log10(scaledStep) - 1e-6)));
            } else {
                d = Math.abs(scaled - Math.round(scaled)) < 1e-6 ? 0 : 2;
            }
        }
        return (d > 0 ? scaled.toFixed(d) : Math.round(scaled).toString()) + root.suffix;
    }

    Layout.fillWidth: true
    implicitHeight: rowLayout.implicitHeight + rowLayout.anchors.margins + rowLayout.anchors.topMargin

    RowLayout {
        id: rowLayout

        anchors.fill: parent
        anchors.margins: Tokens.padding.largeIncreased
        anchors.topMargin: Tokens.padding.large
        spacing: Tokens.spacing.medium

        MaterialIcon {
            id: icon

            visible: text.length > 0
            color: Colours.palette.onSurfaceVariant
            fontStyle: Tokens.font.icon.medium
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        id: label

                        Layout.fillWidth: true
                        font: Tokens.font.body.small
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: root.subtext.length > 0
                        text: root.subtext
                        color: Colours.palette.outline
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }
                }

                StyledText {
                    id: valueText

                    text: root.valueLabel.length > 0 ? root.valueLabel : root.formatDisplay(root.value)
                    color: Colours.palette.outline
                    font: Tokens.font.body.small
                }
            }

            CustomMouseArea {
                function onWheel(event: WheelEvent): void {
                    if (!root.enabled)
                        return;
                    const step = root.stepSize > 0 ? root.stepSize : GlobalConfig.services.audioIncrement;
                    if (event.angleDelta.y > 0)
                        root.moved(root.snapValue(root.value + step));
                    else if (event.angleDelta.y < 0)
                        root.moved(root.snapValue(root.value - step));
                }

                Layout.fillWidth: true
                implicitHeight: Tokens.padding.medium * 2

                StyledSlider {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: parent.implicitHeight

                    radius: Tokens.rounding.small
                    from: root.from
                    to: root.to
                    stepSize: root.stepSize > 0 && Math.round((root.to - root.from) / root.stepSize) <= 21 ? root.stepSize : 0
                    value: root.value
                    enabled: root.enabled
                    onInteraction: pos => root.moved(root.snapValue(root.from + pos * (root.to - root.from)))
                }
            }
        }
    }
}
