pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.components
import qs.utils
import qs.modules.bar.components as BarComponents
import qs.modules.bar.popouts as BarPopouts

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property bool fullscreen

    readonly property int position: Config.bar.position
    readonly property bool isHorizontal: position === BarPosition.Top || position === BarPosition.Bottom
    readonly property bool isVertical: !isHorizontal
    readonly property bool isLeft: position === BarPosition.Left
    readonly property bool isRight: position === BarPosition.Right
    readonly property bool isTop: position === BarPosition.Top
    readonly property bool isBottom: position === BarPosition.Bottom

    readonly property bool disabled: Strings.testRegexList(Config.bar.excludedScreens, screen.name)

    readonly property int padding: Math.max(Tokens.padding.small, Config.border.thickness)
    readonly property int contentThickness: Tokens.sizes.bar.innerWidth + padding * 2
    readonly property int contentWidth: contentThickness
    readonly property int exclusiveZone: !disabled && (Config.bar.persistent || screenState.bar) ? contentThickness : Config.border.thickness
    readonly property bool shouldBeVisible: !fullscreen && !disabled && (Config.bar.persistent || screenState.bar || isHovered)
    property bool isHovered
    property real barThickness: fullscreen ? 0 : (shouldBeVisible ? contentThickness : Config.border.thickness)
    readonly property int clampedThickness: Math.max(Config.border.minThickness, barThickness)
    readonly property int clampedWidth: isVertical ? clampedThickness : Config.border.minThickness

    readonly property real leftThickness: isLeft ? barThickness : (fullscreen ? 0 : Config.border.thickness)
    readonly property real rightThickness: isRight ? barThickness : (fullscreen ? 0 : Config.border.thickness)
    readonly property real topThickness: isTop ? barThickness : (fullscreen ? 0 : Config.border.thickness)
    readonly property real bottomThickness: isBottom ? barThickness : (fullscreen ? 0 : Config.border.thickness)
    readonly property real leftClamped: isLeft ? clampedThickness : Config.border.clampedThickness
    readonly property real rightClamped: isRight ? clampedThickness : Config.border.clampedThickness
    readonly property real topClamped: isTop ? clampedThickness : Config.border.clampedThickness
    readonly property real bottomClamped: isBottom ? clampedThickness : Config.border.clampedThickness

    function closeTray(): void {
        (content.item as Bar)?.closeTray();
    }

    function checkPopout(x: real, y: real): void {
        if (!content.item || !parent)
            return;
        const pt = parent.mapToItem(content.item, x, y);
        (content.item as Bar)?.checkPopout(pt.x, pt.y);
    }

    function handleWheel(x: real, y: real, angleDelta: point): void {
        if (!content.item || !parent)
            return;
        const pt = parent.mapToItem(content.item, x, y);
        (content.item as Bar)?.handleWheel(pt.x, pt.y, angleDelta);
    }

    clip: true
    visible: barThickness > Config.border.thickness
    implicitWidth: isVertical ? barThickness : 0
    implicitHeight: isHorizontal ? barThickness : 0

    Behavior on barThickness {
        Anim {
            type: root.shouldBeVisible ? Anim.DefaultSpatial : Anim.Emphasized
        }
    }

    Loader {
        id: content

        active: root.shouldBeVisible
        x: root.isLeft ? root.width - width : 0
        y: root.isTop ? root.height - height : 0
        width: root.isVertical ? root.contentThickness : root.width
        height: root.isHorizontal ? root.contentThickness : root.height

        sourceComponent: Bar {
            screen: root.screen
            screenState: root.screenState
            popouts: root.popouts
            fullscreen: root.fullscreen
        }
    }

    BarComponents.PinnedApps {
        anchors.centerIn: parent
        z: 2
    }
}
