import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.plasma.quicksetting.flashlight
import org.kde.plasma.private.mobileshell as MobileShell
import org.kde.plasma.private.mobileshell.shellsettingsplugin as ShellSettings
import org.kde.kirigami as Kirigami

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
    property bool buttonHeld: false
    property real pressScale: pressed ? (buttonHeld ? 1.18 : 1.10) : 1.0
    property real fillAmount: 0.0

    readonly property bool isActivated: {
        if (effectiveAction === ShellSettings.Settings.Flashlight) {
            return localTorchFallback;
        }
        return pressed || buttonHeld;
    }

    Behavior on pressScale {
        NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
    }

    MobileShell.HapticsEffect { id: haptics }

    visible: !hideButton && effectiveAction !== ShellSettings.Settings.None
    implicitWidth: 60
    implicitHeight: 60
    width: 60
    height: 60
    padding: 0

    transform: Scale {
        origin.x: width * 0.5
        origin.y: height * 0.5
        xScale: root.pressScale
        yScale: root.pressScale
    }

    Rectangle {
        anchors.centerIn: parent
        width: 62
        height: 62
        radius: 31
        color: Qt.rgba(1.0, 1.0, 1.0, 0.28)
        opacity: root.isActivated ? 1.0 : 0.0
        visible: opacity > 0.01
        z: -1
        Behavior on opacity { NumberAnimation { duration: 220 } }
    }

    background: Item {
        width: 60
        height: 60

        ShaderEffect {
            id: btnGlassShader
            anchors.fill: parent
            property real progress: root.isActivated ? 1.0 : (root.pressed ? 0.55 : 0.0)
            property real dir: 1.0
            property real passMode: 6.0
            property vector2d itemSize: Qt.vector2d(60, 60)
            property vector2d screenSize: root.sharedBlurredBg
                ? Qt.vector2d(root.sharedBlurredBg.width, root.sharedBlurredBg.height)
                : Qt.vector2d(393, 852)
            property vector4d bgRect: {
                var _dep = root.x + root.y + root.pressScale + (root.visible ? 1 : 0);
                if (!root.sharedBlurredBg) return Qt.vector4d(root.isRightButton ? 317 : 16, 764, 60, 60);
                var pt = btnGlassShader.mapToItem(root.sharedBlurredBg, 0, 0);
                return Qt.vector4d(pt.x + _dep * 0.0, pt.y, 60, 60);
            }
            property vector4d colA_bg1: Qt.vector4d(0, 0, 0, 0)
            property vector4d colA_bg2: Qt.vector4d(0, 0, 0, 0)
            property vector4d colA_c1: Qt.vector4d(1, 1, 1, 0.22)
            property vector4d colA_c2: Qt.vector4d(1, 1, 1, 0.15)
            property vector4d colB_bg1: Qt.vector4d(0, 0, 0, 0)
            property vector4d colB_bg2: Qt.vector4d(0, 0, 0, 0)
            property vector4d colB_c1: Qt.vector4d(0, 0, 0, 0)
            property vector4d colB_c2: Qt.vector4d(0, 0, 0, 0)
            property var bgSource: root.sharedBlurredBg
            fragmentShader: Qt.resolvedUrl("coloros_metaball.frag.qsb")
        }

        Rectangle {
            anchors.centerIn: parent
            width: 46
            height: 46
            radius: 23
            color: Qt.rgba(1.0, 1.0, 1.0, root.isActivated ? 0.15 : 0.06)
            Behavior on color { ColorAnimation { duration: 200 } }
        }
    }

    contentItem: Item {
        anchors.fill: parent

        Image {
            visible: root.effectiveAction === ShellSettings.Settings.Flashlight
            anchors.centerIn: parent
            width: 24
            height: 24
            source: root.isActivated ? Qt.resolvedUrl("flashlight-activated.svg") : Qt.resolvedUrl("flashlight-unactivated.svg")
            sourceSize.width: 72
            sourceSize.height: 72
            fillMode: Image.PreserveAspectFit
            smooth: true
        }

        Canvas {
            visible: root.effectiveAction === ShellSettings.Settings.Camera
            anchors.centerIn: parent
            width: 24
            height: 24
            property bool active: root.isActivated
            onActiveChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = active ? "#FFFFFF" : "rgba(255, 255, 255, 0.78)";
                ctx.lineWidth = 2;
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
            pressedTimer.restart();
            buttonHeld = false;
            emptyAnimation.stop();
            fillAnimation.from = root.fillAmount;
            fillAnimation.start();
        } else {
            pressedTimer.stop();
            fillAnimation.stop();
            emptyAnimation.from = root.fillAmount;
            emptyAnimation.start();
        }
    }

    function setFlashlightEnabled(enabled) {
        if (effectiveAction !== ShellSettings.Settings.Flashlight) return;
        if (root.localTorchFallback !== enabled) {
            root.localTorchFallback = enabled;
            if (typeof FlashlightUtil !== "undefined" && FlashlightUtil.torchEnabled !== enabled) {
                FlashlightUtil.toggleTorch();
            }
        }
    }

    function triggerButtonAction() {
        switch (effectiveAction) {
            case ShellSettings.Settings.Flashlight:
                root.localTorchFallback = !root.localTorchFallback;
                if (typeof FlashlightUtil !== "undefined") FlashlightUtil.toggleTorch();
                return;
            case ShellSettings.Settings.Camera:
                root.actionTriggered();
                return;
        }
    }

    Timer {
        id: pressedTimer
        interval: 280
        repeat: false
        onTriggered: {
            haptics.buttonVibrate();
            buttonHeld = true;
            triggerButtonAction();
        }
    }

    PropertyAnimation { id: fillAnimation; target: root; property: "fillAmount"; duration: 280; to: 1.0 }
    PropertyAnimation { id: emptyAnimation; target: root; property: "fillAmount"; duration: 220; to: 0.0 }
}
