pragma Singleton

import QtQuick
import Quickshell
import qs.services

Singleton {
    id: root

    property bool open: false
    property string targetScreen: ""
    property var items: []
    property int currentIndex: 0

    function collectWindows(): var {
        const list = Hypr.toplevels.values.filter(t => !Hypr.isToplevelIgnored(t)).map(t => {
            const ipc = t.lastIpcObject ?? {};
            const wsName = String(t.workspace?.name ?? ipc.workspace?.name ?? "");
            const wsLabel = wsName.startsWith("special:") ? wsName.slice("special:".length) : wsName;
            return {
                address: String(ipc.address ?? t.address ?? ""),
                title: String(ipc.title ?? t.title ?? ipc.class ?? ""),
                appClass: String(ipc.class ?? ""),
                wsLabel: wsLabel,
                isSpecial: wsName.startsWith("special:"),
                focusId: typeof ipc.focusHistoryID === "number" ? ipc.focusHistoryID : 9999
            };
        }).filter(item => item.address.length > 0);
        list.sort((a, b) => a.focusId - b.focusId);
        return list;
    }

    function openNext(): void {
        if (!open) {
            const list = collectWindows();
            if (list.length === 0)
                return;
            items = list;
            targetScreen = Hypr.focusedMonitor?.name ?? "";
            currentIndex = list.length > 1 ? 1 : 0;
            open = true;
            return;
        }
        if (items.length === 0)
            return;
        currentIndex = (currentIndex + 1) % items.length;
    }

    function openPrev(): void {
        if (!open) {
            const list = collectWindows();
            if (list.length === 0)
                return;
            items = list;
            targetScreen = Hypr.focusedMonitor?.name ?? "";
            currentIndex = list.length - 1;
            open = true;
            return;
        }
        if (items.length === 0)
            return;
        currentIndex = (currentIndex - 1 + items.length) % items.length;
    }

    function confirmAt(index: int): void {
        const target = items[index];
        open = false;
        if (!target || !target.address)
            return;
        const addr = target.address.startsWith("0x") ? target.address : `0x${target.address}`;
        Hypr.dispatch(`hl.dsp.focus({ window = ${Hypr.luaString(`address:${addr}`)} })`);
    }

    function confirm(): void {
        confirmAt(currentIndex);
    }

    function cancel(): void {
        open = false;
    }
}
