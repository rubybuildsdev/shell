pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Caelestia.Config
import Caelestia.Scheme
import qs.components

StyledRect {
    id: root

    readonly property bool isHorizontal: Config.bar.position === BarPosition.Top || Config.bar.position === BarPosition.Bottom
    readonly property alias layout: layout
    readonly property alias items: items
    readonly property alias expandIcon: expandIcon

    readonly property int padding: Config.bar.tray.background ? Tokens.padding.medium : Tokens.padding.extraSmall
    readonly property int spacing: Config.bar.tray.background ? Tokens.spacing.medium : Tokens.spacing.extraSmall

    property bool expanded

    readonly property real nonAnimExtent: {
        const inner = isHorizontal ? layout.implicitWidth : layout.implicitHeight;
        const expandSize = isHorizontal ? expandIcon.implicitWidth : expandIcon.implicitHeight;
        if (!Config.bar.tray.compact)
            return inner + padding * 2;
        const pad = (Config.bar.tray.background ? Tokens.padding.extraSmall : 0) + padding;
        if (expanded)
            return expandSize + inner + spacing + pad;
        return Math.max(Config.bar.tray.background ? Tokens.sizes.bar.innerWidth : 0, expandSize + pad);
    }
    readonly property real nonAnimHeight: isHorizontal ? Tokens.sizes.bar.innerWidth : nonAnimExtent
    readonly property real nonAnimWidth: isHorizontal ? nonAnimExtent : Tokens.sizes.bar.innerWidth

    clip: true
    visible: isHorizontal ? width > 0 : height > 0

    implicitWidth: nonAnimWidth
    implicitHeight: nonAnimHeight

    color: Config.bar.tray.background && items.count > 0 ? Colours.tPalette.surfaceContainer : Qt.alpha(Colours.tPalette.surfaceContainer, 0)
    radius: Tokens.rounding.full

    Grid {
        id: layout

        anchors.horizontalCenter: root.isHorizontal ? undefined : parent.horizontalCenter
        anchors.verticalCenter: root.isHorizontal ? parent.verticalCenter : undefined
        anchors.top: root.isHorizontal ? undefined : parent.top
        anchors.topMargin: root.isHorizontal ? 0 : root.padding
        anchors.left: root.isHorizontal ? parent.left : undefined
        anchors.leftMargin: root.isHorizontal ? root.padding : 0
        rows: root.isHorizontal ? 1 : Math.max(1, items.count)
        columns: root.isHorizontal ? Math.max(1, items.count) : 1
        spacing: Tokens.spacing.small

        opacity: root.expanded || !Config.bar.tray.compact ? 1 : 0

        add: Transition {
            Anim {
                properties: "scale"
                from: 0
                to: 1
                easing: Tokens.anim.standardDecel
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
            id: items

            model: ScriptModel {
                values: SystemTray.items.values.filter(i => i.status !== Status.Passive && !GlobalConfig.bar.tray.hiddenIcons.includes(i.id))
            }

            TrayItem {}
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    Loader {
        id: expandIcon

        asynchronous: true

        anchors.horizontalCenter: root.isHorizontal ? undefined : parent.horizontalCenter
        anchors.bottom: root.isHorizontal ? undefined : parent.bottom
        anchors.verticalCenter: root.isHorizontal ? parent.verticalCenter : undefined
        anchors.right: root.isHorizontal ? parent.right : undefined

        active: Config.bar.tray.compact && items.count > 0

        sourceComponent: Item {
            implicitWidth: expandIconInner.implicitWidth
            implicitHeight: root.isHorizontal ? expandIconInner.implicitHeight : expandIconInner.implicitHeight - Tokens.padding.small

            MaterialIcon {
                id: expandIconInner

                anchors.centerIn: parent
                text: "expand_less"
                color: Colours.palette.onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
                rotation: root.isHorizontal ? (root.expanded ? 90 : -90) : (root.expanded ? 180 : 0)

                Behavior on rotation {
                    Anim {}
                }
            }
        }
    }

    Behavior on implicitHeight {
        Anim {}
    }

    Behavior on implicitWidth {
        Anim {}
    }
}
