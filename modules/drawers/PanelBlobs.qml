pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Blobs
import Caelestia.Config
import qs.components
import qs.modules.bar as Bar

Item {
    id: root

    required property Panels panels
    required property Bar.BarWrapper bar
    required property color color
    required property real smoothing
    required property real deformScale
    required property real borderThickness
    required property real borderRounding
    required property real sdfBorderOffset

    readonly property alias dashboard: dashBg
    readonly property alias launcher: launcherBg
    readonly property alias session: sessionBg
    readonly property alias sidebar: sidebarBg
    readonly property alias osd: osdBg
    readonly property alias notifications: notifsBg
    readonly property alias utilities: utilsBg
    readonly property alias popouts: popoutBg
    readonly property alias switcher: switcherBg

    BlobGroup {
        id: blobGroup

        color: root.color
        smoothing: root.smoothing
    }

    BlobInvertedRect {
        anchors.fill: parent
        anchors.margins: -50 // Make border thicker to smooth out bulge from closed drawers
        group: blobGroup
        radius: root.borderRounding
        borderLeft: root.bar.leftThickness - anchors.margins - root.sdfBorderOffset
        borderRight: root.bar.rightThickness - anchors.margins - root.sdfBorderOffset
        borderTop: root.bar.topThickness - anchors.margins - root.sdfBorderOffset
        borderBottom: root.bar.bottomThickness - anchors.margins - root.sdfBorderOffset
    }

    PanelBg {
        id: dashBg

        panel: root.panels.dashboard
        deformAmount: 0.1
    }

    PanelBg {
        id: launcherBg

        panel: root.panels.launcher
        deformAmount: 0.1
    }

    PanelBg {
        id: switcherBg

        panel: root.panels.switcher
        deformAmount: 0.1
    }

    PanelBg {
        id: sessionBg

        panel: root.panels.sessionWrapper
        deformAmount: 0.2
        x: root.panels.sessionWrapper.x + root.panels.session.x + root.bar.leftThickness
        implicitWidth: root.panels.session.width
    }

    PanelBg {
        id: sidebarBg

        panel: root.panels.sidebar
        deformAmount: 0.03
        implicitHeight: panel.height * (1 / rawDeformMatrix.m22) + 2
        exclude: root.panels.sidebar.offsetScale > 0.08 ? [] : [utilsBg]
        bottomLeftRadius: Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius
    }

    PanelBg {
        id: osdBg

        panel: root.panels.osdWrapper
        deformAmount: 0.25
        x: root.panels.osdWrapper.x + root.panels.osd.x + root.bar.leftThickness
        implicitWidth: root.panels.osd.width
    }

    PanelBg {
        id: notifsBg

        panel: root.panels.notifications
    }

    PanelBg {
        id: utilsBg

        panel: root.panels.utilities
        deformAmount: root.panels.sidebar.visible ? 0.1 : 0.15
        exclude: root.panels.sidebar.offsetScale > 0.08 ? [] : [sidebarBg]
        topLeftRadius: Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius
    }

    PanelBg {
        id: popoutBg

        property real extraSize: root.panels.popouts.isDetached ? 0 : 0.2

        panel: root.panels.popoutsWrapper
        deformAmount: root.panels.popouts.isDetached ? 0.05 : root.panels.popouts.hasCurrent ? 0.15 : 0.1
        x: root.panels.popoutsWrapper.x + root.panels.popouts.x + root.bar.leftThickness - (root.bar.isLeft ? root.panels.popouts.width * extraSize : 0)
        y: root.panels.popoutsWrapper.y + root.panels.popouts.y + root.bar.topThickness - (root.bar.isTop ? root.panels.popouts.height * extraSize : 0)
        implicitWidth: root.bar.isVertical ? root.panels.popouts.width * (1 + extraSize) : root.panels.popouts.width
        implicitHeight: root.bar.isHorizontal ? root.panels.popouts.height * (1 + extraSize) : root.panels.popouts.height

        Behavior on extraSize {
            Anim {}
        }
    }

    component PanelBg: BlobRect {
        required property Item panel
        property real deformAmount: 0.15

        group: blobGroup
        x: panel.x + root.bar.leftThickness
        y: panel.y + root.bar.topThickness
        implicitWidth: panel.width
        implicitHeight: panel.height
        radius: Tokens.rounding.extraLarge
        deformScale: (deformAmount * root.deformScale) / 10000
    }
}
