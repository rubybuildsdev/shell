pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.modules.bar as Bar
import qs.modules.bar.popouts

Item {
    id: root

    required property ShellScreen screen
    required property Bar.BarWrapper bar
    required property real borderThickness

    readonly property alias content: content
    property real offsetScale: content.isDetached || content.hasCurrent ? 0 : 1

    visible: width > 0 && height > 0
    clip: true

    implicitWidth: bar.isHorizontal || content.isDetached ? content.implicitWidth : content.implicitWidth * (1 - offsetScale)
    implicitHeight: bar.isVertical || content.isDetached ? content.implicitHeight : content.implicitHeight * (1 - offsetScale)

    x: {
        if (content.isDetached)
            return (parent.width - content.nonAnimWidth) / 2;
        if (bar.isRight)
            return parent.width - width;
        if (bar.isHorizontal) {
            const off = content.currentCenter - bar.leftThickness - content.nonAnimWidth / 2;
            const diff = parent.width - Math.floor(off + content.nonAnimWidth);
            if (diff < 0)
                return off + diff;
            return Math.max(off, 0);
        }
        return 0;
    }
    y: {
        if (content.isDetached)
            return (parent.height - content.nonAnimHeight) / 2;
        if (bar.isBottom)
            return parent.height - height;
        if (bar.isTop)
            return 0;

        const off = content.currentCenter - bar.topThickness - content.nonAnimHeight / 2;
        const diff = parent.height - Math.floor(off + content.nonAnimHeight);
        if (diff < 0)
            return off + diff;
        return Math.max(off, 0);
    }

    Behavior on offsetScale {
        Anim {}
    }

    Behavior on x {
        enabled: root.content.isDetached || (root.bar.isHorizontal && root.offsetScale < 1)

        Anim {
            duration: content.animLength
            easing: content.animCurve
        }
    }

    Behavior on y {
        enabled: root.content.isDetached || (root.bar.isVertical && root.offsetScale < 1)

        Anim {
            duration: content.animLength
            easing: content.animCurve
        }
    }

    Wrapper {
        id: content

        screen: root.screen
        offsetScale: root.offsetScale
        x: root.bar.isLeft ? (-implicitWidth - 5) * root.offsetScale : (root.bar.isRight ? root.width - implicitWidth + (implicitWidth + 5) * root.offsetScale : (root.width - implicitWidth) / 2)
        y: root.bar.isTop ? (-implicitHeight - 5) * root.offsetScale : (root.bar.isBottom ? root.height - implicitHeight + (implicitHeight + 5) * root.offsetScale : (root.height - implicitHeight) / 2)
    }
}
