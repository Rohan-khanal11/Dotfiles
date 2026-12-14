pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Theme names, in cycling order (the qs-theme script reads this line):
// @themes: mono catppuccin rosepine everforest gruvbox dracula crimson teal amber paper
Singleton {
    id: t
    readonly property string font: "Iosevka Nerd Font"

    // ---- which theme is active ----
    // One small file shared by every Quickshell process, so the bar,
    // launcher and panels all switch live when it changes.
    readonly property string stateFile: Quickshell.env("HOME") + "/.local/state/qs-theme-name"
    property string name: "mono"     // shown (can be a live preview)
    property string saved: "mono"    // stored on disk

    FileView {
        id: fv
        path: t.stateFile
        watchChanges: true
        blockLoading: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: t.read()
        Component.onCompleted: t.read()
    }
    // keeps the last good theme if the file is empty or misspelled
    function read() {
        const n = fv.text().trim()
        if (palettes[n]) { name = n; saved = n }
    }

    // ---- palettes ----
    // base: surfaces and text drawn on accent    ink: neutral overlays
    // accent: main colour (selection, borders, active dots)
    // accent2: secondary highlight   warn: caution   info: cool/neutral status
    readonly property var palettes: ({
        mono: {
            base: "#000000", ink: "#ffffff", accent: "#ffffff", text: "#d0d0d0", muted: "#6e6e6e",
            bright: "#f2f2f2", line: "#e8e8e8", good: "#ffffff", bad: "#ffffff",
            accent2: "#bdbdbd", warn: "#e0e0e0", info: "#9e9e9e"
        },
        catppuccin: {
            base: "#1e1e2e", ink: "#cdd6f4", accent: "#89b4fa", text: "#cdd6f4", muted: "#6c7086",
            bright: "#cdd6f4", line: "#bac2de", good: "#a6e3a1", bad: "#f38ba8",
            accent2: "#cba6f7", warn: "#f9e2af", info: "#89dceb"
        },
        rosepine: {
            base: "#191724", ink: "#e0def4", accent: "#ebbcba", text: "#e0def4", muted: "#6e6a86",
            bright: "#e0def4", line: "#908caa", good: "#9ccfd8", bad: "#eb6f92",
            accent2: "#c4a7e7", warn: "#f6c177", info: "#31748f"
        },
        everforest: {
            base: "#2d353b", ink: "#d3c6aa", accent: "#a7c080", text: "#d3c6aa", muted: "#859289",
            bright: "#e6dfc3", line: "#9da9a0", good: "#a7c080", bad: "#e67e80",
            accent2: "#d699b6", warn: "#dbbc7f", info: "#7fbbb3"
        },
        gruvbox: {
            base: "#282828", ink: "#ebdbb2", accent: "#fabd2f", text: "#ebdbb2", muted: "#928374",
            bright: "#fbf1c7", line: "#d5c4a1", good: "#b8bb26", bad: "#fb4934",
            accent2: "#d3869b", warn: "#fe8019", info: "#83a598"
        },
        dracula: {
            base: "#282a36", ink: "#f8f8f2", accent: "#bd93f9", text: "#f8f8f2", muted: "#6272a4",
            bright: "#ffffff", line: "#e2e2dc", good: "#50fa7b", bad: "#ff5555",
            accent2: "#ff79c6", warn: "#f1fa8c", info: "#8be9fd"
        },
        crimson: {
            base: "#1a1114", ink: "#f5e6e8", accent: "#e5484d", text: "#ecd9dc", muted: "#7d6a6e",
            bright: "#fff0f1", line: "#d6b9bd", good: "#8fbf7f", bad: "#ff6b6b",
            accent2: "#f2a65a", warn: "#f2c14e", info: "#7fa9d6"
        },
        teal: {
            base: "#0f1b1c", ink: "#d9f0ee", accent: "#2ec4b6", text: "#cfe8e5", muted: "#5f8081",
            bright: "#eafffd", line: "#a6cfcb", good: "#7fd18b", bad: "#ef6f6c",
            accent2: "#7bdff2", warn: "#f2c14e", info: "#6fb1e0"
        },
        amber: {
            base: "#0a0700", ink: "#ffcf66", accent: "#ffb000", text: "#ffcf66", muted: "#8a6200",
            bright: "#ffe29a", line: "#e6a800", good: "#ffd24d", bad: "#ff5f1f",
            accent2: "#ff8800", warn: "#ffcc00", info: "#c98a00"
        },
        paper: {
            base: "#f4ecd8", ink: "#3b3228", accent: "#c2410c", text: "#3b3228", muted: "#8a7d6a",
            bright: "#1f1a14", line: "#5a4d3c", good: "#4d7c0f", bad: "#b91c1c",
            accent2: "#0f766e", warn: "#b45309", info: "#1d6fa5"
        }
    })
    readonly property var pal: palettes[name]

    // base palette (animated, so switching crossfades)
    property color base: pal.base
    property color ink: pal.ink
    property color accent: pal.accent
    property color text: pal.text
    property color muted: pal.muted
    property color bright: pal.bright
    property color line: pal.line
    property color good: pal.good
    property color bad: pal.bad
    property color accent2: pal.accent2
    property color warn: pal.warn
    property color info: pal.info
    Behavior on base { ColorAnimation { duration: 250 } }
    Behavior on ink { ColorAnimation { duration: 250 } }
    Behavior on accent { ColorAnimation { duration: 250 } }
    Behavior on text { ColorAnimation { duration: 250 } }
    Behavior on muted { ColorAnimation { duration: 250 } }
    Behavior on bright { ColorAnimation { duration: 250 } }
    Behavior on line { ColorAnimation { duration: 250 } }
    Behavior on good { ColorAnimation { duration: 250 } }
    Behavior on bad { ColorAnimation { duration: 250 } }
    Behavior on accent2 { ColorAnimation { duration: 250 } }
    Behavior on warn { ColorAnimation { duration: 250 } }
    Behavior on info { ColorAnimation { duration: 250 } }

    // ---- everything below is derived from the palette ----

    // base nudged toward the accent, so every surface carries a faint hue
    // instead of being flat black/grey
    readonly property color tinted: Qt.tint(base, Qt.alpha(accent, 0.07))
    readonly property color tintedDeep: Qt.tint(base, Qt.alpha(accent, 0.14))

    // bar / popups
    readonly property color panel: Qt.alpha(tinted, 0.68)
    readonly property color panelHover: Qt.alpha(tintedDeep, 0.85)
    readonly property color popup: Qt.alpha(tinted, 0.94)
    readonly property color border: Qt.alpha(accent, 0.25)
    readonly property color borderHover: Qt.alpha(accent, 0.70)

    readonly property color drawer: Qt.alpha(tinted, 0.88)
    readonly property color row: Qt.alpha(accent, 0.07)
    readonly property color rowHover: Qt.alpha(accent, 0.16)
    readonly property color track: Qt.alpha(accent, 0.18)
    readonly property color fill: accent          // slider / progress fill
    readonly property color select: accent        // solid coloured highlight
    readonly property color selectSoft: Qt.alpha(accent, 0.22)

    readonly property color selectFg: base
    readonly property color accentFg: base

    readonly property color btnHover: Qt.alpha(accent, 0.14)
    readonly property color btnActive: Qt.alpha(accent, 0.28)
    readonly property color trayHover: Qt.alpha(accent2, 0.20)

    // workspace dots
    readonly property color dotActive: accent
    readonly property color dotOccupied: Qt.alpha(accent2, 0.65)
    readonly property color dotHover: Qt.alpha(accent, 0.85)
    readonly property color dotEmpty: Qt.alpha(ink, 0.20)

    // status colours (battery, volume mute, network, etc.)
    readonly property color statusGood: good
    readonly property color statusWarn: warn
    readonly property color statusBad: bad
    readonly property color statusInfo: info

    // fullscreen overlays (launcher, wallpaper picker)
    readonly property color overlay: Qt.alpha(tinted, 0.92)
    readonly property color scrim: Qt.alpha(base, 0.60)
    readonly property color disk: Qt.alpha(tintedDeep, 0.88)
    readonly property color lineSoft: Qt.alpha(line, 0.80)
    readonly property color lineDim: Qt.alpha(line, 0.60)
    readonly property color lineFaint: Qt.alpha(line, 0.33)
    readonly property color selection: Qt.alpha(accent, 0.33)
    readonly property color glow: Qt.alpha(accent, 0.35)   // for shadows / focus rings

    // ---- theme picker support (themes.qml) ----
    readonly property var order: Object.keys(palettes)

    // wallpaper per theme, "" = leave the wallpaper alone  (~ is fine)
    readonly property var wallpapers: ({
        mono: "/home/khanal/.config/hypr/images/vagabond2.png",
        catppuccin: "/home/khanal/.config/hypr/images/wallhaven-k899o7_1920x1080.png",
        rosepine: "/home/khanal/.config/hypr/images/wallhaven-d67q23_1920x1080.png",
        everforest: "/home/khanal/.config/hypr/images/jkwvasp0pgz31.jpg",
        gruvbox: "/home/khanal/.config/hypr/images/fall-echo-tries.png",
        dracula: "/home/khanal/.config/hypr/images/street2.gif",
        crimson: "/home/khanal/.config/hypr/images/s3ivcgw49q5i1.png",
        teal: "/home/khanal/.config/hypr/images/wallhaven-zpp7mw_1920x1080.png",
        amber: "/home/khanal/.config/hypr/images/tree.jpg",
        paper: "/home/khanal/.config/hypr/images/white.jpg"
    })

    function put(file, s) {
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "sh", file, s])
    }
    // same method as Wallpaper.qml: set it live on every monitor, then save it in hyprpaper.conf
    // (writes a log to ~/.cache/qs-theme.log so a blank wallpaper can be traced)
    function setWall(path) {
        if (!path) return
        path = path.replace(/^~/, Quickshell.env("HOME"))
        const names = Quickshell.screens.map(s => s.name)
        if (names.length === 0) names.push("")
        Quickshell.execDetached(["sh", "-c", `
            mkdir -p "$HOME/.cache"
            exec >>"$HOME/.cache/qs-theme.log" 2>&1
            echo "--- $(date +%T) apply: $1"
            p="$1"; shift
            if [ ! -f "$p" ]; then echo "FILE NOT FOUND: $p"; exit 1; fi
            pgrep -x hyprpaper >/dev/null || { echo "starting hyprpaper"; hyprpaper >/dev/null 2>&1 & sleep 1; }
            for m in "$@"; do
                hyprctl hyprpaper wallpaper "$m,$p,cover" 2>&1
            done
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
            echo "done"
        `, "sh", path].concat(names))
    }
    // recolour Starship (palette line) and Ghostty: copy the theme's colours to ~/.config/ghostty/colors.conf and reload
    // (live reload via SIGUSR2 needs Ghostty 1.2+; older versions pick it up in new windows)
    function applyTerm(n) {
        Quickshell.execDetached(["sh", "-c", `
            mkdir -p "$HOME/.cache"
            sf="$STARSHIP_CONFIG"; [ -f "$sf" ] || sf="$HOME/.config/starship.toml"
            if [ -f "$sf" ] && grep -q "^palette *=" "$sf"; then
                sed -i --follow-symlinks "s|^palette *=.*|palette = '$1'|" "$sf"
                echo "$(date +%T) starship: $sf -> $1" >> "$HOME/.cache/qs-theme.log"
            else
                echo "$(date +%T) starship: no palette line in $sf (run starship-setup.sh)" >> "$HOME/.cache/qs-theme.log"
            fi
            # tell open shells (registered by qs-prompt.sh) to rebuild their prompt (SIGWINCH is harmless)
            for f in "$HOME"/.cache/qs-shells/*; do
                [ -f "$f" ] || continue
                read -r pid st < "$f"
                if [ -n "$pid" ] && [ -r "/proc/$pid/stat" ] && [ "$(awk '{print $22}' "/proc/$pid/stat")" = "$st" ]; then
                    kill -WINCH "$pid" 2>/dev/null
                else
                    rm -f "$f"
                fi
            done
            d="$HOME/.config/ghostty"
            [ -f "$d/qs-themes/$1.conf" ] || exit 0
            cp "$d/qs-themes/$1.conf" "$d/colors.conf"
            v=$(ghostty --version 2>/dev/null | grep -oE '[0-9]+\\.[0-9]+\\.[0-9]+' | head -1)
            [ -n "$v" ] && [ "$(printf '%s\\n' 1.2.0 "$v" | sort -V | head -1)" = "1.2.0" ] && pkill -USR2 -x ghostty
            exit 0
        `, "sh", n])
    }
    function apply(n) {
        if (!palettes[n]) return
        saved = n
        name = n
        put(stateFile, n)
        applyTerm(n)
        if (wallpapers[n]) setWall(wallpapers[n])
    }

    function fade(c) { return Qt.rgba(c.r, c.g, c.b, 0) }
}
