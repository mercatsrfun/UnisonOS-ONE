import QtQuick

Item {
    id: root
    property bool isUnlocked: false
    property real zoomScale: isUnlocked ? 1.0 : 1.035

    Behavior on zoomScale {
        NumberAnimation { duration: 480; easing.type: Easing.OutCubic }
    }

    Image {
        id: wpImg
        anchors.fill: parent
        source: "file:///usr/share/wallpapers/unison-custom.jpg"
        fillMode: Image.PreserveAspectCrop
        smooth: true
        mipmap: true
        cache: false
        scale: root.zoomScale
        transformOrigin: Item.Center
    }
}
