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

    readonly property int focusedIndex: {
        const active = Hypr.activeToplevel;
        if (!active)
            return -1;
        for (let i = 0; i < displayItems.length; i++) {
            const item = displayItems[i];
            if (PinnedApps.toplevelMatches(active, item.appId, item.entry))
                return i;
        }
        return -1;
    }

    property string menuAppId: ""
    property bool menuIsPinned: false
    property Item menuAnchor: null
    property real activeStart: 0
    property real activeEnd: 0
    property bool activePillReady: false

    function updateActivePill(): void {
        if (focusedIndex < 0) {
            activePillReady = false;
            return;
        }
        const slotPos = focusedIndex * (slotSize + slotSpacing);
        const newStart = slotPos;
        const newEnd = slotPos + slotSize;

        if (!activePillReady) {
            activeStartAnim.stop();
            activeEndAnim.stop();
            activeStart = newStart;
            activeEnd = newEnd;
            activePillReady = true;
            return;
        }

        const goingBack = newStart < activeStart;
        const lead = Tokens.anim.durations.expressiveDefaultSpatial;
        const trail = lead * 1.5;

        activeStartAnim.stop();
        activeEndAnim.stop();
        activeStartAnim.to = newStart;
        activeEndAnim.to = newEnd;
        activeStartAnim.duration = goingBack ? lead : trail;
        activeEndAnim.duration = goingBack ? trail : lead;
        activeStartAnim.start();
        activeEndAnim.start();
    }

    onFocusedIndexChanged: updateActivePill()
    onDisplayItemsChanged: updateActivePill()
    onIsHorizontalChanged: {
        activePillReady = false;
        updateActivePill();
    }
    Component.onCompleted: updateActivePill()

    visible: displayItems.length > 0
    implicitWidth: isHorizontal ? row.implicitWidth : slotSize
    implicitHeight: isHorizontal ? slotSize : row.implicitHeight

    StyledRect {
        id: pillBg

        anchors.centerIn: row
        width: root.isHorizontal ? row.implicitWidth + Tokens.padding.small * 2 : root.slotSize
        height: root.isHorizontal ? root.slotSize : row.implicitHeight + Tokens.padding.small * 2
        radius: Tokens.rounding.full
        color: Colours.tPalette.surfaceContainer

        Behavior on width {
            Anim {}
        }

        Behavior on height {
            Anim {}
        }
    }

    StyledRect {
        id: activePill

        x: root.isHorizontal ? row.x + root.activeStart : row.x
        y: root.isHorizontal ? row.y : row.y + root.activeStart
        width: root.isHorizontal ? Math.max(0, root.activeEnd - root.activeStart) : root.slotSize
        height: root.isHorizontal ? root.slotSize : Math.max(0, root.activeEnd - root.activeStart)
        radius: Tokens.rounding.full
        color: Qt.alpha(Colours.palette.primary, 0.22)
        opacity: root.focusedIndex >= 0 ? 1 : 0

        Anim on opacity {
            type: Anim.DefaultEffects
        }
    }

    Anim {
        id: activeStartAnim

        target: root
        property: "activeStart"
    }

    Anim {
        id: activeEndAnim

        target: root
        property: "activeEnd"
    }

    Grid {
        id: row

        columns: root.isHorizontal ? root.displayItems.length : 1
        anchors.centerIn: parent
        spacing: root.slotSpacing

        add: Transition {
            Anim {
                properties: "scale"
                from: 0
                to: 1
                easing: Tokens.anim.standardDecel
            }
            Anim {
                properties: "opacity"
                from: 0
                to: 1
                type: Anim.DefaultEffects
            }
        }

        move: Transition {
            Anim {
                properties: "scale"
                to: 1
                easing: Tokens.anim.standardDecel
            }
            Anim {
                properties: "x,y"
            }
        }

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
                property real dragOffsetX: 0

                width: root.slotSize
                height: root.slotSize
                z: dragging ? 10 : 0

                transform: Translate {
                    x: slot.dragging ? slot.dragOffsetX : 0
                }

                StateLayer {
                    id: stateLayer

                    radius: Tokens.rounding.full
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton

                    onPressed: event => {
                        if (event.button === Qt.LeftButton) {
                            slot.dragStartX = event.x;
                            slot.dragOffsetX = 0;
                            slot.dragging = false;
                        }
                    }

                    onPositionChanged: event => {
                        if (!(pressedButtons & Qt.LeftButton) || !slot.isPinned || !root.isHorizontal)
                            return;
                        const dx = event.x - slot.dragStartX;
                        if (Math.abs(dx) > 8)
                            slot.dragging = true;
                        if (slot.dragging) {
                            slot.dragOffsetX = dx;
                            const step = root.slotSize + root.slotSpacing;
                            const shift = Math.round(dx / step);
                            if (shift !== 0) {
                                const targetIdx = Math.max(0, Math.min(PinnedApps.pinnedIds.length - 1, slot.pinIndex + shift));
                                if (targetIdx !== slot.pinIndex) {
                                    PinnedApps.movePin(slot.pinIndex, targetIdx);
                                    slot.dragStartX += (targetIdx - slot.pinIndex) * step;
                                    slot.dragOffsetX = event.x - slot.dragStartX;
                                }
                            }
                        }
                    }

                    onReleased: event => {
                        if (event.button === Qt.LeftButton) {
                            const wasDragging = slot.dragging;
                            slot.dragging = false;
                            slot.dragOffsetX = 0;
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

                IconImage {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: root.isHorizontal && slot.running ? -2 : 0
                    implicitSize: 24
                    asynchronous: true
                    source: Quickshell.iconPath(slot.entry?.icon ?? slot.appId.toLowerCase(), "application-x-executable")
                    scale: slot.dragging ? 1.12 : (stateLayer.pressed && stateLayer.pressedButtons === Qt.LeftButton ? 0.9 : (stateLayer.containsMouse ? 1.06 : 1))

                    Behavior on scale {
                        Anim {}
                    }

                    Behavior on anchors.verticalCenterOffset {
                        Anim {}
                    }
                }

                StyledRect {
                    anchors.bottom: root.isHorizontal ? parent.bottom : undefined
                    anchors.bottomMargin: root.isHorizontal ? 3 : 0
                    anchors.horizontalCenter: root.isHorizontal ? parent.horizontalCenter : undefined
                    anchors.verticalCenter: root.isHorizontal ? undefined : parent.verticalCenter
                    anchors.right: root.isHorizontal ? undefined : parent.right
                    anchors.rightMargin: root.isHorizontal ? 0 : 3
                    height: root.isHorizontal ? 3 : (slot.running ? (slot.focused ? Math.round(root.slotSize * 0.45) : Math.round(root.slotSize * 0.2)) : 0)
                    width: root.isHorizontal ? (slot.running ? (slot.focused ? Math.round(root.slotSize * 0.45) : Math.round(root.slotSize * 0.2)) : 0) : 3
                    radius: Tokens.rounding.full
                    opacity: slot.running ? 1 : 0
                    color: slot.focused ? Colours.palette.primary : Colours.palette.onSurfaceVariant

                    Behavior on width {
                        Anim {}
                    }

                    Behavior on height {
                        Anim {}
                    }

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }

                    Behavior on color {
                        CAnim {}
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
