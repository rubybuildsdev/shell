pragma Singleton

import QtQuick
import Caelestia.I18n

QtObject {
    id: root

    readonly property list<var> pages: [
        {
            label: Tr.tr("Wallpaper & style"),
            icon: "palette",
            description: Tr.tr("Wallpaper, fonts, colours"),
            category: "appearance"
        },
        {
            label: Tr.tr("Display"),
            icon: "monitor",
            description: Tr.tr("Resolution, scale, orientation, mirroring"),
            category: "appearance"
        },
        {
            label: Tr.tr("Input"),
            icon: "keyboard",
            description: Tr.tr("Touchpad, mouse, keyboard"),
            category: "connectivity"
        },
        {
            label: Tr.tr("Network"),
            icon: "wifi",
            description: Tr.tr("Wi-Fi, ethernet, VPN"),
            category: "connectivity"
        },
        {
            label: Tr.tr("Connected devices"),
            icon: "devices_other",
            description: Tr.tr("Bluetooth, pairing"),
            category: "connectivity",
            noFill: true
        },
        {
            label: Tr.tr("Audio"),
            icon: "volume_up",
            description: Tr.tr("App volumes, sound devices"),
            category: "connectivity"
        },
        {
            label: Tr.tr("Updates"),
            icon: "update",
            description: Tr.tr("System updates"),
            category: "system"
        },
        {
            label: Tr.tr("Plugins"),
            icon: "extension",
            description: Tr.tr("Manage plugins"),
            category: "system"
        },
        {
            label: Tr.tr("Autostart"),
            icon: "rocket_launch",
            description: Tr.tr("Apps that start on login"),
            category: "system"
        },
        {
            label: Tr.tr("Lock and idle"),
            icon: "lock",
            description: Tr.tr("Lock, screen off, suspend timers"),
            category: "system"
        },
        {
            label: Tr.tr("Panels"),
            icon: "dock_to_bottom",
            description: Tr.tr("Dashboard, taskbar, launcher, sidebar"),
            category: "shell"
        },
        {
            label: Tr.tr("Apps"),
            icon: "apps",
            description: Tr.tr("Default apps, favourites, hidden apps"),
            category: "shell"
        },
        {
            label: Tr.tr("Services"),
            icon: "build",
            description: Tr.tr("Poll intervals, lyrics backend"),
            category: "shell"
        },
        {
            label: Tr.tr("Language & region"),
            icon: "globe",
            description: Tr.tr("UI language, weather location, display units"),
            category: "shell"
        },
        {
            label: Tr.tr("Keybinds"),
            icon: "keyboard_alt",
            description: Tr.tr("Keyboard shortcuts"),
            category: "shell"
        },
        {
            label: Tr.tr("Window rules"),
            icon: "rule",
            description: Tr.tr("Per-app window behaviour"),
            category: "shell"
        },
        {
            label: Tr.tr("About"),
            icon: "info",
            description: Tr.tr("System information, credits"),
            category: "about"
        },
    ]
}
