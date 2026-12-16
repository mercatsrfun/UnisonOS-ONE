import QtQuick

ShaderEffect {
    id: root
    property var bgSource: null
    property real progress: 0.0
    property real cornerRadius: Math.min(width, height) * 0.5
    property real darkMode: 0.0
    property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
    property vector2d screenSize: bgSource
        ? Qt.vector2d(Math.max(1, bgSource.width), Math.max(1, bgSource.height))
        : Qt.vector2d(393, 852)
    property vector4d bgRect: Qt.vector4d(0, 0, Math.max(1, width), Math.max(1, height))

    function syncBgRect() {
        if (!bgSource) return;
        var pt = root.mapToItem(bgSource, 0, 0);
        bgRect = Qt.vector4d(pt.x, pt.y, Math.max(1, width), Math.max(1, height));
    }

    onBgSourceChanged: syncBgRect()
    onXChanged: syncBgRect()
    onYChanged: syncBgRect()
    onWidthChanged: syncBgRect()
    onHeightChanged: syncBgRect()
    Component.onCompleted: Qt.callLater(syncBgRect)

    Timer {
        interval: 250
        running: root.visible && root.bgSource !== null
        repeat: true
        onTriggered: root.syncBgRect()
    }

    fragmentShader: Qt.resolvedUrl("lumen_glass.frag.qsb")
}
