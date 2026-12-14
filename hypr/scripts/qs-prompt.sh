# Source this from ~/.bashrc, AFTER `eval "$(starship init bash)"` and after ble.sh is loaded.
# Lets the quickshell theme picker make every open shell rebuild its Starship prompt.
# How: the picker sends each registered shell a SIGWINCH (harmless "terminal resized" signal);
# ble.sh handles that even while the shell is idle and runs its WINCH hook, which re-runs Starship.

# must be sourced, not executed
(return 0 2>/dev/null) || { echo "source this from ~/.bashrc, do not run it"; exit 1; }
[[ $- == *i* ]] || return 0

_qs_dir="$HOME/.cache/qs-shells"
_qs_state="$HOME/.local/state/qs-theme-name"
mkdir -p "$_qs_dir"
# register this shell: pid + start time (so a recycled pid is never signalled by mistake)
printf '%s %s\n' "$$" "$(awk '{print $22}' /proc/$$/stat)" > "$_qs_dir/$$"

_qs_seen=$(cat "$_qs_state" 2>/dev/null)

_qs_on_winch() {
    local cur
    cur=$(cat "$_qs_state" 2>/dev/null)
    [[ $cur && $cur != "$_qs_seen" ]] || return 0    # a real resize: nothing to do
    _qs_seen=$cur
    echo "$(date +%T) pid $$: WINCH hook, theme -> $cur" >> "$HOME/.cache/qs-prompt.log"
    declare -F starship_precmd >/dev/null && starship_precmd    # rebuild PS1 with the new palette
    declare -F ble/prompt/clear >/dev/null && ble/prompt/clear  # make ble.sh use the new PS1
}

if declare -F blehook >/dev/null; then
    blehook WINCH+=_qs_on_winch
else
    echo "qs-prompt: ble.sh not loaded, the prompt will update on the next Enter" >&2
fi
