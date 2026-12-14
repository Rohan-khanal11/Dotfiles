import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import "./theme"

ShellRoot {
    id: root
    property bool open: false
    property bool isOsd: false

    Component.onCompleted: {
        flashAfterRead = Quickshell.env("LEVELS_OSD") === "1"
        brightRead.running = true
    }

    onOpenChanged: {
        if (!open) isOsd = false
        else if (!brightRead.running) brightRead.running = true
    }

    function flash() {
        if (!open) { isOsd = true; open = true }
        if (isOsd) hideTimer.restart()
    }
    Timer {
        id: hideTimer
        interval: 1800
        onTriggered: if (root.isOsd) root.open = false
    }

    // ---- brightness (brightnessctl) ----
    property real brightness: 0
    property bool hasBacklight: false
    property double brightSetAt: 0
    property real brightPending: -1
    property bool flashAfterRead: false

    // re-read the real value, then show the OSD (keys change brightness outside qs)
    function refresh() {
        flashAfterRead = true
        readDelay.restart()
    }
    // give the keybind's own brightnessctl a moment to land before reading
    Timer {
        id: readDelay
        interval: 50
        onTriggered: if (!brightRead.running) brightRead.running = true
    }

    // ignore the initial PipeWire volume/mute settling at startup
    property bool armed: false
    Timer { interval: 1500; running: true; onTriggered: root.armed = true }

    // any manual interaction turns the OSD into the full panel
    function interact() {
        isOsd = false
        hideTimer.stop()
    }

    function setBrightness(v) {
        v = Math.max(0.01, Math.min(1, v))
        brightness = v
        brightSetAt = Date.now()
        brightPending = v
        if (!brightApply.running) brightApply.start()
    }
    Timer {
        id: brightApply
        interval: 60
        onTriggered: {
            if (root.brightPending < 0) return
            Quickshell.execDetached(["brightnessctl", "-q", "-e4", "-n2", "-c", "backlight", "set", Math.round(root.brightPending * 100) + "%"])
            root.brightPending = -1
        }
    }
    Process {
        id: brightRead
        command: ["brightnessctl", "-m", "-e4", "-c", "backlight"]
        onExited: if (root.flashAfterRead) { root.flashAfterRead = false; root.flash() }
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",")
                root.hasBacklight = f.length >= 5
                if (root.hasBacklight && Date.now() - root.brightSetAt > 1000) root.brightness = parseInt(f[3]) / 100
                if (root.flashAfterRead) { root.flashAfterRead = false; root.flash() }
            }
        }
    }
    Timer {
        interval: 1000
        running: root.open && !root.isOsd
        repeat: true
        onTriggered: if (!brightRead.running) brightRead.running = true
    }

    // ---- volume (Pipewire default sink) ----
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var aud: sink ? sink.audio : null
    readonly property real vol: aud ? aud.volume : 0
    readonly property bool muted: aud ? aud.muted : false
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }

    Connections {
        target: root.aud
        function onVolumeChanged() { if (root.armed) root.flash() }
        function onMutedChanged() { if (root.armed) root.flash() }
    }

    function volIcon() {
        const p = Math.round(vol * 100)
        return muted ? "󰖁" : p < 33 ? "󰕿" : p < 66 ? "󰖀" : "󰕾"
    }
    function brightIcon() { return brightness < 0.34 ? "󰃞" : brightness < 0.67 ? "󰃟" : "󰃠" }

    IpcHandler {
        target: "levels"
        function toggle(): void { root.open = !root.open }
        function show(): void { root.open = true }
        function hide(): void { root.open = false }
        function flash(): void { root.refresh() }
    }

    // ---- components ----
    component Ruler: Item {
        id: r
        property real value: 0
        property bool dim: false
        readonly property int ticks: 26
        signal moved(real v)

        implicitWidth: 170
        implicitHeight: 30

        readonly property real v: Math.max(0, Math.min(1, value))
        property real shown: v
        Behavior on shown { enabled: !ma.pressed; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        readonly property int cur: Math.round(shown * (ticks - 1))

        function emit(x) { moved(Math.max(0, Math.min(1, x))) }
        function at(x) { return (x - 2) / (width - 4) }

        Repeater {
            model: r.ticks
            Rectangle {
                required property int index
                readonly property bool isCur: index === r.cur
                x: index * (r.width - 4) / (r.ticks - 1)
                width: isCur ? 4 : 3
                height: isCur ? 30 : index % 5 === 0 ? 18 : 12
                radius: 2
                anchors.verticalCenter: parent.verticalCenter
                color: index > r.cur ? Theme.track : r.dim ? Theme.muted : Theme.accent
                Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
        }

        MouseArea {
            id: ma
            anchors.fill: parent
            onPressed: m => r.emit(r.at(m.x))
            onPositionChanged: m => { if (pressed) r.emit(r.at(m.x)) }
            onWheel: w => r.emit(r.v + (w.angleDelta.y > 0 ? 0.05 : -0.05))
        }
    }

    component Lane: Row {
        id: ln
        property real value: 0
        property string icon: ""
        property bool dim: false
        signal moved(real v)
        signal iconClicked()
        spacing: 12

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 32; height: 32; radius: 16
            color: ima.containsMouse ? Theme.btnHover : Theme.fade(Theme.btnHover)
            Behavior on color { ColorAnimation { duration: 140 } }
            Text {
                anchors.centerIn: parent
                text: ln.icon
                color: ln.dim ? Theme.muted : Theme.text
                font.family: Theme.font
                font.pixelSize: 16
            }
            MouseArea {
                id: ima
                anchors.fill: parent
                hoverEnabled: true
                onClicked: ln.iconClicked()
            }
        }

        Ruler {
            anchors.verticalCenter: parent.verticalCenter
            value: ln.value
            dim: ln.dim
            onMoved: v => ln.moved(v)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            horizontalAlignment: Text.AlignRight
            text: Math.round(ln.value * 100) + "%"
            color: Theme.muted
            font.family: Theme.font
            font.pixelSize: 11
        }
    }

    // ---- window ----
    PanelWindow {
        id: win
        property real p: root.open ? 1 : 0
        Behavior on p { NumberAnimation { duration: root.open ? 220 : 140; easing.type: root.open ? Easing.OutCubic : Easing.InCubic } }

        visible: root.open || p > 0
        anchors.bottom: true
        margins.bottom: 48
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "qslevels"
        WlrLayershell.keyboardFocus: root.isOsd ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
        color: "transparent"
        implicitWidth: col.implicitWidth + 44
        implicitHeight: col.implicitHeight + 36

        HyprlandFocusGrab { windows: [win]; active: root.open && !root.isOsd; onCleared: root.open = false }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.open = false
            opacity: win.p
            transform: Translate { y: (1 - win.p) * 14 }

            Rectangle {
                anchors.fill: parent
                radius: 18
                color: Theme.drawer
                border.color: Theme.borderHover
                border.width: 1
            }

            Column {
                id: col
                anchors.centerIn: parent
                spacing: 16

                Lane {
                    visible: root.hasBacklight
                    value: root.brightness
                    icon: root.brightIcon()
                    onMoved: v => { root.interact(); root.setBrightness(v) }
                }

                Lane {
                    value: root.vol
                    dim: root.muted
                    icon: root.volIcon()
                    onMoved: v => { root.interact(); if (root.aud) { root.aud.muted = false; root.aud.volume = v } }
                    onIconClicked: { root.interact(); if (root.aud) root.aud.muted = !root.aud.muted }
                }
            }
        }
    }
}
