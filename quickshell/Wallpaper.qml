import QtQuick
import QtQuick.Effects
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "./theme"

Scope {
    id: root
    property string dir: Quickshell.env("HOME") + "/.config/hypr/images"
    property string current: ""
    property bool open: true
    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/wallpaper-picker"

    // cached, pre-scaled copies: tiny jpg per card, <=1440p jpg for the preview
    function thumbOf(path, size) { return cacheDir + "/t/" + path.split("/").pop() + "." + size + ".jpg" }
    function prevOf(path, size)  { return cacheDir + "/p/" + path.split("/").pop() + "." + size + ".jpg" }

    // builds missing thumbnails in the background (parallel, low priority); instant when nothing is missing
    function buildCache() {
        Quickshell.execDetached(["sh", "-c", `
            d="$1"; c="$2"
            mkdir -p "$c/t" "$c/p"
            command -v ffmpeg >/dev/null || exit 0
            export c
            body=$(cat <<'EOS'
            f="$1"; n=$(basename "$f"); s=$(stat -c %s "$f") || exit 0
            t="$c/t/$n.$s.jpg"; p="$c/p/$n.$s.jpg"
            [ -f "$t" ] || { nice -n 10 ffmpeg -v error -nostdin -y -i "$f" -vf "scale=-2:300" -frames:v 1 -q:v 3 "$t.part.jpg" && mv "$t.part.jpg" "$t"; }
            [ -f "$p" ] || { nice -n 10 ffmpeg -v error -nostdin -y -i "$f" -vf "scale=-2:'min(1440,ih)'" -frames:v 1 -q:v 2 "$p.part.jpg" && mv "$p.part.jpg" "$p"; }
EOS
            )
            find "$d" -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \\) -print0 \\
                | xargs -0 -n 1 -P 4 sh -c "$body" sh
        `, "sh", root.dir, root.cacheDir])
    }

    // image that prefers the cached copy and silently falls back to the original
    component Pic: Image {
        id: pic
        property string orig: ""
        property string cached: ""
        property bool failed: false
        onOrigChanged: failed = false
        onCachedChanged: failed = false
        source: {
            const f = (failed || !cached) ? orig : cached
            return f ? "file://" + f : ""
        }
        onStatusChanged: if (status === Image.Error && cached && !failed) failed = true
    }
    onOpenChanged: if (!open) Qt.quit()

    function apply(path) {
        if (!path) return
        root.current = path
        const names = Quickshell.screens.map(s => s.name)
        Quickshell.execDetached(["sh", "-c", `
            p="$1"; shift
            for m in "$@"; do hyprctl hyprpaper wallpaper "$m,$p,cover"; done
            f="$HOME/.config/hypr/hyprpaper.conf"
            [ -f "$f" ] && [ ! -f "$f.bak" ] && cp "$f" "$f.bak"
            tmp=$(mktemp)
            if [ -f "$f" ]; then
                awk '
                    /^[[:space:]]*wallpaper[[:space:]]*[{]/ { skip=1 }
                    skip { if ($0 ~ /[}]/) skip=0; next }
                    /^[[:space:]]*(preload|wallpaper)[[:space:]]*=/ { next }
                    { print }
                ' "$f" > "$tmp"
            fi
            printf '%s\n' 'wallpaper {' '    monitor =' "    path = $p" '    fit_mode = cover' '}' >> "$tmp"
            mkdir -p "$(dirname "$f")"
            cat "$tmp" > "$f"
            rm -f "$tmp"
        `, "sh", path].concat(names))
        root.open = false
    }

    FileView {
        id: cfg
        path: Quickshell.env("HOME") + "/.config/hypr/hyprpaper.conf"
        blockLoading: true
    }
    Component.onCompleted: {
        root.buildCache()
        try {
            const m = cfg.text().match(/^\s*path\s*=\s*(.+?)\s*$/m)
            if (m) root.current = m[1].replace(/^~/, Quickshell.env("HOME"))
        } catch (e) {}
    }

    function remove(path) {
        if (!path) return
        Quickshell.execDetached(["sh", "-c",
            'gio trash -- "$1" 2>/dev/null || rm -- "$1"', "sh", path])
    }

    component RoundImage: Item {
        id: ri
        property string source: ""
        property string thumb: ""
        property int px: 300
        property real corner: 14

        Pic {
            id: im
            anchors.fill: parent
            orig: ri.source
            cached: ri.thumb
            sourceSize.height: ri.px
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            visible: false
            layer.enabled: true
        }
        Rectangle {
            id: mask
            anchors.fill: parent
            radius: ri.corner
            visible: false
            layer.enabled: true
        }
        MultiEffect {
            anchors.fill: parent
            source: im
            maskEnabled: true
            maskSource: mask
        }
    }

    LazyLoader {
        active: root.open

        PanelWindow {
            anchors { top: true; bottom: true; left: true; right: true }
            color: "black"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            ListModel { id: paths }

            FolderListModel {
                id: folderModel
                folder: "file://" + root.dir
                nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.gif"]
                caseSensitive: false
                showDirs: false

                property bool loaded: false

                onStatusChanged: {
                    if (status !== FolderListModel.Ready || loaded) return
                    loaded = true
                    let idx = 0
                    for (let i = 0; i < count; i++) {
                        const p = get(i, "filePath")
                        const sz = get(i, "fileSize")
                        paths.append({ filePath: p, thumb: root.thumbOf(p, sz), prev: root.prevOf(p, sz) })
                        if (p === root.current) idx = i
                    }
                    ring.ready = false
                    ring.target = idx
                    ring.ready = true
                    folder = ""
                }
            }

            Item {
                id: scene
                anchors.fill: parent
                focus: true
                Component.onCompleted: forceActiveFocus()

                readonly property int pxH: Math.round(height)
                property bool warm: false
                Timer { interval: 700; running: true; onTriggered: scene.warm = true }
                readonly property bool over: ghost.visible &&
                    ghost.y + ghost.height / 2 < scene.height - 460

                Keys.onPressed: (e) => {
                    const k = e.key
                    if (k === Qt.Key_Tab || k === Qt.Key_Right || e.text === "l") ring.target++
                    else if (k === Qt.Key_Backtab || k === Qt.Key_Left || e.text === "h") ring.target--
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)
                        root.apply(ring.curPath)
                    else if (k === Qt.Key_Escape || e.text === "q") root.open = false
                    else if (e.text === "d") {
                        const p = ring.curPath
                        if (p) {
                            root.remove(p)
                            paths.remove(ring.cur)
                        }
                    }
                    else return
                    e.accepted = true
                }

                WheelHandler {
                    onWheel: (e) => {
                        if (e.angleDelta.y < 0 || e.angleDelta.x < 0) ring.target++
                        else ring.target--
                    }
                }

                // instant placeholder: same key as the card thumbnail, so it comes straight from cache
                Pic {
                    anchors.fill: parent
                    orig: ring.curPath
                    cached: ring.curThumb
                    sourceSize.height: 300
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    opacity: scene.over ? 1 : 0.92
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                }

                // preload neighbours so stepping through is instant
                Repeater {
                    model: [-1, 1, 2]
                    delegate: Pic {
                        required property int modelData
                        readonly property var row: {
                            if (ring.n < 1) return null
                            const i = (((ring.cur + modelData) % ring.n) + ring.n) % ring.n
                            return paths.get(i)
                        }
                        readonly property bool ok: scene.warm && row !== null && !/\.gif$/i.test(row.filePath)
                        orig: ok ? row.filePath : ""
                        cached: ok ? row.prev : ""
                        visible: false
                        asynchronous: true
                        cache: true
                        sourceSize.height: scene.pxH
                    }
                }

                // live full-screen preview (static images)
                Pic {
                    id: prevImg
                    readonly property bool gif: /\.gif$/i.test(ring.curPath)
                    anchors.fill: parent
                    orig: gif ? "" : ring.curPath
                    cached: gif ? "" : ring.curPrev
                    sourceSize.height: scene.pxH
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    visible: !gif
                    opacity: scene.over ? 1 : 0.92
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                }

                Connections {
                    target: prevImg
                    function onStatusChanged() { if (prevImg.status === Image.Ready) scene.warm = true }
                }

                // live full-screen preview (animated gifs)
                AnimatedImage {
                    readonly property bool gif: /\.gif$/i.test(ring.curPath)
                    anchors.fill: parent
                    source: gif ? "file://" + ring.curPath : ""
                    fillMode: Image.PreserveAspectCrop
                    cache: false
                    playing: visible
                    visible: gif
                    opacity: scene.over ? 1 : 0.92
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (m) => {
                        if (m.button === Qt.RightButton) root.open = false
                        else root.apply(ring.curPath)
                    }
                }

                // bottom fade so the wheel stays readable
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 460
                    opacity: scene.over ? 0.3 : 1
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 1.0; color: "#e6000000" }
                    }
                }

                // the wheel: center sits far below the screen edge
                Item {
                    id: ring
                    x: scene.width / 2
                    y: scene.height + rad - 200
                    width: 0
                    height: 0

                    readonly property real rad: Math.max(700, scene.width * 0.5)
                    readonly property real step: 150 / rad
                    readonly property int n: paths.count

                    property bool ready: false
                    property int target: 0
                    property real pos: target
                    Behavior on pos {
                        enabled: ring.ready
                        SpringAnimation { spring: 2.6; damping: 0.22; mass: 0.8; epsilon: 0.004 }
                    }

                    readonly property int cur: n > 0 ? ((target % n) + n) % n : 0
                    readonly property string curPath: n > 0 ? paths.get(cur).filePath : ""
                    readonly property string curThumb: n > 0 ? paths.get(cur).thumb : ""
                    readonly property string curPrev: n > 0 ? paths.get(cur).prev : ""

                    Repeater {
                        model: paths

                        delegate: Item {
                            id: t
                            required property int index
                            required property string filePath
                            required property string thumb

                            readonly property int n: ring.n
                            readonly property real d: {
                                const x = (((index - ring.pos) % n) + n) % n
                                return x > n / 2 ? x - n : x
                            }
                            readonly property real a: d * ring.step
                            readonly property bool cur: index === ring.cur
                            readonly property real near: Math.max(0, 1 - Math.abs(d))
                            readonly property real rr: ring.rad + 40 * near
                            property bool wasCur: false
                            readonly property bool wanted: Math.abs(d) < (scene.warm ? 8 : 1.5)
                            property bool seen: false
                            onWantedChanged: if (wanted) seen = true
                            Component.onCompleted: if (wanted) seen = true

                            width: 130
                            height: 180
                            x: rr * Math.sin(a) - width / 2
                            y: -rr * Math.cos(a) - height / 2
                            rotation: a * 180 / Math.PI
                            scale: 0.8 + 0.5 * near
                            z: 10 - Math.abs(d)
                            opacity: Math.max(0, Math.min(1, 5.5 - Math.abs(d)))
                            visible: opacity > 0

                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width + 20
                                height: parent.height + 20
                                radius: 22
                                color: Theme.accent
                                opacity: t.cur ? 0.35 : 0
                                Behavior on opacity { NumberAnimation { duration: 200 } }
                            }

                            RoundImage {
                                anchors.fill: parent
                                source: t.seen ? t.filePath : ""
                                thumb: t.seen ? t.thumb : ""
                                px: 300
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: 14
                                color: "transparent"
                                border.width: t.cur ? 3 : 1
                                border.color: t.cur ? Theme.accent : Theme.borderHover
                            }

                            MouseArea {
                                anchors.fill: parent
                                drag.target: ghost
                                drag.threshold: 6
                                drag.onActiveChanged: ghost.visible = drag.active

                                onPressed: (m) => {
                                    t.wasCur = t.cur
                                    ring.target += Math.round(t.d)
                                    const p = mapToItem(scene, m.x, m.y)
                                    ghost.source = t.filePath
                                    ghost.thumb = t.thumb
                                    ghost.x = p.x - ghost.width / 2
                                    ghost.y = p.y - ghost.height / 2
                                }
                                onReleased: {
                                    if (drag.active) {
                                        if (scene.over) root.apply(t.filePath)
                                        ghost.visible = false
                                    } else if (t.wasCur) {
                                        root.apply(t.filePath)
                                    }
                                }
                            }
                        }
                    }
                }

                // info pill above the selected card
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 385
                    width: info.width + 36
                    height: info.height + 14
                    radius: height / 2
                    color: "#99000000"
                    opacity: scene.over ? 0 : 1
                    visible: ring.n > 0

                    Text {
                        id: info
                        anchors.centerIn: parent
                        text: (ring.cur + 1) + " / " + ring.n + "   " + ring.curPath.split("/").pop()
                        color: Theme.accent
                        font.pixelSize: 15
                        font.letterSpacing: 1
                    }
                }

                // drop hint
                Rectangle {
                    anchors.centerIn: parent
                    width: dropText.width + 70
                    height: dropText.height + 34
                    radius: height / 2
                    color: "#bb000000"
                    border.width: 2
                    border.color: Theme.accent
                    opacity: scene.over ? 1 : 0
                    scale: scene.over ? 1 : 0.8
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }

                    Text {
                        id: dropText
                        anchors.centerIn: parent
                        text: "release to apply"
                        color: Theme.accent
                        font.pixelSize: 38
                        font.bold: true
                    }
                }

                // dragged card
                RoundImage {
                    id: ghost
                    width: 150
                    height: 200
                    px: 300
                    visible: false
                    opacity: 0.95
                    scale: scene.over ? 1.4 : 1.15
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    z: 100

                    SequentialAnimation on rotation {
                        running: ghost.visible
                        loops: Animation.Infinite
                        NumberAnimation { from: -5; to: 5; duration: 220; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 5; to: -5; duration: 220; easing.type: Easing.InOutSine }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: 14
                        color: "transparent"
                        border.width: 3
                        border.color: Theme.accent
                    }
                }
            }
        }
    }
}
