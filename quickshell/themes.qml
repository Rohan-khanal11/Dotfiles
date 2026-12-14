import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "./theme"

ShellRoot {
    id: root
    readonly property int n: Theme.order.length

    property int target: 0
    property real pos: target
    property bool ready: false
    property bool moved: false
    property bool applying: false
    property real out: 0          // 0 -> 1 while applying: cards spread out from the middle
    Behavior on out { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    readonly property int cur: n > 0 ? ((target % n) + n) % n : 0
    readonly property string curKey: Theme.order[cur]

    Behavior on pos {
        enabled: root.ready
        SpringAnimation { spring: 2.6; damping: 0.28; mass: 0.8; epsilon: 0.004 }
    }

    function sync() {
        ready = false
        target = Math.max(0, Theme.order.indexOf(Theme.saved))
        ready = true
    }
    Component.onCompleted: sync()
    Connections {
        target: Theme
        function onSavedChanged() { if (!root.moved) root.sync() }
    }

    function wallOf(key) {
        const w = Theme.wallpapers[key] || ""
        return w ? "file://" + w.replace(/^~/, Quickshell.env("HOME")) : ""
    }

    // browsing previews live; Enter keeps it, Esc puts the old one back
    function go(d) {
        if (applying) return
        moved = true
        target += d
        Theme.name = curKey
    }
    function commit() {
        if (applying) return
        applying = true
        Theme.apply(curKey)
        out = 1
        quitTimer.start()
    }
    function close() {
        if (applying) return
        Theme.name = Theme.saved
        Qt.quit()
    }
    Timer { id: quitTimer; interval: 230; onTriggered: Qt.quit() }

    component Card: Item {
        id: cd
        property string key
        property real d: 0
        readonly property var pal: Theme.palettes[key]
        readonly property bool isCur: Math.abs(d) < 0.5
        readonly property real far: Math.min(Math.abs(d), 2)
        readonly property string wall: root.wallOf(key)
        signal clicked()

        width: 150; height: 200
        readonly property real out: root.out
        scale: isCur ? 1.2 + 0.45 * out : (1.2 - 0.3 * far) * (1 - 0.25 * out)
        opacity: isCur ? 1 - Math.max(0, out - 0.35) / 0.65
                       : Math.max(0, 1 - 0.35 * Math.abs(d)) * (1 - out)
        visible: opacity > 0
        z: 10 - Math.abs(d)

        Rectangle {
            anchors.centerIn: parent
            width: parent.width + 18
            height: parent.height + 18
            radius: 22
            color: cd.pal.accent
            opacity: cd.isCur ? 0.28 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: cd.pal.base
        }

        // wallpaper (only loaded for the cards that are on screen)
        Image {
            id: img
            anchors.fill: parent
            source: Math.abs(cd.d) < 2.6 ? cd.wall : ""
            sourceSize.height: 450
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
            layer.enabled: true
        }
        Rectangle {
            id: mask
            anchors.fill: parent
            radius: 12
            visible: false
            layer.enabled: true
        }
        MultiEffect {
            anchors.fill: parent
            source: img
            maskEnabled: true
            maskSource: mask
            visible: img.status === Image.Ready
        }

        // mini desktop in this theme's colours
        Rectangle {
            x: 6; y: 6
            width: parent.width - 12; height: 16
            radius: 5
            color: Qt.alpha(cd.pal.base, 0.72)
            border.width: 1
            border.color: Qt.alpha(cd.pal.accent, 0.35)
            Row {
                anchors.verticalCenter: parent.verticalCenter
                x: 6
                spacing: 4
                Rectangle { width: 5; height: 5; radius: 2.5; color: cd.pal.accent }
                Rectangle { width: 5; height: 5; radius: 2.5; color: cd.pal.accent2 }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: "transparent"
            border.width: cd.isCur ? 2 : 1
            border.color: cd.isCur ? cd.pal.accent : Qt.alpha(cd.pal.accent, 0.4)
        }

        MouseArea {
            anchors.fill: parent
            onClicked: cd.clicked()
        }
    }

    PanelWindow {
        id: win
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qsthemes"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        implicitWidth: col.implicitWidth + 44
        implicitHeight: col.implicitHeight + 44

        HyprlandFocusGrab { windows: [win]; active: true; onCleared: root.close() }

        Item {
            anchors.fill: parent
            focus: true
            opacity: 0
            scale: 0.96
            Component.onCompleted: { opacity = 1; scale = 1 }
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            Keys.onPressed: e => {
                switch (e.key) {
                case Qt.Key_Escape: root.close(); break
                case Qt.Key_Left: case Qt.Key_H: case Qt.Key_Backtab: root.go(-1); break
                case Qt.Key_Right: case Qt.Key_L: case Qt.Key_Tab: root.go(1); break
                case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: root.commit(); break
                }
            }

            WheelHandler {
                onWheel: e => root.go((e.angleDelta.y < 0 || e.angleDelta.x < 0) ? 1 : -1)
            }

            Column {
                id: col
                anchors.centerIn: parent
                spacing: 12

                Item {
                    id: stage
                    width: 840
                    height: 300

                    Repeater {
                        model: Theme.order
                        Card {
                            required property int index
                            required property string modelData
                            key: modelData
                            d: {
                                const x = (((index - root.pos) % root.n) + root.n) % root.n
                                return x > root.n / 2 ? x - root.n : x
                            }
                            x: stage.width / 2 + d * 164 * (1 + 1.5 * root.out) - width / 2
                            y: stage.height / 2 - height / 2
                            onClicked: Math.abs(Math.round(d)) === 0 ? root.commit() : root.go(Math.round(d))
                        }
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10
                    opacity: 1 - root.out
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.curKey
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: 15
                        font.bold: true
                    }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 5
                        Repeater {
                            model: [Theme.palettes[root.curKey].accent, Theme.palettes[root.curKey].accent2, Theme.palettes[root.curKey].muted]
                            Rectangle { required property var modelData; width: 8; height: 8; radius: 4; color: modelData }
                        }
                    }
                }
            }
        }
    }
}
