import QtQuick
import Quickshell.Io

Canvas {
    id: root

    property real zoom: 1
    property real offsetX: 0
    property real offsetY: 0

    onZoomChanged: requestPaint()
    onOffsetXChanged: requestPaint()
    onOffsetYChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    FileView {
        path: "/run/user/1000/hypr-canvas.state"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const s = JSON.parse(text());
                root.zoom = s.zoom;
                root.offsetX = s.offset[0];
                root.offsetY = s.offset[1];
            } catch (e) {}
        }
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.fillStyle = "#808080";
        ctx.fillRect(0, 0, width, height);
        const step = 48 * zoom;
        if (step < 8)
            return;
        const cx = width / 2;
        const cy = height / 2;
        const startX = ((cx - offsetX * zoom) % step + step) % step;
        const startY = ((cy - offsetY * zoom) % step + step) % step;
        ctx.fillStyle = "#696969";
        const r = Math.max(1, 2 * zoom);
        for (let x = startX; x < width; x += step)
            for (let y = startY; y < height; y += step) {
                ctx.beginPath();
                ctx.arc(x, y, r, 0, Math.PI * 2);
                ctx.fill();
            }
    }
}
