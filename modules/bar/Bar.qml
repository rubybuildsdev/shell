pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.bar.components
import qs.modules.bar.popouts as BarPopouts
import qs.modules.bar.components.workspaces

GridLayout {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property bool fullscreen
    readonly property bool isHorizontal: Config.bar.position === BarPosition.Top || Config.bar.position === BarPosition.Bottom
    readonly property int vPadding: Tokens.padding.large
    readonly property int spacing: Tokens.spacing.medium

    function closeTray(): void {
        if (!Config.bar.tray.compact)
            return;

        for (let i = 0; i < repeater.count; i++) {
            const tray = (repeater.itemAt(i) as EntryWrapper)?.item as Tray;
            if (tray)
                tray.expanded = false;
        }
    }

    function checkPopout(x: real, y: real): void {
        const ch = childAt(isHorizontal ? x : width / 2, isHorizontal ? height / 2 : y) as EntryWrapper;

        if (ch?.entryId !== "tray")
            closeTray();

        if (!ch) {
            popouts.hasCurrent = false;
            return;
        }

        const id = ch.entryId;

        if (id === "statusIcons" && Config.bar.popouts.statusIcons) {
            const items = (ch.item as StatusIcons).items;
            const localPt = mapToItem(items, x, y);
            const icon = items.childAt(isHorizontal ? localPt.x : items.width / 2, isHorizontal ? items.height / 2 : localPt.y);
            if (icon) {
                popouts.currentName = icon.name;
                popouts.currentCenter = Qt.binding(() => isHorizontal ? icon.mapToItem(root, icon.implicitWidth / 2, 0).x : icon.mapToItem(root, 0, icon.implicitHeight / 2).y);
                popouts.hasCurrent = true;
            }
        } else if (id === "tray" && Config.bar.popouts.tray) {
            const tray = ch.item as Tray;
            const localExpand = mapToItem(tray.expandIcon, x, y);
            if (!Config.bar.tray.compact || (tray.expanded && !tray.expandIcon.contains(localExpand))) {
                const extent = isHorizontal ? tray.layout.implicitWidth : tray.layout.implicitHeight;
                const pos = isHorizontal ? (x - ch.x - tray.padding * 2 + tray.spacing) : (y - ch.y - tray.padding * 2 + tray.spacing);
                const index = extent > 0 ? Math.floor((pos / extent) * tray.items.count) : -1;
                const trayItem = tray.items.itemAt(index);
                if (trayItem) {
                    popouts.currentName = `traymenu${index}`;
                    popouts.currentCenter = Qt.binding(() => isHorizontal ? trayItem.mapToItem(root, trayItem.implicitWidth / 2, 0).x : trayItem.mapToItem(root, 0, trayItem.implicitHeight / 2).y);
                    popouts.hasCurrent = true;
                } else {
                    popouts.hasCurrent = false;
                }
            } else {
                popouts.hasCurrent = false;
                tray.expanded = true;
            }
        } else if (id === "activeWindow" && Config.bar.popouts.activeWindow && Config.bar.activeWindow.showOnHover) {
            popouts.currentName = id.toLowerCase();
            const item = ch.item as Item;
            popouts.currentCenter = isHorizontal ? (item.mapToItem(root, item.implicitWidth / 2, 0).x ?? 0) : (item.mapToItem(root, 0, item.implicitHeight / 2).y ?? 0);
            popouts.hasCurrent = true;
        }
    }

    function handleWheel(x: real, y: real, angleDelta: point): void {
        const ch = childAt(isHorizontal ? x : width / 2, isHorizontal ? height / 2 : y) as EntryWrapper;
        if (ch?.entryId === "workspaces" && Config.bar.scrollActions.workspaces) {
            const mon = Hypr.monitorFor(screen);
            if (!mon || angleDelta.y === 0)
                return;

            const specialWs = Hypr.specialWorkspaceFor(mon)?.address;
            if (specialWs)
                Hypr.toggleSpecial(specialWs);
            else if (mon.activeWorkspace && (angleDelta.y < 0 || mon.activeWorkspace.address !== "1"))
                Hypr.focusWorkspace(`r${angleDelta.y > 0 ? "-" : "+"}1`);
        } else if ((isHorizontal ? x < screen.width / 2 : y < screen.height / 2) && Config.bar.scrollActions.volume) {
            if (angleDelta.y > 0)
                Audio.incrementVolume();
            else if (angleDelta.y < 0)
                Audio.decrementVolume();
        } else if (Config.bar.scrollActions.brightness) {
            const monitor = Brightness.getMonitorForScreen(screen);
            if (angleDelta.y > 0)
                monitor.setBrightness(monitor.brightness + GlobalConfig.services.brightnessIncrement);
            else if (angleDelta.y < 0)
                monitor.setBrightness(monitor.brightness - GlobalConfig.services.brightnessIncrement);
        }
    }

    flow: isHorizontal ? GridLayout.LeftToRight : GridLayout.TopToBottom
    rows: isHorizontal ? 1 : Math.max(1, repeater.count)
    columns: isHorizontal ? Math.max(1, repeater.count) : 1
    rowSpacing: spacing
    columnSpacing: spacing

    Repeater {
        id: repeater

        model: ScriptModel {
            values: root.Config.bar.entries.values.filter(e => e.enabled && e.id !== "activeWindow" && e.id !== "workspaces")
        }

        DelegateChooser {
            role: "id"

            DelegateChoice {
                roleValue: "spacer"
                delegate: EntryWrapper {
                    Layout.fillWidth: root.isHorizontal
                    Layout.fillHeight: !root.isHorizontal
                }
            }
            DelegateChoice {
                roleValue: "logo"
                delegate: EntryWrapper {
                    OsIcon {
                        objectName: "taskbarLogo"
                    }
                }
            }
            DelegateChoice {
                roleValue: "workspaces"
                delegate: EntryWrapper {
                    RowLayout {
                        spacing: Tokens.spacing.medium
                        Workspaces {
                            objectName: "taskbarWorkspaces"
                            screen: root.screen
                            fullscreen: root.fullscreen
                        }
                        Greeting {}
                    }
                }
            }
            DelegateChoice {
                roleValue: "activeWindow"
                delegate: EntryWrapper {
                    ActiveWindow {
                        visible: false
                        objectName: "taskbarActiveWindow"
                        bar: root
                        monitor: Brightness.getMonitorForScreen(root.screen)
                    }
                }
            }
            DelegateChoice {
                roleValue: "tray"
                delegate: EntryWrapper {
                    Tray {
                        objectName: "taskbarTray"
                    }
                }
            }
            DelegateChoice {
                roleValue: "clock"
                delegate: EntryWrapper {
                    Clock {
                        objectName: "taskbarClock"
                    }
                }
            }
            DelegateChoice {
                roleValue: "statusIcons"
                delegate: EntryWrapper {
                    StatusIcons {
                        objectName: "taskbarStatusIcons"
                    }
                }
            }
            DelegateChoice {
                roleValue: "power"
                delegate: EntryWrapper {
                    GridLayout {
                        flow: root.isHorizontal ? GridLayout.LeftToRight : GridLayout.TopToBottom
                        rows: root.isHorizontal ? 1 : 2
                        columns: root.isHorizontal ? 2 : 1
                        rowSpacing: Tokens.spacing.medium
                        columnSpacing: Tokens.spacing.medium

                        GeminiButton {
                            Layout.alignment: root.isHorizontal ? Qt.AlignVCenter : Qt.AlignHCenter
                            objectName: "taskbarGeminiButton"
                        }

                        Power {
                            Layout.alignment: root.isHorizontal ? Qt.AlignVCenter : Qt.AlignHCenter
                            objectName: "taskbarPowerButton"
                            screenState: root.screenState
                        }
                    }
                }
            }
        }
    }

    component EntryWrapper: Item {
        required property var modelData
        required property int index
        default property Item item
        readonly property string entryId: modelData.id

        Layout.topMargin: !root.isHorizontal && index === 0 ? root.vPadding : 0
        Layout.bottomMargin: !root.isHorizontal && index === repeater.count - 1 ? root.vPadding : 0
        Layout.leftMargin: root.isHorizontal && index === 0 ? root.vPadding : 0
        Layout.rightMargin: root.isHorizontal && index === repeater.count - 1 ? root.vPadding : 0
        Layout.alignment: root.isHorizontal ? Qt.AlignVCenter : Qt.AlignHCenter

        implicitWidth: item?.implicitWidth ?? 0
        implicitHeight: item?.implicitHeight ?? 0

        children: item
    }
}
