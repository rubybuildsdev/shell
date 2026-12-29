pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.services
import qs.utils

RowLayout {
    spacing: Tokens.spacing.small
    visible: Config.bar.position === BarPosition.Top || Config.bar.position === BarPosition.Bottom

    MaterialIcon {
        text: "waving_hand"
        color: Colours.palette.tertiary
        fontStyle: Tokens.font.icon.size(20).build()
    }

    StyledText {
        readonly property string greeting: Time.hours < 4 ? Tr.tr("Good night") : Time.hours < 11 ? Tr.tr("Good morning") : Time.hours < 15 ? Tr.tr("Good afternoon") : Time.hours < 19 ? Tr.tr("Good evening") : Tr.tr("Good night")
        text: greeting + ", " + Paths.home.split("/").pop().replace(/^./, c => c.toUpperCase()) + "!"
        font: Tokens.font.body.medium
        color: Colours.palette.onSurface
    }
}
