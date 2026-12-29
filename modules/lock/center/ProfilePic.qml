pragma ComponentBehavior: Bound

import QtQuick
import M3Shapes
import Caelestia
import Caelestia.Config
import Caelestia.Multimedia
import Caelestia.Scheme
import qs.components
import qs.utils

Item {
    id: root

    required property int centerWidth

    implicitWidth: Math.round(centerWidth * 0.7)
    implicitHeight: implicitWidth

    MaterialShape {
        id: shape

        anchors.centerIn: parent
        implicitSize: root.implicitWidth
        shape: MaterialShape[GlobalConfig.lock.profileShape] ?? MaterialShape.ClamShell
        color: Colours.palette.primary
        visible: false
    }

    Visual {
        id: pfp

        anchors.centerIn: parent
        width: root.implicitWidth
        height: root.implicitWidth
        source: Paths.home + "/.face"
        playing: true
        visible: false
    }

    ShaderEffectSource {
        id: pfpTex
        sourceItem: pfp
        hideSource: true
        live: true
    }

    ShaderEffectSource {
        id: shapeTex
        sourceItem: shape
        hideSource: true
        live: true
    }

    ShaderEffect {
        anchors.centerIn: parent
        width: root.implicitWidth
        height: root.implicitWidth
        property variant source: pfpTex
        property variant mask: shapeTex
        property real angle: 0
        property real maskScale: GlobalConfig.lock.profileSizePercent / 100
        fragmentShader: Qt.resolvedUrl("shaders/rotmask.frag.qsb")

        NumberAnimation on angle {
            from: 0
            to: Math.PI * 2
            duration: GlobalConfig.lock.profileRotateSeconds * 1000
            loops: Animation.Infinite
            running: GlobalConfig.lock.profileRotate
        }
    }

    MaterialIcon {
        anchors.centerIn: parent
        text: "person"
        color: Colours.palette.onSurfaceVariant
        fontStyle: Tokens.font.icon.size(root.centerWidth / 4).build()
        visible: !pfp.ready
    }
}
