import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami
import org.kde.plasma.clock
import org.kde.plasma.components 3.0 as PlasmaComponents
import org.kde.plasma.private.mobileshell as MobileShell
import org.kde.plasma.private.mobileshell.shellsettingsplugin as ShellSettings
import org.kde.plasma.private.mobileshell.state as MobileShellState

Item {
    id: root
    property bool showDropShadow: false
    property color backgroundColor: "transparent"
    property bool showSecondRow: false
    property bool showTime: true

    readonly property real smallerTextPixelSize: Math.round(10 * ShellSettings.Settings.statusBarScaleFactor)
    readonly property real elementSpacing: 7
    property real chargingWatts: 0.0
    property bool briefPluggedIn: false

    readonly property int batteryPercent: Math.max(0, Math.min(100, Math.round(MobileShell.BatteryInfo.percent || 75)))
    readonly property bool isCharging: Boolean(MobileShell.BatteryInfo.pluggedIn) || root.briefPluggedIn

    readonly property string carrierText: {
        var lbl = (MobileShell.SignalStrengthInfo.label || "").trim();
        if (lbl.length === 0 || lbl === "No SIM" || lbl === "SIM Locked") return "PROVIDER";
        return lbl.toUpperCase();
    }

    readonly property bool hasCellular: {
        var lbl = (MobileShell.SignalStrengthInfo.label || "").trim();
        return lbl.length > 0 && lbl !== "No SIM" && lbl !== "SIM Locked";
    }

    function pollBriefTelemetry() {
        var xhr = new XMLHttpRequest();
        xhr.open("GET", "file:///tmp/now_brief.json");
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE && xhr.responseText && xhr.responseText.length > 2) {
                try {
                    var data = JSON.parse(xhr.responseText);
                    if (data.charging !== undefined) root.briefPluggedIn = Boolean(data.charging);
                    if (data.watts !== undefined) root.chargingWatts = Number(data.watts) || 0.0;
                } catch (e) {}
            }
        };
        xhr.send();
    }

    Timer {
        interval: 2500
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: root.pollBriefTelemetry()
    }

    Clock { id: clockSource }
    MobileShellState.PanelSettingsDBusClient { id: panelSettings; screenName: Screen.name }

    MultiEffect {
        anchors.fill: control
        visible: showDropShadow
        source: control
        blurMax: 16
        shadowEnabled: true
        shadowVerticalOffset: 1
        shadowOpacity: 0.55
    }

    Controls.Control {
        id: control
        z: 1
        topPadding: 6
        bottomPadding: 4
        leftPadding: 18 + panelSettings.statusBarLeftPadding
        rightPadding: 18 + panelSettings.statusBarRightPadding
        anchors.fill: parent
        background: Rectangle { color: backgroundColor }

        contentItem: ColumnLayout {
            spacing: 2

            RowLayout {
                id: mainRow
                readonly property real rowHeight: Math.max(24, MobileShell.Constants.defaultTopPanelHeight - 10)
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredHeight: rowHeight
                spacing: 8

                Item {
                    id: leftSlot
                    Layout.alignment: Qt.AlignVCenter
                    implicitHeight: 26
                    implicitWidth: root.isCharging ? chargePill.implicitWidth : (root.showTime ? timeLabel.implicitWidth : carrierLabel.implicitWidth)

                    Behavior on implicitWidth {
                        NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                    }

                    Text {
                        id: timeLabel
                        visible: root.showTime && !root.isCharging
                        anchors.verticalCenter: parent.verticalCenter
                        text: Qt.formatTime(clockSource.dateTime, "h:mm")
                        color: "#FFFFFF"
                        font.family: "Google Sans Flex"
                        font.pixelSize: 19
                        font.weight: Font.DemiBold
                        font.letterSpacing: -0.2
                    }

                    Text {
                        id: carrierLabel
                        visible: !root.showTime && !root.isCharging
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.carrierText
                        color: "#FFFFFF"
                        font.family: "Google Sans Flex"
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.5
                    }

                    Rectangle {
                        id: chargePill
                        visible: root.isCharging
                        anchors.verticalCenter: parent.verticalCenter
                        height: 24
                        radius: 12
                        implicitWidth: chargeRow.implicitWidth + 18
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "#129E5B" }
                            GradientStop { position: 1.0; color: "#0B6E41" }
                        }
                        border.width: 1
                        border.color: Qt.rgba(0.65, 1.0, 0.82, 0.42)

                        RowLayout {
                            id: chargeRow
                            anchors.centerIn: parent
                            spacing: 4

                            Text {
                                text: "⚡"
                                color: "#D4FFEA"
                                font.pixelSize: 12
                                font.weight: Font.Bold
                            }

                            Text {
                                text: root.chargingWatts > 0.5
                                    ? (root.batteryPercent + "% · " + Math.round(root.chargingWatts) + "W")
                                    : (root.batteryPercent + "%")
                                color: "#FFFFFF"
                                font.family: "Google Sans Flex"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }
                    Item {
                        width: 26
                        height: 13
                        Layout.alignment: Qt.AlignVCenter
                        readonly property real chargeRatio: Math.max(0.08, Math.min(1.0, root.batteryPercent / 100.0))

                        Rectangle {
                            x: 0
                            y: 0.5
                            width: 23
                            height: 12
                            radius: 3.5
                            color: Qt.rgba(1, 1, 1, 0.24)
                            border.width: 1.5
                            border.color: "#FFFFFF"
                            clip: true

                            Rectangle {
                                x: 0
                                y: 0
                                width: Math.round(23 * parent.parent.chargeRatio)
                                height: 12
                                radius: 3
                                color: root.isCharging ? "#34D399" : "#FFFFFF"
                            }

                            Canvas {
                                visible: root.isCharging
                                anchors.centerIn: parent
                                width: 8
                                height: 10
                                onPaint: {
                                    var ctx = getContext("2d");
                                    ctx.reset();
                                    ctx.fillStyle = "#062E1B";
                                    ctx.beginPath();
                                    ctx.moveTo(4.8, 0.5);
                                    ctx.lineTo(1.2, 5.4);
                                    ctx.lineTo(3.9, 5.4);
                                    ctx.lineTo(3.2, 9.5);
                                    ctx.lineTo(6.8, 4.6);
                                    ctx.lineTo(4.1, 4.6);
                                    ctx.closePath();
                                    ctx.fill();
                                }
                            }
                        }

                        Rectangle {
                            x: 24
                            y: 4.5
                            width: 1.8
                            height: 4
                            radius: 0.9
                            color: "#FFFFFF"
                        }
                    }
                }
            }

            RowLayout {
                spacing: 0
                visible: root.showSecondRow
                Layout.fillWidth: true
                PlasmaComponents.Label {
                    text: clockSource.dateTime.toLocaleDateString(Qt.locale(), Locale.LongFormat)
                    color: Qt.rgba(1, 1, 1, 0.72)
                    font.family: "Google Sans Flex"
                    font.pixelSize: root.smallerTextPixelSize
                }
                Item { Layout.fillWidth: true }
                PlasmaComponents.Label {
                    visible: root.showTime
                    text: root.carrierText
                    color: Qt.rgba(1, 1, 1, 0.72)
                    font.family: "Google Sans Flex"
                    font.pixelSize: root.smallerTextPixelSize
                    horizontalAlignment: Qt.AlignRight
                }
            }
        }
    }

