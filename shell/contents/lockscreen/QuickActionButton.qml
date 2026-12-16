import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts

import org.kde.plasma.quicksetting.flashlight
import org.kde.plasma.private.mobileshell as MobileShell
import org.kde.plasma.private.mobileshell.shellsettingsplugin as ShellSettings

AbstractButton {
    id: root

    property int buttonAction
    signal actionTriggered()
    property bool isRightButton: false
    property bool hideButton: false
    property var sharedBlurredBg: null
    readonly property int effectiveAction: (buttonAction !== ShellSettings.Settings.None)
        ? buttonAction
        : (isRightButton ? ShellSettings.Settings.Camera : ShellSettings.Settings.Flashlight)
    property bool localTorchFallback: false
    property real torchIntensity: 0.72
    property bool surgeActive: false
    property bool handledByHold: false

    readonly property bool isActivated: {
        if (effectiveAction === ShellSettings.Settings.Flashlight) {
            return localTorchFallback;
        }
        return pressed || surgeActive;
    }

    readonly property real targetScale: {
        if (pressed) return 43.0 / 52.0;
        if (surgeActive) return 62.0 / 52.0;
        return 1.0;
    }

    property real animScale: targetScale
    Behavior on animScale {
        SpringAnimation {
            spring: 6.8
            damping: 0.28
            mass: 1.0
            epsilon: 0.002
        }
    }

    readonly property real targetY: {
        if (pressed) return 2.0;
        if (surgeActive) return -6.5;
        return 0.0;
    }

    property real animY: targetY
    Behavior on animY {
        SpringAnimation {
            spring: 6.8
            damping: 0.28
            mass: 1.0
            epsilon: 0.05
        }
    }

    readonly property real targetIconScale: {
        if (pressed) return 0.78;
        if (surgeActive) return 1.24;
        return 1.0;
    }

    property real iconScale: targetIconScale
    Behavior on iconScale {
        SpringAnimation {
            spring: 8.2
            damping: 0.29
            mass: 0.9
            epsilon: 0.002
        }
    }

    MobileShell.HapticsEffect { id: haptics }

    visible: !hideButton && effectiveAction !== ShellSettings.Settings.None
    implicitWidth: 52
    implicitHeight: 52
    width: 52
    height: 52
    padding: 0

    transform: [
        Scale {
            origin.x: width * 0.5
            origin.y: height * 0.5
            xScale: root.animScale
            yScale: root.animScale
        },
        Translate {
            y: root.animY
        }
    ]

    Canvas {
        id: outerRimGlow
        anchors.centerIn: parent
        width: 84
        height: 84
        z: -1
        opacity: root.isActivated && !root.pressed ? (root.surgeActive ? 0.95 : 0.72) : 0.0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var grad = ctx.createRadialGradient(42, 42, 23, 42, 42, 41);
            grad.addColorStop(0.0, "rgba(255, 252, 240, 0.42)");
            grad.addColorStop(0.35, "rgba(255, 248, 225, 0.20)");
            grad.addColorStop(0.70, "rgba(255, 245, 215, 0.06)");
            grad.addColorStop(1.0, "rgba(255, 245, 215, 0.0)");
            ctx.fillStyle = grad;
            ctx.fillRect(0, 0, 84, 84);
        }
    }

    background: LumenGlass {
        anchors.fill: parent
        bgSource: root.sharedBlurredBg
        darkMode: 0.0
        progress: root.surgeActive ? 0.75 : (root.isActivated ? 0.25 : 0.0)
        cornerRadius: 26
    }

    contentItem: Item {
        anchors.fill: parent

        transform: Scale {
            origin.x: width * 0.5
            origin.y: height * 0.5
            xScale: root.iconScale
            yScale: root.iconScale
        }

        Canvas {
            id: ringGlyph
            visible: root.effectiveAction === ShellSettings.Settings.Flashlight
            anchors.centerIn: parent
            width: 26
            height: 26
            property bool isOn: root.isActivated
            property bool isDown: root.pressed
            onIsOnChanged: requestPaint()
            onIsDownChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                if (isDown) {
                    ctx.strokeStyle = isOn ? "rgba(255, 255, 255, 0.45)" : "rgba(255, 255, 255, 0.58)";
                } else if (isOn) {
                    ctx.strokeStyle = "#FFD600";
                } else {
                    ctx.strokeStyle = "#FFFFFF";
                }
                ctx.lineWidth = 3.2;
                ctx.beginPath();
                ctx.arc(13, 13, 9.2, 0, Math.PI * 2, false);
                ctx.stroke();
            }
        }

        Canvas {
            id: cameraGlyph
            visible: root.effectiveAction === ShellSettings.Settings.Camera
            anchors.centerIn: parent
            width: 24
            height: 24
            property bool isOn: root.isActivated
            property bool isDown: root.pressed
            onIsOnChanged: requestPaint()
            onIsDownChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = isDown
                    ? "rgba(255, 255, 255, 0.58)"
                    : (isOn ? "#FFD600" : "#FFFFFF");
                ctx.lineWidth = 2.1;
                ctx.lineJoin = "round";
                ctx.lineCap = "round";
                ctx.beginPath();
                ctx.roundedRect(2.5, 6.8, 19, 13.2, 3.4, 3.4);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(7.8, 6.8);
                ctx.lineTo(9.3, 4.4);
                ctx.lineTo(14.7, 4.4);
                ctx.lineTo(16.2, 6.8);
                ctx.stroke();
                ctx.beginPath();
                ctx.arc(12, 13.4, 3.6, 0, Math.PI * 2, false);
                ctx.stroke();
            }
        }
    }

    onPressedChanged: {
        if (pressed) {
            handledByHold = false;
            surgeTimer.stop();
            surgeActive = false;
            holdTimer.restart();
        } else {
            holdTimer.stop();
        }
    }

    onClicked: {
        if (!handledByHold) {
            haptics.buttonVibrate();
            triggerButtonAction();
        }
    }

    function setFlashlightEnabled(enabled) {
        if (effectiveAction !== ShellSettings.Settings.Flashlight) return;
        if (root.localTorchFallback !== enabled) {
            root.localTorchFallback = enabled;
            if (enabled) {
                root.surgeActive = true;
                surgeTimer.restart();
            }
            if (typeof FlashlightUtil !== "undefined" && FlashlightUtil.torchEnabled !== enabled) {
                FlashlightUtil.toggleTorch();
            }
        }
    }

    function triggerButtonAction() {
        switch (effectiveAction) {
            case ShellSettings.Settings.Flashlight:
                var nextState = !root.localTorchFallback;
                root.localTorchFallback = nextState;
                if (nextState) {
                    root.surgeActive = true;
                    surgeTimer.restart();
                } else {
                    root.surgeActive = false;
                }
                if (typeof FlashlightUtil !== "undefined") FlashlightUtil.toggleTorch();
                return;
            case ShellSettings.Settings.Camera:
                root.surgeActive = true;
                surgeTimer.restart();
                root.actionTriggered();
                return;
        }
    }

    Timer {
        id: holdTimer
        interval: 180
        repeat: false
        onTriggered: {
            handledByHold = true;
            haptics.buttonVibrate();
            triggerButtonAction();
        }
    }

    Timer {
        id: surgeTimer
        interval: 165
        repeat: false
        onTriggered: root.surgeActive = false
    }
}
