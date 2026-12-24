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

    // ---- theme: shared singleton (theme/Theme.qml), switches live with the rest of the shell ----
    readonly property color cBase: Theme.base
    readonly property color cInk: Theme.ink
    readonly property color cAccent: Theme.accent
    readonly property color cText: Theme.text
    readonly property color cMuted: Theme.muted
    readonly property color cSurface: Qt.tint(cBase, Qt.rgba(cInk.r, cInk.g, cInk.b, 0.08))
    readonly property color cBorder: Qt.tint(cBase, Qt.rgba(cInk.r, cInk.g, cInk.b, 0.18))

    // next theme: saved + terminal recoloured, wallpaper left alone
    function cycleTheme() {
        const o = Theme.order
        const n = o[(o.indexOf(Theme.name) + 1) % o.length]
        Theme.name = n
        Theme.saved = n
        Theme.put(Theme.stateFile, n)
        Theme.applyTerm(n)
    }

    Connections {
        target: Theme
        function onNameChanged() { root.filterToTheme() }
    }

    // ---- state ---------------------------------------------------------------
    property string colorFilter: ""
    property string query: ""
    property var counts: ({})
    property int visCount: 0
    property var colorMap: ({})
    property var palMap: ({})
    property int palVer: 0

    // wheel bookkeeping: the wheel reports where it is, so a rebuilt list can keep your place
    property string focusPath: ""
    property int focusIdx: 0
    property int startIdx: 0
    signal wheelReset(int idx)

    readonly property var chips: [
        { k: "red", c: "#e5484d" },    { k: "orange", c: "#f2994a" },
        { k: "yellow", c: "#e9c46a" }, { k: "green", c: "#71b280" },
        { k: "teal", c: "#2a9d8f" },   { k: "blue", c: "#4c7bd9" },
        { k: "purple", c: "#8a63d2" }, { k: "pink", c: "#eaafc8" },
        { k: "gray", c: "#8e9eab" },   { k: "dark", c: "#25232f" }, { k: "light", c: "#ece9f2" }
    ]

    ListModel { id: paths }        // every image in the folder: filePath, name, thumb, prev
    ListModel { id: wheelModel }   // what the wheel shows (after colour filter + search)

    Timer { id: layTimer; interval: 300; onTriggered: root.rebuildView(false) }
    onOpenChanged: if (!open) Qt.quit()

    // ---- cache: 400px thumb + <=1440p preview + 32x32 colour sample per image -----------------
    function thumbOf(path, size) { return cacheDir + "/t3/" + path.split("/").pop() + "." + size + ".jpg" }
    function prevOf(path, size)  { return cacheDir + "/p3/" + path.split("/").pop() + "." + size + ".jpg" }

    readonly property string cacheScript: `
        d="$1"; c="$2"; j="$3"
        mkdir -p "$c/t3" "$c/c3" "$c/p3"
        command -v ffmpeg >/dev/null || exit 0
        export c
        body=$(cat <<'EOS'
        f="$1"; n=$(basename "$f"); s=$(stat -c %s "$f") || exit 0
        t="$c/t3/$n.$s.jpg"; k="$c/c3/$n.$s.txt"; p="$c/p3/$n.$s.jpg"
        if [ ! -f "$t" ]; then
            rm -f "$t.part.jpg"
            command -v vipsthumbnail >/dev/null && nice -n 10 vipsthumbnail "$f[0]" -s 400x -o "$t.part.jpg[Q=82]" >/dev/null 2>&1
            [ -s "$t.part.jpg" ] || nice -n 10 ffmpeg -v error -nostdin -y -i "$f" -vf scale=400:-2 -frames:v 1 -q:v 4 "$t.part.jpg"
            [ -s "$t.part.jpg" ] && mv "$t.part.jpg" "$t"
        fi
        [ -f "$t" ] || exit 0
        [ -s "$k" ] || ffmpeg -v error -nostdin -i "$t" -vf scale=32:32:flags=neighbor -frames:v 1 -f rawvideo -pix_fmt rgb24 - 2>/dev/null | od -An -tu1 -v -w3072 | tr -s ' ' > "$k"
        [ -s "$k" ] && { flock 9 2>/dev/null; printf '%s\\t%s\\n' "$f" "$(cat "$k")"; } 9>"$c/lock"
        [ -f "$p" ] || { nice -n 10 ffmpeg -v error -nostdin -y -i "$f" -vf "scale=-2:'min(1440,ih)'" -frames:v 1 -q:v 3 "$p.part.jpg" && mv "$p.part.jpg" "$p"; }
EOS
        )
        find "$d" -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \\) -print0 \\
            | xargs -0 -n 1 -P "$j" sh -c "$body" sh
    `

    Process {
        id: cacheProc
        command: ["sh", "-c", root.cacheScript, "sh", root.dir, root.cacheDir, "6"]
        stdout: SplitParser { onRead: data => root.addColor(data) }
    }

    // ---- colour tagging (OKLCH) ------------------------------------------------------------------
    readonly property bool debug: !!Quickshell.env("QS_DEBUG")
    readonly property var hueKeys: ["red", "orange", "yellow", "green", "teal", "blue", "purple", "pink"]
    readonly property var linLut: {
        const t = []
        for (let i = 0; i < 256; i++) {
            const c = i / 255
            t.push(c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4))
        }
        return t
    }

    // Tones (dark/light/gray) and hues are scored separately, so a dark navy wallpaper is both "dark" and "blue".
    function computeScores(v) {
        const names = ["red", "orange", "yellow", "green", "teal", "blue", "purple", "pink", "gray", "dark", "light"]
        const sc = {}, sum = {}
        for (const k of names) { sc[k] = 0; sum[k] = [0, 0, 0, 0] }
        const lut = root.linLut
        let n = 0
        for (let i = 0; i + 2 < v.length; i += 3) {
            const R = v[i], G = v[i + 1], B = v[i + 2]
            const r = lut[R], g = lut[G], b = lut[B]
            if (r === undefined || g === undefined || b === undefined) continue
            const l_ = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
            const m_ = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
            const s_ = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
            const L = 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_
            const A = 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_
            const Bk = 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_
            const C = Math.sqrt(A * A + Bk * Bk)
            const h = (Math.atan2(Bk, A) * 57.29578 + 360) % 360

            let sal = Math.max(0, Math.min(1, (C - 0.015) / 0.09)) * Math.max(0, Math.min(1, (L - 0.07) / 0.12))
            let k = ""
            if (sal > 0.02) {
                k = root.hueName(L, h)
                if ((k === "orange" || k === "yellow") && L < 0.55) sal *= 0.4   // brown / olive count less
                sc[k] += sal
            }
            if (L < 0.32) sc.dark += 1
            else if (L > 0.82) sc.light += 1
            else if (C < 0.04) sc.gray += 1
            n++

            const pk = (k && sal >= 0.3) ? k : (L < 0.32 ? "dark" : (L > 0.82 ? "light" : "gray"))
            const m = sum[pk]
            m[0] += R; m[1] += G; m[2] += B; m[3] += 1
        }
        if (n > 0) for (const k of names) sc[k] /= n
        const pal = n === 0 ? [] : names.filter(k => sum[k][3] / n > 0.08)
            .sort((x, y) => sum[y][3] - sum[x][3]).slice(0, 3).map(k => {
                const m = sum[k]
                return "#" + [m[0], m[1], m[2]].map(x => Math.round(x / m[3]).toString(16).padStart(2, "0")).join("")
            })
        return { sc: sc, pal: pal }
    }

    function hueName(L, h) {
        if (h >= 325 && h < 345) return L > 0.62 ? "pink" : "purple"
        if (h >= 345 || h < 8) return L > 0.62 ? "pink" : "red"
        if (h < 42) return L > 0.82 ? "pink" : "red"
        if (h < 80) return "orange"
        if (h < 118) return "yellow"
        if (h < 175) return "green"
        if (h < 215) return "teal"
        if (h < 280) return "blue"
        return "purple"
    }

    // which chip the active theme belongs to: accent hue, or base tone for neutral themes
    function themeKey() {
        const lut = root.linLut
        const okl = (c) => {
            const r = lut[Math.round(c.r * 255)], g = lut[Math.round(c.g * 255)], b = lut[Math.round(c.b * 255)]
            const l_ = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
            const m_ = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
            const s_ = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
            const L = 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_
            const A = 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_
            const B = 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_
            return { L: L, C: Math.sqrt(A * A + B * B), h: (Math.atan2(B, A) * 57.29578 + 360) % 360 }
        }
        const pal = Theme.palettes[Theme.name]
        if (!pal) return ""
        const b = okl(Qt.color(pal.base))
        if (b.L > 0.7) return "light"
        const a = okl(Qt.color(pal.accent))
        if (a.C >= 0.04) return hueName(a.L, a.h)
        return b.L < 0.32 ? "dark" : "gray"
    }

    function filterToTheme() {
        root.colorFilter = themeKey()
        rebuildView(true)
    }

    function hit(sc, k) {
        const x = sc[k]
        if (k === "dark") return x >= 0.45
        if (k === "light" || k === "gray") return x >= 0.4
        if (x < 0.015) return false
        let mx = 0, tot = 0
        for (const o of root.hueKeys) { tot += sc[o]; if (sc[o] > mx) mx = sc[o] }
        return x >= mx || x >= tot * 0.28
    }

    function addColor(line) {
        const p = line.split("\t")
        if (p.length < 2) return
        const v = p[1].trim().split(/\s+/).map(Number)
        if (v.length < 3 || v.some(isNaN)) return
        const r = computeScores(v)
        root.colorMap[p[0]] = r.sc
        root.palMap[p[0]] = r.pal
        if (!layTimer.running) layTimer.start()
        if (root.debug) console.log("[color]", p[0].split("/").pop(), Object.keys(r.sc).filter(k => hit(r.sc, k)).join(","), r.pal.join(" "))
    }

    // ---- filtering: paths -> wheelModel -------------------------------------------------------------
    function matches(it) {
        if (root.colorFilter) {
            const sc = root.colorMap[it.filePath]
            if (!sc || !hit(sc, root.colorFilter)) return false
        }
        if (root.query && it.name.toLowerCase().indexOf(root.query.toLowerCase()) < 0) return false
        return true
    }

    // reset = the filter/search just changed (jump to the best match); otherwise keep the same wallpaper centred
    function rebuildView(reset) {
        const keep = root.focusPath, ki = root.focusIdx
        const cnt = {}, list = []
        for (let i = 0; i < paths.count; i++) {
            const it = paths.get(i)
            const sc = root.colorMap[it.filePath]
            if (sc) for (const k in sc) if (hit(sc, k)) cnt[k] = (cnt[k] || 0) + 1
            if (matches(it)) list.push({ filePath: it.filePath, name: it.name, thumb: it.thumb, prev: it.prev })
        }
        root.counts = cnt
        root.palVer++
        if (root.colorFilter) {
            const f = root.colorFilter
            list.sort((a, b) => root.colorMap[b.filePath][f] - root.colorMap[a.filePath][f])
        }
        root.visCount = list.length

        // nothing actually changed (e.g. colour data trickling in): don't disturb the wheel
        let same = list.length === wheelModel.count
        for (let i = 0; same && i < list.length; i++)
            if (wheelModel.get(i).filePath !== list[i].filePath) same = false
        if (same) return

        wheelModel.clear()
        let idx = -1
        for (let i = 0; i < list.length; i++) {
            wheelModel.append(list[i])
            if (!(reset && root.colorFilter) && list[i].filePath === keep) idx = i
        }
        if (idx < 0) idx = reset ? 0 : Math.max(0, Math.min(ki, list.length - 1))
        root.startIdx = idx
        root.wheelReset(idx)
    }

    function setFilter(k) {
        root.colorFilter = (root.colorFilter === k) ? "" : k
        rebuildView(true)
    }

    // next colour that actually has wallpapers (empty colours are skipped, so every press changes the wheel)
    function cycleFilter() {
        const keys = [""].concat(root.chips.map(c => c.k))
        let i = keys.indexOf(root.colorFilter)
        for (let s = 0; s < keys.length; s++) {
            i = (i + 1) % keys.length
            if (keys[i] === "" || (root.counts[keys[i]] || 0) > 0) break
        }
        root.colorFilter = keys[i]
        rebuildView(true)
    }

    // ---- actions --------------------------------------------------------------------------------------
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
            printf '%s\\n' 'wallpaper {' '    monitor =' "    path = $p" '    fit_mode = cover' '}' >> "$tmp"
            mkdir -p "$(dirname "$f")"
            cat "$tmp" > "$f"
            rm -f "$tmp"
        `, "sh", path].concat(names))
        root.open = false
    }

    function remove(path) {
        if (!path) return
        Quickshell.execDetached(["sh", "-c",
            'gio trash -- "$1" 2>/dev/null || rm -- "$1"', "sh", path])
    }

    function removeItem(path) {
        if (!path) return
        root.remove(path)
        for (let i = 0; i < paths.count; i++)
            if (paths.get(i).filePath === path) { paths.remove(i); break }
        delete root.colorMap[path]
        delete root.palMap[path]
        root.focusPath = ""     // gone: the wheel lands on whatever slid into its slot
        rebuildView(false)
    }

    FileView {
        id: cfg
        path: Quickshell.env("HOME") + "/.config/hypr/hyprpaper.conf"
        blockLoading: true
    }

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
            for (let i = 0; i < count; i++) {
                const p = get(i, "filePath")
                const sz = get(i, "fileSize")
                paths.append({
                    filePath: p,
                    name: get(i, "fileName"),
                    thumb: root.thumbOf(p, sz),
                    prev: root.prevOf(p, sz)
                })
            }
            folder = ""
            root.focusPath = root.current
            root.rebuildView(false)
        }
    }

    Component.onCompleted: {
        root.colorFilter = root.themeKey()
        cacheProc.running = true
        try {
            const m = cfg.text().match(/^\s*path\s*=\s*(.+?)\s*$/m)
            if (m) root.current = m[1].replace(/^~/, Quickshell.env("HOME"))
        } catch (e) {}
    }

    // ---- components -------------------------------------------------------------------------------------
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

    // ---- window ------------------------------------------------------------------------------------------
    LazyLoader {
        active: root.open

        PanelWindow {
            anchors { top: true; bottom: true; left: true; right: true }
            color: "black"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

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
                    else if (e.text === "c") root.cycleFilter()
                    else if (e.text === "t") root.cycleTheme()
                    else if (e.text === "/") searchIn.forceActiveFocus()
                    else if (k === Qt.Key_Escape) {
                        if (root.colorFilter !== "" || root.query !== "") {
                            root.colorFilter = ""
                            searchIn.text = ""
                            root.query = ""
                            root.rebuildView(true)
                        } else root.open = false
                    }
                    else if (e.text === "q") root.open = false
                    else if (e.text === "d") root.removeItem(ring.curPath)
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
                            return wheelModel.get(i)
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
                    readonly property int n: wheelModel.count

                    property bool ready: false
                    property int target: 0
                    property real pos: target
                    Behavior on pos {
                        enabled: ring.ready
                        SpringAnimation { spring: 2.6; damping: 0.22; mass: 0.8; epsilon: 0.004 }
                    }

                    readonly property int cur: n > 0 ? ((target % n) + n) % n : 0
                    readonly property string curPath: n > 0 ? wheelModel.get(cur).filePath : ""
                    readonly property string curName: n > 0 ? wheelModel.get(cur).name : ""
                    readonly property string curThumb: n > 0 ? wheelModel.get(cur).thumb : ""
                    readonly property string curPrev: n > 0 ? wheelModel.get(cur).prev : ""

                    // tell root where we are, so filtering / deleting keeps your place
                    onCurChanged: root.focusIdx = cur
                    onCurPathChanged: if (curPath) root.focusPath = curPath

                    Component.onCompleted: { target = root.startIdx; ready = true }

                    Connections {
                        target: root
                        function onWheelReset(idx) {
                            ring.ready = false
                            ring.target = idx
                            ring.ready = true
                        }
                    }

                    Repeater {
                        model: wheelModel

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
                            readonly property var pal3: { root.palVer; return root.palMap[filePath] ?? [] }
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

                            // the swatches this wallpaper was tagged with
                            Row {
                                x: 10
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 10
                                spacing: 4
                                Repeater {
                                    model: t.pal3
                                    delegate: Rectangle {
                                        required property string modelData
                                        width: 9; height: 9; radius: 5
                                        color: modelData
                                        border.width: 1
                                        border.color: Qt.rgba(0, 0, 0, 0.45)
                                    }
                                }
                            }

                            Rectangle {
                                visible: t.filePath === root.current
                                x: 8; y: 8
                                width: curText.width + 12
                                height: curText.height + 5
                                radius: height / 2
                                color: Theme.accent
                                Text {
                                    id: curText
                                    anchors.centerIn: parent
                                    text: "Current"
                                    color: root.cBase
                                    font.pixelSize: 9
                                    font.bold: true
                                }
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

                // ---- top bar: title | colour chips | search -------------------------------------------
                Rectangle {
                    id: bar
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 22
                    width: barRow.width + 36
                    height: 46
                    radius: 14
                    color: Qt.rgba(root.cBase.r, root.cBase.g, root.cBase.b, 0.88)
                    border.width: 1
                    border.color: root.cBorder
                    opacity: scene.over ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 150 } }

                    MouseArea { anchors.fill: parent }   // swallow clicks so they don't apply the wallpaper

                    Row {
                        id: barRow
                        anchors.centerIn: parent
                        height: 28
                        spacing: 22

                        Text {
                            width: 120
                            anchors.verticalCenter: parent.verticalCenter
                            textFormat: Text.StyledText
                            text: "Wallpapers  <font color=\"" + root.cMuted + "\">"
                                  + root.visCount + (root.visCount === paths.count ? "" : " / " + paths.count) + "</font>"
                            color: root.cText
                            font.pixelSize: 14
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8

                            Repeater {
                                model: root.chips
                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool active: root.colorFilter === modelData.k
                                    readonly property int n: root.counts[modelData.k] || 0
                                    width: 18; height: 18; radius: 9
                                    color: modelData.c
                                    border.width: active ? 2 : 1
                                    border.color: active ? root.cInk : root.cBorder
                                    opacity: n > 0 || active ? 1 : 0.28
                                    scale: chipArea.containsMouse ? 1.15 : 1
                                    Behavior on scale { NumberAnimation { duration: 100 } }

                                    MouseArea {
                                        id: chipArea
                                        anchors.fill: parent
                                        anchors.margins: -2
                                        hoverEnabled: true
                                        onClicked: root.setFilter(modelData.k)
                                    }
                                }
                            }
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 160; height: 28; radius: 8
                            color: root.cSurface
                            border.width: 1
                            border.color: searchIn.activeFocus ? root.cAccent : root.cBorder

                            MouseArea {
                                anchors.fill: parent
                                onClicked: searchIn.forceActiveFocus()
                            }

                            TextInput {
                                id: searchIn
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                color: root.cText
                                font.pixelSize: 12
                                clip: true
                                onTextChanged: { root.query = text; root.rebuildView(true) }
                                Keys.onEscapePressed: { text = ""; scene.forceActiveFocus() }
                                Keys.onReturnPressed: scene.forceActiveFocus()
                                Keys.onTabPressed: scene.forceActiveFocus()
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                visible: !searchIn.text && !searchIn.activeFocus
                                text: "/  search"
                                color: root.cMuted
                                font.pixelSize: 12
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
                        text: (ring.cur + 1) + " / " + ring.n + "   " + ring.curName
                              + (ring.curPath === root.current ? "   \u2022 current" : "")
                        color: Theme.accent
                        font.pixelSize: 15
                        font.letterSpacing: 1
                    }
                }

                // empty state (filter or search matched nothing)
                Rectangle {
                    anchors.centerIn: parent
                    visible: ring.n === 0 && paths.count > 0
                    width: emptyText.width + 50
                    height: emptyText.height + 26
                    radius: height / 2
                    color: "#bb000000"
                    border.width: 1
                    border.color: root.cBorder
                    Text {
                        id: emptyText
                        anchors.centerIn: parent
                        text: "No wallpapers match   \u00b7   Esc to clear"
                        color: Theme.accent
                        font.pixelSize: 16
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
