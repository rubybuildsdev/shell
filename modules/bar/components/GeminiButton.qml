import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services

Item {
    id: root

    readonly property bool active: Hypr.focusedSpecialWorkspace?.name === "special:gemini"

    implicitWidth: icon.implicitHeight + Tokens.padding.small
    implicitHeight: icon.implicitHeight

    StyledRect {
        anchors.centerIn: parent
        implicitWidth: icon.implicitHeight + Tokens.padding.small
        implicitHeight: implicitWidth
        radius: Tokens.rounding.full
        color: root.active ? Colours.palette.primaryContainer : "transparent"
    }

    StateLayer {
        anchors.fill: undefined
        anchors.centerIn: parent
        implicitWidth: implicitHeight
        implicitHeight: icon.implicitHeight + Tokens.padding.small
        radius: Tokens.rounding.full
        onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/gemini-toggle.sh"])
    }

    MaterialIcon {
        id: icon

        anchors.centerIn: parent

        text: "auto_awesome"
        color: root.active ? Colours.palette.primary : Colours.palette.secondary
        fill: root.active ? 1 : 0
        fontStyle: Tokens.font.icon.builders.small.weight(Font.Bold).build()
    }
}
