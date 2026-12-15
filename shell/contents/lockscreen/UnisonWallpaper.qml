import QtQuick

Item {
    id: root
    property bool isUnlocked: false
    property real unlockT: isUnlocked ? 1.0 : 0.0
    property int presetIndex: 0

    readonly property var presets: [
        {
            bgTop: "#091836",
            bgBottom: "#061024",
            lobe1A: "#1A6DFF",
            lobe1B: "#00C2FF",
            lobe2A: "#4B3CFF",
            lobe2B: "#1994FF",
            hue: 0.58
        },
        {
            bgTop: "#1E1035",
            bgBottom: "#0D071A",
            lobe1A: "#FF5E3A",
            lobe1B: "#FF2A68",
            lobe2A: "#7B2CBF",
            lobe2B: "#3A86FF",
            hue: 0.92
        },
        {
            bgTop: "#072227",
            bgBottom: "#041317",
            lobe1A: "#10B981",
            lobe1B: "#06B6D4",
            lobe2A: "#2563EB",
            lobe2B: "#34D399",
            hue: 0.44
        }
    ]

    readonly property var activePreset: presets[Math.max(0, Math.min(presets.length - 1, presetIndex))]

    Behavior on unlockT {
        SpringAnimation {
            spring: 2.8
            damping: 0.42
            epsilon: 0.001
        }
    }

    ShaderEffect {
        id: wallpaperShader
        anchors.fill: parent
        property real unlockT: root.unlockT
        property real aspect: width / Math.max(1.0, height)
        property real accentHue: root.activePreset.hue
        property color bgTop: root.activePreset.bgTop
        property color bgBottom: root.activePreset.bgBottom
        property color lobe1ColA: root.activePreset.lobe1A
        property color lobe1ColB: root.activePreset.lobe1B
        property color lobe2ColA: root.activePreset.lobe2A
        property color lobe2ColB: root.activePreset.lobe2B
        fragmentShader: Qt.resolvedUrl("unison_wallpaper.frag.qsb")
    }
}
