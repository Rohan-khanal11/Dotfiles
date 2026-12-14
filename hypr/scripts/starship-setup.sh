#!/bin/sh
# Makes ~/.config/starship.toml follow the quickshell theme.
# - backs up your file to starship.toml.bak
# - swaps every hard-coded grey hex for a palette colour name (your glyphs are left untouched)
# - adds one palette per theme; the theme picker switches `palette = '...'`
set -e
f="${1:-$HOME/.config/starship.toml}"
[ -f "$f" ] || { echo "not found: $f"; exit 1; }
if grep -q '^\[palettes\.' "$f"; then echo "already converted"; exit 0; fi
cp "$f" "$f.bak"
sed -i --follow-symlinks \
  -e 's/#c0c0c0/seg1/g' -e 's/#090c0c/seg1_fg/g' \
  -e 's/#888888/seg2/g' -e 's/#f0f0f0/seg2_fg/g' \
  -e 's/#4a4a4a/seg3/g' -e 's/#2e2e2e/seg4/g' -e 's/#1e1e1e/seg5/g' \
  -e 's/#d0d0d0/text/g' -e 's/#a0a0a0/time_fg/g' -e 's/#ff5555/bad/g' \
  -e 's/bold red/bold bad/g' \
  "$f"
sed -i --follow-symlinks "0,/^format *=/s//palette = 'mono'\nformat =/" "$f"
cat >> "$f" << 'EOF'

# ---- theme palettes (switched by the quickshell theme picker) ----
[palettes.mono]
seg1 = "#c0c0c0"
seg1_fg = "#090c0c"
seg2 = "#888888"
seg2_fg = "#f0f0f0"
seg3 = "#4a4a4a"
seg4 = "#2e2e2e"
seg5 = "#1e1e1e"
text = "#d0d0d0"
time_fg = "#a0a0a0"
bad = "#ff5555"

[palettes.catppuccin]
seg1 = "#89b4fa"
seg1_fg = "#1e1e2e"
seg2 = "#5c75a4"
seg2_fg = "#1e1e2e"
seg3 = "#3c4867"
seg4 = "#2e344d"
seg5 = "#25283c"
text = "#cdd6f4"
time_fg = "#9ca3bd"
bad = "#f38ba8"

[palettes.rosepine]
seg1 = "#ebbcba"
seg1_fg = "#191724"
seg2 = "#93777b"
seg2_fg = "#191724"
seg3 = "#54454e"
seg4 = "#39303a"
seg5 = "#28232e"
text = "#e0def4"
time_fg = "#a7a4bd"
bad = "#eb6f92"

[palettes.everforest]
seg1 = "#a7c080"
seg1_fg = "#2d353b"
seg2 = "#748663"
seg2_fg = "#2d353b"
seg3 = "#4f5c4e"
seg4 = "#3f4a45"
seg5 = "#363f40"
text = "#e6dfc3"
time_fg = "#b6b8a6"
bad = "#e67e80"

[palettes.gruvbox]
seg1 = "#fabd2f"
seg1_fg = "#282828"
seg2 = "#a27e2c"
seg2_fg = "#282828"
seg3 = "#63522a"
seg4 = "#483e29"
seg5 = "#373228"
text = "#fbf1c7"
time_fg = "#c6ba9e"
bad = "#fb4934"

[palettes.dracula]
seg1 = "#bd93f9"
seg1_fg = "#282a36"
seg2 = "#7e67a7"
seg2_fg = "#ffffff"
seg3 = "#52476d"
seg4 = "#3e3a53"
seg5 = "#323144"
text = "#ffffff"
time_fg = "#b0b8d2"
bad = "#ff5555"

[palettes.crimson]
seg1 = "#e5484d"
seg1_fg = "#1a1114"
seg2 = "#903135"
seg2_fg = "#fff0f1"
seg3 = "#532024"
seg4 = "#38191d"
seg5 = "#281518"
text = "#fff0f1"
time_fg = "#beadb0"
bad = "#ff6b6b"

[palettes.teal]
seg1 = "#2ec4b6"
seg1_fg = "#0f1b1c"
seg2 = "#217d75"
seg2_fg = "#eafffd"
seg3 = "#184a47"
seg4 = "#143433"
seg5 = "#112727"
text = "#eafffd"
time_fg = "#a4c0bf"
bad = "#ef6f6c"

[palettes.amber]
seg1 = "#ffb000"
seg1_fg = "#0a0700"
seg2 = "#986900"
seg2_fg = "#0a0700"
seg3 = "#4f3600"
seg4 = "#2f2000"
seg5 = "#1b1300"
text = "#ffe29a"
time_fg = "#c4a24d"
bad = "#ff5f1f"

[palettes.paper]
seg1 = "#c2410c"
seg1_fg = "#f4ecd8"
seg2 = "#d78962"
seg2_fg = "#1f1a14"
seg3 = "#e6bc9f"
seg4 = "#ecd2b9"
seg5 = "#f0e0ca"
text = "#1f1a14"
time_fg = "#544c3f"
bad = "#b91c1c"

EOF
echo "done - backup at $f.bak"
