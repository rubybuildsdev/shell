pragma Singleton

import QtQuick
import Quickshell
import Caelestia.Config
import qs.modules.launcher.services

Singleton {
    id: root

    readonly property var pinnedIds: GlobalConfig.bar.pinnedApps

    function normalizeAddr(addr: string): string {
        if (!addr)
            return "";
        return addr.startsWith("0x") ? addr : `0x${addr}`;
    }

    function isPinned(appId: string): bool {
        if (!appId)
            return false;
        return pinnedIds.includes(appId);
    }

    function pin(appId: string): void {
        if (!appId || isPinned(appId))
            return;
        GlobalConfig.bar.pinnedApps = [...pinnedIds, appId];
    }

    function unpin(appId: string): void {
        if (!appId)
            return;
        GlobalConfig.bar.pinnedApps = pinnedIds.filter(id => id !== appId);
    }

    function togglePin(appId: string): void {
        if (isPinned(appId))
            unpin(appId);
        else
            pin(appId);
    }

    function movePin(fromIndex: int, toIndex: int): void {
        const list = [...pinnedIds];
        if (fromIndex < 0 || toIndex < 0 || fromIndex >= list.length || toIndex >= list.length || fromIndex === toIndex)
            return;
        const item = list.splice(fromIndex, 1)[0];
        list.splice(toIndex, 0, item);
        GlobalConfig.bar.pinnedApps = list;
    }

    function entryForId(appId: string): DesktopEntry {
        if (!appId)
            return null;
        return DesktopEntries.byId(appId) ?? DesktopEntries.applications.values.find(e => e.id === appId || e.id.toLowerCase() === appId.toLowerCase()) ?? null;
    }

    function entryForClass(appClass: string): DesktopEntry {
        if (!appClass)
            return null;
        const low = appClass.toLowerCase();
        const apps = DesktopEntries.applications.values;
        return DesktopEntries.byId(appClass)
            ?? apps.find(e => (e.startupClass ?? "").toLowerCase() === low)
            ?? apps.find(e => e.id.toLowerCase() === low)
            ?? apps.find(e => e.id.toLowerCase().endsWith(`.${low}`))
            ?? apps.find(e => (e.name ?? "").toLowerCase() === low)
            ?? null;
    }

    function toplevelMatches(toplevel: var, appId: string, entry: DesktopEntry): bool {
        if (!toplevel || Hypr.isToplevelIgnored(toplevel))
            return false;
        const cls = String(toplevel.lastIpcObject?.class ?? "").toLowerCase();
        if (!cls)
            return false;
        const idLow = (appId ?? "").toLowerCase();
        const scLow = (entry?.startupClass ?? "").toLowerCase();
        const nameLow = (entry?.name ?? "").toLowerCase();
        return cls === idLow || (scLow && cls === scLow) || idLow.endsWith(`.${cls}`) || (nameLow && cls === nameLow);
    }

    function toplevelsForApp(appId: string, entry: DesktopEntry): var {
        return Hypr.toplevels.values.filter(t => toplevelMatches(t, appId, entry));
    }

    function isFocusedApp(appId: string, entry: DesktopEntry): bool {
        const active = Hypr.activeToplevel;
        if (!active)
            return false;
        return toplevelMatches(active, appId, entry);
    }

    function activateOrLaunch(appId: string, entry: DesktopEntry): void {
        const wins = toplevelsForApp(appId, entry);
        if (wins.length === 0) {
            if (entry)
                Apps.launch(entry);
            return;
        }

        const active = Hypr.activeToplevel;
        const focusedWin = wins.find(w => active && normalizeAddr(String(w.lastIpcObject?.address ?? w.address ?? "")) === normalizeAddr(String(active.lastIpcObject?.address ?? active.address ?? "")));
        if (focusedWin) {
            const addr = normalizeAddr(String(focusedWin.lastIpcObject?.address ?? focusedWin.address ?? ""));
            if (addr)
                Hypr.dispatch(`hl.dsp.window.move({ window = ${Hypr.luaString(`address:${addr}`)}, workspace = "special:minimized", follow = false })`);
            return;
        }

        const target = wins[0];
        const targetAddr = normalizeAddr(String(target.lastIpcObject?.address ?? target.address ?? ""));
        if (!targetAddr)
            return;
        const wsName = String(target.workspace?.name ?? target.lastIpcObject?.workspace?.name ?? "");
        if (wsName === "special:minimized") {
            const curWs = String(Hypr.focusedWorkspace?.id ?? Hypr.focusedWorkspace?.name ?? "1");
            Hypr.dispatch(`hl.dsp.window.move({ window = ${Hypr.luaString(`address:${targetAddr}`)}, workspace = ${Hypr.luaString(curWs)}, follow = true })`);
        }
        Hypr.dispatch(`hl.dsp.focus({ window = ${Hypr.luaString(`address:${targetAddr}`)} })`);
    }
}
