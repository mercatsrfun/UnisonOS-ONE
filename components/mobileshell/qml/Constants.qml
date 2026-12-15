import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mobileshell.shellsettingsplugin as ShellSettings
import org.kde.plasma.private.mobileshell.state as MobileShellState

pragma Singleton

QtObject {
    id: root
    readonly property var panelSettings: MobileShellState.PanelSettingsDBusClient {
        screenName: Screen.name
    }

    readonly property real defaultTopPanelHeight: 44

    readonly property real topPanelHeight: {
        if (root.panelSettings.statusBarHeight <= 0) {
            return defaultTopPanelHeight;
        }
        return root.panelSettings.statusBarHeight;
    }

    readonly property real defaultNavigationPanelThickness: Kirigami.Units.gridUnit * 2
    readonly property real defaultGesturePanelThickness: Kirigami.Units.gridUnit

    readonly property real navigationPanelThickness: {
        if (!ShellSettings.Settings.navigationPanelEnabled) {
            return ShellSettings.Settings.gesturePanelEnabled ? defaultGesturePanelThickness : 0;
        }
        if (root.panelSettings.navigationPanelHeight <= 0) {
            return defaultNavigationPanelThickness;
        }
        return root.panelSettings.navigationPanelHeight;
    }

    readonly property real screenEdgeTouchTarget: (ShellSettings.Settings.gesturePanelEnabled && !ShellSettings.Settings.navigationPanelEnabled) ? defaultGesturePanelThickness : 8
    onScreenEdgeTouchTargetChanged: {
        if (ShellSettings.KWinSettings.screenEdgeTouchTarget != screenEdgeTouchTarget) {
            ShellSettings.KWinSettings.screenEdgeTouchTarget = screenEdgeTouchTarget;
        }
    }

    function navigationPanelOnSide(screenWidth: real, screenHeight: real): bool {
        return false;
    }
}
