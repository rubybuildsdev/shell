#pragma once

#include "settings/objectnode.hpp"
#include "common.hpp"
#include "enums.hpp"

namespace caelestia::shell::config {

class LockConfig : public settings::ObjectNode {
    CONFIG_NODE(LockConfig, settings::ObjectNode)

    CONFIG_GLOBAL_PROPERTY(bool, enabled, true)
    CONFIG_PROPERTY(bool, hidden, false)
    CONFIG_PROPERTY(bool, useWallpaper, false)
    CONFIG_PROPERTY(bool, recolourLogo, true)
    CONFIG_GLOBAL_PROPERTY(bool, enableFprint, true)
    CONFIG_GLOBAL_PROPERTY(int, maxFprintTries, 3)
    CONFIG_GLOBAL_PROPERTY(bool, enableFaceAuth, true)
    CONFIG_GLOBAL_ENUM_PROPERTY(FaceAuthProvider, faceAuthProvider, FaceAuthProvider::Howdy)
    CONFIG_GLOBAL_PROPERTY(int, maxFaceAuthTries, 3)
    CONFIG_GLOBAL_PROPERTY(bool, triggerFaceAuthOnWake, true)
    CONFIG_PROPERTY(bool, hideNotifs, false)
    CONFIG_PROPERTY(QString, profileShape, u"ClamShell"_s)
    CONFIG_PROPERTY(bool, profileRotate, true)
    CONFIG_PROPERTY(int, profileRotateSeconds, 12)
    CONFIG_PROPERTY(int, profileSizePercent, 80)
    CONFIG_GLOBAL_PROPERTY(bool, enableSessionControls, false)
};

} // namespace caelestia::shell::config
