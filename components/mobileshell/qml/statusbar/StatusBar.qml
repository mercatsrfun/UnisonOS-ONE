import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents
import org.kde.plasma.private.mobileshell as MobileShell
import org.kde.plasma.private.mobileshell.shellsettingsplugin as ShellSettings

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
    property bool wifiTxActive: true
    property bool wifiRxActive: false

    readonly property int batteryPercent: Math.max(0, Math.min(100, Math.round(MobileShell.BatteryInfo.percent || 70)))
    readonly property bool isCharging: Boolean(MobileShell.BatteryInfo.pluggedIn) || root.briefPluggedIn

    readonly property string carrierText: {
        var lbl = (MobileShell.SignalStrengthInfo.label || "").trim();
        if (lbl.length === 0 || lbl === "No SIM" || lbl === "SIM Locked") return "MY.T";
        return lbl.toUpperCase();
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

    QtObject {
        id: clockSource
        property var dateTime: new Date()
        property Timer _t: Timer {
            interval: 1000
            running: true
            repeat: true
            onTriggered: clockSource.dateTime = new Date()
        }
    }
    QtObject { id: panelSettings; property real statusBarLeftPadding: 0; property real statusBarRightPadding: 0 }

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
                    implicitHeight: 24
                    implicitWidth: root.isCharging ? chargePill.implicitWidth : carrierLabel.implicitWidth

                    Behavior on implicitWidth {
                        NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                    }

                    Text {
                        id: carrierLabel
                        visible: !root.isCharging
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.carrierText
                        color: "#FFFFFF"
                        font.family: "Plus Jakarta Sans"
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.4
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
                                font.family: "Plus Jakarta Sans"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }
                RowLayout {
                    id: indicators
                    Layout.alignment: Qt.AlignVCenter
                    spacing: root.elementSpacing

                    Canvas {
                        id: wifi6Canvas
                        width: 28
                        height: 22
                        Layout.alignment: Qt.AlignVCenter
                        property bool tx: root.wifiTxActive
                        property bool rx: root.wifiRxActive
                        onTxChanged: requestPaint()
                        onRxChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d");
                            ctx.reset();
                            ctx.fillStyle = "#FFFFFF";
                            ctx.strokeStyle = "#FFFFFF";
                            ctx.font = "700 9px 'Plus Jakarta Sans', sans-serif";
                            ctx.textBaseline = "top";
                            ctx.fillText("6", 0.5, 1.5);

                            var cx = 13.5, cy = 18.0;
                            ctx.lineCap = "round";
                            ctx.lineWidth = 2.1;

                            ctx.beginPath();
                            ctx.arc(cx, cy, 13.2, -Math.PI * 0.72, -Math.PI * 0.25);
                            ctx.stroke();

                            ctx.beginPath();
                            ctx.arc(cx, cy, 9.0, -Math.PI * 0.74, -Math.PI * 0.26);
                            ctx.stroke();

                            ctx.beginPath();
                            ctx.arc(cx, cy, 4.8, -Math.PI * 0.76, -Math.PI * 0.24);
                            ctx.stroke();

                            ctx.beginPath();
                            ctx.moveTo(cx, cy - 1.3);
                            ctx.lineTo(cx + 1.3, cy);
                            ctx.lineTo(cx, cy + 1.3);
                            ctx.lineTo(cx - 1.3, cy);
                            ctx.closePath();
                            ctx.fill();

                            ctx.fillStyle = tx ? "#FFFFFF" : "rgba(255,255,255,0.45)";
                            ctx.beginPath();
                            ctx.moveTo(23.5, 11.8);
                            ctx.lineTo(26.5, 14.8);
                            ctx.lineTo(20.5, 14.8);
                            ctx.closePath();
                            ctx.fill();

                            ctx.fillStyle = rx ? "#FFFFFF" : "rgba(255,255,255,0.45)";
                            ctx.beginPath();
                            ctx.moveTo(23.5, 19.6);
                            ctx.lineTo(26.5, 16.6);
                            ctx.lineTo(20.5, 16.6);
                            ctx.closePath();
                            ctx.fill();
                        }
                    }

                    Canvas {
                        id: cell5gCanvas
                        width: 26
                        height: 22
                        Layout.alignment: Qt.AlignVCenter
                        onPaint: {
                            var ctx = getContext("2d");
                            ctx.reset();
                            ctx.fillStyle = "#FFFFFF";
                            ctx.font = "700 9px 'Plus Jakarta Sans', sans-serif";
                            ctx.textBaseline = "top";
                            ctx.fillText("5G", 0.5, 1.5);

                            var bars = [4.0, 6.0, 9.0, 12.0, 17.0];
                            for (var i = 0; i < bars.length; i++) {
                                var bx = 2.0 + i * 5.0;
                                var bh = bars[i];
                                var by = 19.8 - bh;
                                ctx.beginPath();
                                ctx.roundedRect(bx, by, 2.7, bh, 1.35, 1.35);
                                ctx.fill();
                            }
                        }
                    }
                    Canvas {
                        id: batteryPillCanvas
                        width: 36
                        height: 22
                        Layout.alignment: Qt.AlignVCenter
                        property int pct: root.batteryPercent
                        property bool charging: root.isCharging
                        onPctChanged: requestPaint()
                        onChargingChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d");
                            ctx.reset();

                            var grad = ctx.createLinearGradient(0, 3, 32, 20);
                            if (charging) {
                                grad.addColorStop(0.0, "#34D399");
                                grad.addColorStop(1.0, "#10B981");
                            } else {
                                grad.addColorStop(0.0, "rgba(255, 255, 255, 1.0)");
                                grad.addColorStop(1.0, "rgba(255, 255, 255, 0.72)");
                            }

                            ctx.fillStyle = grad;
                            ctx.beginPath();
                            ctx.roundedRect(0.5, 3.2, 31.0, 16.2, 5.2, 5.2);
                            ctx.fill();

                            ctx.beginPath();
                            ctx.moveTo(32.5, 8.2);
                            ctx.lineTo(33.8, 8.2);
                            ctx.quadraticCurveTo(35.0, 8.2, 35.0, 9.4);
                            ctx.lineTo(35.0, 13.2);
                            ctx.quadraticCurveTo(35.0, 14.4, 33.8, 14.4);
                            ctx.lineTo(32.5, 14.4);
                            ctx.closePath();
                            ctx.fill();

                            ctx.globalCompositeOperation = "destination-out";
                            ctx.fillStyle = "#000000";
                            ctx.font = "800 11px 'Plus Jakarta Sans', sans-serif";
                            ctx.textAlign = "center";
                            ctx.textBaseline = "middle";
                            ctx.fillText(String(pct), 16.0, 11.6);
                            ctx.globalCompositeOperation = "source-over";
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
                    font.family: "Plus Jakarta Sans"
                    font.pixelSize: root.smallerTextPixelSize
                }
                Item { Layout.fillWidth: true }
                PlasmaComponents.Label {
                    visible: root.showTime
                    text: root.carrierText
                    color: Qt.rgba(1, 1, 1, 0.72)
                    font.family: "Plus Jakarta Sans"
                    font.pixelSize: root.smallerTextPixelSize
                    horizontalAlignment: Qt.AlignRight
                }
            }
        }
    }
}
