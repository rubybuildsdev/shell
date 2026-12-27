pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Caelestia
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services
import qs.utils

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState

    readonly property bool isTarget: WindowSwitcherState.targetScreen === "" || WindowSwitcherState.targetScreen === screen.name
    readonly property bool shouldBeActive: WindowSwitcherState.open && isTarget
    readonly property int tileWidth: 112
    readonly property int tileHeight: 96
    readonly property int tileSpacing: Tokens.spacing.small
    readonly property int padding: Tokens.padding.large
    readonly property int maxRowWidth: Math.max(tileWidth, screen.width - Config.border.thickness * 2 - padding * 6)
    readonly property int fullRowWidth: WindowSwitcherState.items.length * tileWidth + Math.max(0, WindowSwitcherState.items.length - 1) * tileSpacing

    property real offsetScale: shouldBeActive ? 0 : 1

    onShouldBeActiveChanged: {
        if (shouldBeActive)
            Qt.callLater(() => focusHost.forceActiveFocus());
    }

    visible: offsetScale < 1
    anchors.bottomMargin: (-implicitHeight - 5) * offsetScale
    opacity: 1 - offsetScale
    implicitWidth: Math.min(maxRowWidth, Math.max(tileWidth, fullRowWidth)) + padding * 2
    implicitHeight: contentCol.implicitHeight + padding + CUtils.clamp(padding - Config.border.thickness, 0, padding)

    Behavior on offsetScale {
        Anim {}
    }

    Item {
        id: focusHost

        anchors.fill: parent
        focus: root.shouldBeActive

        Keys.onPressed: event => {
            if (!root.shouldBeActive)
                return;
            if (event.key === Qt.Key_Escape) {
                WindowSwitcherState.cancel();
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                WindowSwitcherState.confirm();
                event.accepted = true;
            } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Right || event.key === Qt.Key_L) {
                if (event.modifiers & Qt.ShiftModifier)
                    WindowSwitcherState.openPrev();
                else
                    WindowSwitcherState.openNext();
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Left || event.key === Qt.Key_H) {
                WindowSwitcherState.openPrev();
                event.accepted = true;
            }
        }

        Keys.onReleased: event => {
            if (root.shouldBeActive && event.key === Qt.Key_Alt) {
                WindowSwitcherState.confirm();
                event.accepted = true;
            }
        }

        ColumnLayout {
            id: contentCol

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: root.padding
            anchors.leftMargin: root.padding
            anchors.rightMargin: root.padding
            spacing: Tokens.spacing.small

            Flickable {
                id: flick

                Layout.fillWidth: true
                Layout.preferredHeight: root.tileHeight
                contentWidth: root.fullRowWidth
                contentHeight: root.tileHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                function ensureCurrentVisible(): void {
                    const left = WindowSwitcherState.currentIndex * (root.tileWidth + root.tileSpacing);
                    const right = left + root.tileWidth;
                    if (left < contentX)
                        contentX = left;
                    else if (right > contentX + width)
                        contentX = right - width;
                }

                Connections {
                    function onCurrentIndexChanged(): void {
                        flick.ensureCurrentVisible();
                    }

                    target: WindowSwitcherState
                }

                Behavior on contentX {
                    Anim {}
                }

                StyledRect {
                    y: 0
                    x: WindowSwitcherState.currentIndex * (root.tileWidth + root.tileSpacing)
                    width: root.tileWidth
                    height: root.tileHeight
                    radius: Tokens.rounding.large
                    color: Colours.palette.secondaryContainer
                    visible: WindowSwitcherState.items.length > 0

                    Behavior on x {
                        Anim {}
                    }
                }

                Row {
                    spacing: root.tileSpacing

                    Repeater {
                        model: WindowSwitcherState.items

                        Item {
                            id: tile

                            required property var modelData
                            required property int index
                            readonly property bool selected: index === WindowSwitcherState.currentIndex

                            width: root.tileWidth
                            height: root.tileHeight

                            StateLayer {
                                radius: Tokens.rounding.large
                                onClicked: WindowSwitcherState.confirmAt(tile.index)
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: Tokens.padding.small
                                spacing: Tokens.spacing.extraSmall

                                IconImage {
                                    Layout.alignment: Qt.AlignHCenter
                                    asynchronous: true
                                    implicitSize: 44
                                    source: Icons.getAppIcon(tile.modelData.appClass, "application-x-executable")
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: tile.modelData.appClass || tile.modelData.title
                                    color: tile.selected ? Colours.palette.onSecondaryContainer : Colours.palette.onSurface
                                    font: Tokens.font.label.medium
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: {
                    const cur = WindowSwitcherState.items[WindowSwitcherState.currentIndex];
                    if (!cur)
                        return "";
                    const ws = cur.isSpecial ? cur.wsLabel : `WS ${cur.wsLabel}`;
                    return `${cur.title}  ·  ${ws}`;
                }
                color: Colours.palette.onSurfaceVariant
                font: Tokens.font.body.small
                elide: Text.ElideRight
            }
        }
    }
}
