pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    readonly property bool isHorizontal: Config.bar.position === BarPosition.Top || Config.bar.position === BarPosition.Bottom
    readonly property int slotSize: Tokens.sizes.bar.innerWidth
    readonly property int slotSpacing: Tokens.spacing.extraSmall

    readonly property var displayItems: {
        const pinned = PinnedApps.pinnedIds;
        const result = [];
        const seen = new Set();

        for (let i = 0; i < pinned.length; i++) {
            const id = pinned[i];
            if (!id || seen.has(id))
                continue;
            seen.add(id);
            const entry = PinnedApps.entryForId(id);
            result.push({
                appId: id,
                entry: entry,
                pinned: true,
                pinIndex: i
            });
        }

        const running = Hypr.toplevels.values;
        for (let i = 0; i < running.length; i++) {
            const t = running[i];
            if (Hypr.isToplevelIgnored(t))
                continue;
            const cls = String(t.lastIpcObject?.class ?? "");
            if (!cls)
                continue;
            const entry = PinnedApps.entryForClass(cls);
            const id = entry?.id ?? cls;
            if (seen.has(id) || result.some(r => PinnedApps.toplevelMatches(t, r.appId, r.entry)))
                continue;
            seen.add(id);
            result.push({
                appId: id,
                entry: entry,
                pinned: false,
                pinIndex: -1
            });
        }

        return result;
    }

    property string menuAppId: ""
    property bool menuIsPinned: false
    property Item menuAnchor: null

    visible: displayItems.length > 0
    implicitWidth: isHorizontal ? row.implicitWidth : slotSize
    implicitHeight: isHorizontal ? slotSize : row.implicitHeight

    Rectangle {
        anchors.centerIn: row
        width: root.isHorizontal ? row.implicitWidth + Tokens.padding.small * 2 : root.slotSize
        height: root.isHorizontal ? root.slotSize : row.implicitHeight + Tokens.padding.small * 2
        radius: Tokens.rounding.full
        color: Colours.tPalette.surfaceContainer
    }

    Grid {
        id: row

        columns: root.isHorizontal ? root.displayItems.length : 1

        anchors.centerIn: parent
        spacing: root.slotSpacing

        Repeater {
            model: root.displayItems

            delegate: Item {
                id: slot

                required property var modelData
                required property int index

                readonly property string appId: modelData.appId
                readonly property DesktopEntry entry: modelData.entry
                readonly property bool isPinned: modelData.pinned
                readonly property int pinIndex: modelData.pinIndex
                readonly property int winCount: PinnedApps.toplevelsForApp(appId, entry).length
                readonly property bool running: winCount > 0
                readonly property bool focused: PinnedApps.isFocusedApp(appId, entry)

                property bool dragging: false
                property real dragStartX: 0

                width: root.slotSize
                height: root.slotSize
                z: dragging ? 10 : 0

                Rectangle {
                    anchors.fill: parent
                    radius: Tokens.rounding.medium
                    color: slot.focused ? Qt.alpha(Colours.palette.primary, 0.2) : (mouse.containsMouse ? Qt.alpha(Colours.palette.onSurface, 0.1) : "transparent")

                    Behavior on color {
                        CAnim {}
                    }
                }

                IconImage {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: (slot.running ? -2 : 0)
                    implicitSize: 24
                    asynchronous: true
                    source: Quickshell.iconPath(slot.entry?.icon ?? slot.appId.toLowerCase(), "application-x-executable")
                    scale: slot.dragging ? 1.1 : (mouse.pressed && mouse.pressedButtons === Qt.LeftButton ? 0.92 : 1)

                    Behavior on scale {
                        Anim {}
                    }

                    Behavior on anchors.verticalCenterOffset {
                        Anim {}
                    }
                }

                Rectangle {
                    visible: slot.running
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 3
                    width: slot.focused ? Math.round(root.slotSize * 0.45) : Math.round(root.slotSize * 0.22)
                    radius: 2
                    color: slot.focused ? Colours.palette.primary : Colours.palette.onSurfaceVariant

                    Behavior on width {
                        Anim {}
                    }
                }

                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton

                    onPressed: event => {
                        if (event.button === Qt.LeftButton) {
                            slot.dragStartX = event.x;
                            slot.dragging = false;
                        }
                    }

                    onPositionChanged: event => {
                        if (!(pressedButtons & Qt.LeftButton) || !slot.isPinned)
                            return;
                        const dx = event.x - slot.dragStartX;
                        if (Math.abs(dx) > 10)
                            slot.dragging = true;
                        if (slot.dragging) {
                            const step = root.slotSize + root.slotSpacing;
                            const targetIdx = Math.max(0, Math.min(PinnedApps.pinnedIds.length - 1, slot.pinIndex + Math.round(dx / step)));
                            if (targetIdx !== slot.pinIndex) {
                                PinnedApps.movePin(slot.pinIndex, targetIdx);
                                slot.dragStartX = event.x;
                            }
                        }
                    }

                    onReleased: event => {
                        if (event.button === Qt.LeftButton) {
                            const wasDragging = slot.dragging;
                            slot.dragging = false;
                            if (!wasDragging)
                                PinnedApps.activateOrLaunch(slot.appId, slot.entry);
                        } else if (event.button === Qt.RightButton) {
                            root.menuAppId = slot.appId;
                            root.menuIsPinned = slot.isPinned;
                            root.menuAnchor = slot;
                            contextMenu.expanded = true;
                        }
                    }
                }
            }
        }
    }

    Menu {
        id: contextMenu

        attachTo: root.menuAnchor ?? root
        attachSideX: Menu.Left
        attachSideY: Config.bar.position === BarPosition.Bottom ? Menu.Top : Menu.Bottom
        thisSideX: Menu.Left
        thisSideY: Config.bar.position === BarPosition.Bottom ? Menu.Bottom : Menu.Top
        marginY: Config.bar.position === BarPosition.Bottom ? -8 : 8
        items: [
            MenuItem {
                icon: root.menuIsPinned ? "keep_off" : "keep"
                text: root.menuIsPinned ? Tr.tr("Unpin from taskbar") : Tr.tr("Pin to taskbar")
            }
        ]
        onItemSelected: {
            PinnedApps.togglePin(root.menuAppId);
            expanded = false;
        }
    }
}
