pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.Multimedia
import Caelestia.Scheme
import qs.components
import qs.components.controls

Item {
    id: root

    property alias source: img.source
    property alias text: label.text
    property alias radius: imgWrapper.radius
    property alias imgHeight: imgWrapper.implicitHeight
    property bool fillLabel: true
    property int navIndex: -1
    property int navColumns: 1

    signal clicked

    function moveFocus(dx: int, dy: int): void {
        if (navIndex < 0 || !parent)
            return;
        const target = navIndex + dx + dy * navColumns;
        for (const child of parent.children) {
            if (child.navIndex === target && child.enabled) {
                child.forceActiveFocus();
                return;
            }
        }
    }

    activeFocusOnTab: enabled

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Left)
            moveFocus(-1, 0);
        else if (event.key === Qt.Key_Right)
            moveFocus(1, 0);
        else if (event.key === Qt.Key_Up)
            moveFocus(0, -1);
        else if (event.key === Qt.Key_Down)
            moveFocus(0, 1);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
            clicked();
        else
            return;
        event.accepted = true;
    }

    Layout.fillWidth: true
    implicitHeight: layout.implicitHeight

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: Tokens.spacing.small

        ClipRect {
            id: imgWrapper

            Layout.fillWidth: true
            implicitHeight: width
            radius: Tokens.rounding.largeIncreased
            color: Colours.tPalette.surfaceContainer

            Loader {
                anchors.centerIn: parent

                opacity: img.ready ? 0 : 1
                active: opacity > 0

                sourceComponent: StyledRect {
                    implicitWidth: loadingIndicator.implicitSize + Tokens.padding.large * 2
                    implicitHeight: loadingIndicator.implicitSize + Tokens.padding.large * 2

                    color: Colours.palette.primaryContainer
                    radius: Tokens.rounding.full

                    LoadingIndicator {
                        id: loadingIndicator

                        anchors.centerIn: parent
                        containsIcon: true
                        implicitSize: Math.min(imgWrapper.width, imgWrapper.height) * 0.3
                    }
                }

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
            }

            Visual {
                id: img

                anchors.fill: parent
                playing: stateLayer.containsMouse
            }
        }

        StyledText {
            id: label

            Layout.bottomMargin: Tokens.padding.small
            Layout.fillWidth: true
            color: Colours.palette.onSurfaceVariant
            font: Tokens.font.label.builders.small.weight(Font.Medium).build()
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }
    }

    StyledRect {
        anchors.fill: parent
        anchors.margins: -Tokens.padding.extraSmall
        visible: root.activeFocus
        color: "transparent"
        radius: Tokens.rounding.largeIncreased
        border.width: 2
        border.color: Colours.palette.primary
    }

    StateLayer {
        id: stateLayer

        anchors.bottomMargin: root.fillLabel ? 0 : layout.implicitHeight - imgWrapper.implicitHeight
        onPressed: root.forceActiveFocus()
        onClicked: root.clicked()
    }
}
