pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Components
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.components.widgets
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("Wallpaper & style")

    readonly property list<MenuItem> transitionItems: [
        MenuItem { text: "Chromatic bloom"; value: WallpaperTransition.ChromaticBloom },
        MenuItem { text: "Colour distance"; value: WallpaperTransition.ColourDistance },
        MenuItem { text: "Crossfade"; value: WallpaperTransition.Crossfade },
        MenuItem { text: "Crosshatch"; value: WallpaperTransition.Crosshatch },
        MenuItem { text: "Crosswarp"; value: WallpaperTransition.Crosswarp },
        MenuItem { text: "Directional"; value: WallpaperTransition.Directional },
        MenuItem { text: "Directional wipe"; value: WallpaperTransition.DirectionalWipe },
        MenuItem { text: "Fade colour"; value: WallpaperTransition.FadeColour },
        MenuItem { text: "Glitch"; value: WallpaperTransition.Glitch },
        MenuItem { text: "Glitch displace"; value: WallpaperTransition.GlitchDisplace },
        MenuItem { text: "Heat melt"; value: WallpaperTransition.HeatMelt },
        MenuItem { text: "Ink splash"; value: WallpaperTransition.InkSplash },
        MenuItem { text: "Inkwell drop"; value: WallpaperTransition.InkwellDrop },
        MenuItem { text: "Iris"; value: WallpaperTransition.Iris },
        MenuItem { text: "Morph"; value: WallpaperTransition.Morph },
        MenuItem { text: "Parametric glitch"; value: WallpaperTransition.ParametricGlitch },
        MenuItem { text: "Perlin"; value: WallpaperTransition.Perlin },
        MenuItem { text: "Pixelate"; value: WallpaperTransition.Pixelate },
        MenuItem { text: "Pixelfade wave"; value: WallpaperTransition.PixelfadeWave },
        MenuItem { text: "Plasma flow"; value: WallpaperTransition.PlasmaFlow },
        MenuItem { text: "Polka dots curtain"; value: WallpaperTransition.PolkaDotsCurtain },
        MenuItem { text: "Puzzle right"; value: WallpaperTransition.PuzzleRight },
        MenuItem { text: "Random squares"; value: WallpaperTransition.RandomSquares },
        MenuItem { text: "Smoke"; value: WallpaperTransition.Smoke },
        MenuItem { text: "Soft warp fade"; value: WallpaperTransition.SoftWarpFade },
        MenuItem { text: "Voronoi shatter"; value: WallpaperTransition.VoronoiShatter },
        MenuItem { text: "Zoom blur pull"; value: WallpaperTransition.ZoomBlurPull }
    ]

    readonly property list<MenuItem> surfacePresetItems: [
        MenuItem { text: "Solid"; value: "solid" },
        MenuItem { text: "Frosted glass"; value: "frosted" },
        MenuItem { text: "Liquid glass"; value: "liquid" }
    ]

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.large

        ClipRect {
            id: wallWrapper

            Layout.alignment: Qt.AlignHCenter
            implicitWidth: {
                const screen = root.nState.screen;
                return implicitHeight / screen.height * screen.width;
            }
            implicitHeight: {
                const screen = root.nState.screen;
                const cWidth = root.cappedWidth;
                return Math.min(Math.round(cWidth * 0.4), cWidth / screen.width * screen.height);
            }

            color: Colours.tPalette.surfaceContainer
            radius: Tokens.rounding.large

            Loader {
                anchors.centerIn: parent
                opacity: Config.background.wallpaperEnabled ? 0 : 1
                active: opacity > 0

                sourceComponent: ColumnLayout {
                    spacing: Tokens.spacing.extraSmall

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: "hide_image"
                        color: Colours.palette.onSurfaceVariant
                        fontStyle: Tokens.font.icon.extraLarge
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Tr.tr("Wallpaper disabled")
                        color: Colours.palette.onSurfaceVariant
                        font: Tokens.font.body.large
                    }
                }

                Behavior on opacity {
                    Anim {
                        type: Anim.SlowEffects
                    }
                }
            }

            WallpaperImpl {
                anchors.fill: parent
                opacity: Config.background.wallpaperEnabled ? 1 : 0

                Behavior on opacity {
                    Anim {
                        type: Anim.SlowEffects
                    }
                }
            }
        }

        ButtonRow {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.small

            IconTextButton {
                icon: "wallpaper"
                text: Tr.tr("Wallpapers")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                type: IconTextButton.Tonal
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                disabled: !Config.background.wallpaperEnabled
                onClicked: root.nState.openSubPage(1) // Wallpaper page
            }

            IconTextButton {
                icon: "palette"
                text: Tr.tr("Colours")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                type: IconTextButton.Tonal
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                onClicked: root.nState.openSubPage(3) // Colours page
            }
        }

        ToggleRow {
            first: true
            text: Tr.tr("Display wallpaper")
            checked: Config.background.wallpaperEnabled
            onToggled: GlobalConfig.background.wallpaperEnabled = checked
        }

        SelectRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            label: Tr.tr("Wallpaper transition")
            subtext: Tr.tr("Animation when switching wallpapers")
            enabled: Config.background.wallpaperEnabled
            menuItems: root.transitionItems
            active: root.transitionItems.find(i => i.value === GlobalConfig.background.wallpaperTransition) ?? root.transitionItems[2]
            onSelected: item => GlobalConfig.background.wallpaperTransition = item.value
        }

        SelectRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            label: Tr.tr("Surface preset")
            subtext: Tr.tr("Solid, frosted glass, or native liquid glass")
            menuItems: root.surfacePresetItems
            active: root.surfacePresetItems.find(i => i.value === GlobalConfig.appearance.surfacePreset) ?? root.surfacePresetItems[1]
            onSelected: item => {
                GlobalConfig.appearance.surfacePreset = item.value;
                if (item.value === "solid") {
                    GlobalConfig.appearance.transparency.enabled = false;
                } else if (item.value === "frosted") {
                    GlobalConfig.appearance.transparency.enabled = true;
                    GlobalConfig.appearance.transparency.blurEnabled = true;
                    GlobalConfig.appearance.transparency.base = 0.55;
                    GlobalConfig.appearance.transparency.layers = 0.45;
                } else if (item.value === "liquid") {
                    GlobalConfig.appearance.transparency.enabled = true;
                    GlobalConfig.appearance.transparency.blurEnabled = true;
                    GlobalConfig.appearance.transparency.base = 0.65;
                    GlobalConfig.appearance.transparency.layers = 0.55;
                }
            }
        }

        ToggleRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing

            text: Tr.tr("Transparency")
            // TRANSLATORS: %1/%2 = opacity values from 0 to 1 for the base surface and layered surfaces
            subtext: Tr.tr("Base %1, layers %2").arg(Tokens.transparency.base).arg(Tokens.transparency.layers)
            checked: Tokens.transparency.enabled
            onToggled: GlobalConfig.appearance.transparency.enabled = checked
        }

        ToggleRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing

            text: Tr.tr("Blur")
            subtext: Tr.tr("Blur shell surfaces")
            disabled: !Tokens.transparency.enabled
            checked: Tokens.transparency.blurEnabled
            onToggled: GlobalConfig.appearance.transparency.blurEnabled = checked
        }

        ToggleRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing

            last: true
            text: Tr.tr("Dark theme")
            checked: Colours.mode === ColoursImpl.Dark
            onToggled: Colours.setMode(checked ? ColoursImpl.Dark : ColoursImpl.Light)
        }
        SectionHeader {
            text: Tr.tr("Appearance")
        }

        SliderRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            first: true
            label: Tr.tr("Global corner radius")
            value: GlobalConfig.appearance.rounding.scale
            from: 0
            to: 2
            stepSize: 0.1
            decimals: 1
            suffix: "x"
            onMoved: value => GlobalConfig.appearance.rounding.scale = value
        }

        SliderRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            label: Tr.tr("Screen border thickness")
            value: GlobalConfig.border.thickness
            from: 0
            to: 30
            stepSize: 1
            suffix: " px"
            onMoved: value => GlobalConfig.border.thickness = Math.round(value)
        }

        SliderRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            label: Tr.tr("Spacing scale")
            value: GlobalConfig.appearance.spacing.scale
            from: 0.5
            to: 1.5
            stepSize: 0.05
            decimals: 2
            suffix: "x"
            onMoved: value => GlobalConfig.appearance.spacing.scale = value
        }

        SliderRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            label: Tr.tr("Padding scale")
            value: GlobalConfig.appearance.padding.scale
            from: 0.5
            to: 1.5
            stepSize: 0.05
            decimals: 2
            suffix: "x"
            onMoved: value => GlobalConfig.appearance.padding.scale = value
        }

        SliderRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            label: Tr.tr("Base transparency")
            value: GlobalConfig.appearance.transparency.base
            from: 0.1
            to: 1
            stepSize: 0.05
            valueMultiplier: 100
            decimals: 0
            suffix: "%"
            enabled: Tokens.transparency.enabled
            onMoved: value => GlobalConfig.appearance.transparency.base = value
        }

        SliderRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            label: Tr.tr("Layer transparency")
            value: GlobalConfig.appearance.transparency.layers
            from: 0.1
            to: 1
            stepSize: 0.05
            valueMultiplier: 100
            decimals: 0
            suffix: "%"
            enabled: Tokens.transparency.enabled
            onMoved: value => GlobalConfig.appearance.transparency.layers = value
        }

        SliderRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            label: Tr.tr("Liquid refraction")
            value: GlobalConfig.appearance.liquidGlass.refraction
            from: 0
            to: 48
            stepSize: 1
            decimals: 0
            suffix: " px"
            enabled: GlobalConfig.appearance.surfacePreset === "liquid"
            onMoved: value => GlobalConfig.appearance.liquidGlass.refraction = Math.round(value)
        }

        SliderRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            label: Tr.tr("Liquid bezel width")
            value: GlobalConfig.appearance.liquidGlass.bezel
            from: 4
            to: 36
            stepSize: 1
            decimals: 0
            suffix: " px"
            enabled: GlobalConfig.appearance.surfacePreset === "liquid"
            onMoved: value => GlobalConfig.appearance.liquidGlass.bezel = Math.round(value)
        }

        SliderRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            label: Tr.tr("Liquid dispersion")
            value: GlobalConfig.appearance.liquidGlass.dispersion
            from: 0
            to: 1
            stepSize: 0.05
            valueMultiplier: 100
            decimals: 0
            suffix: "%"
            enabled: GlobalConfig.appearance.surfacePreset === "liquid"
            onMoved: value => GlobalConfig.appearance.liquidGlass.dispersion = value
        }

        SliderRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            last: true
            label: Tr.tr("Liquid surface opacity")
            value: GlobalConfig.appearance.liquidGlass.surfaceOpacity
            from: 0.2
            to: 0.9
            stepSize: 0.05
            valueMultiplier: 100
            decimals: 0
            suffix: "%"
            enabled: GlobalConfig.appearance.surfacePreset === "liquid"
            onMoved: value => GlobalConfig.appearance.liquidGlass.surfaceOpacity = value
        }

        NavRow {
            first: true
            icon: "web_asset"
            text: Tr.tr("Windows")
            subtext: Tr.tr("Gaps, borders, blur, animations")
            onClicked: root.nState.openSubPage(4)
        }

        NavRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            last: true
            icon: "text_fields"
            text: Tr.tr("Font")
            subtext: Tr.tr("Shell font family")
            onClicked: root.nState.openSubPage(5)
        }

    }
}
