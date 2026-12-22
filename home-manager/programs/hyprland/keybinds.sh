#!/usr/bin/env bash
# Grouped keybind cheatsheet, read live from `hyprctl binds` so it cannot drift
# from the config. Rendered in a floating alacritty rather than rofi: rofi's
# theme here is a 2-column launcher grid that truncates every line.
set -uo pipefail

B=$'\e[1m' D=$'\e[0m'
BLUE=$'\e[38;2;137;180;250m'
MAUVE=$'\e[38;2;203;166;247m'
TEXT=$'\e[38;2;205;214;244m'
MUTED=$'\e[38;2;108;112;134m'

mods() {
  local m=$1 out=""
  ((m & 64)) && out+="Super+"
  ((m & 4)) && out+="Ctrl+"
  ((m & 8)) && out+="Alt+"
  ((m & 1)) && out+="Shift+"
  printf '%s' "$out"
}

# Bucket each bind by what it actually does. Matched on the dispatcher and its
# argument, with the fn-row keysyms handled first since those carry no clue.
group_of() {
  local dispatcher=$1 arg=$2 key=$3

  case $key in
  XF86Explorer | XF86HomePage) echo "Launch" && return ;;
  XF86Mail | XF86Calculator | XF86AudioStop) echo "Tools" && return ;;
  XF86*) echo "Media" && return ;;
  esac

  case "$dispatcher $arg" in
  layoutmsg* | movefocus*) echo "Columns" ;;
  *hypr-screenshot*) echo "Screenshots" ;;
  *variety*) echo "Wallpaper" ;;
  *hyprlock* | exit* | *poweroff* | *reboot*) echo "Session" ;;
  *cliphist* | *zoom* | *"-show calc"* | *"-show clipboard"*)
    echo "Tools"
    ;;
  *grid-workspace* | workspace* | movetoworkspace*) echo "Workspaces" ;;
  exec*) echo "Launch" ;;
  *) echo "Windows" ;;
  esac
}

all=$(hyprctl binds -j | jq -r '.[]
  | select(.dispatcher != "bringactivetotop")
  | "\(.modmask)\t\(.key)\t\(.dispatcher)\t\(.arg)"')

# Build every line first so the whole block can be centred as one unit.
lines=()
for group in Launch Windows Columns Workspaces Screenshots Wallpaper Media Tools Session; do
  body=()
  while IFS=$'\t' read -r modmask key dispatcher arg; do
    [[ -z ${key:-} ]] && continue
    [[ $(group_of "$dispatcher" "$arg" "$key") == "$group" ]] || continue

    if [[ $dispatcher == exec ]]; then
      action=$(basename "${arg%% *}")
      action=${action#*-}
      action=${action%.sh}
      rest=${arg#* }
      [[ $rest != "$arg" ]] && action+=" $rest"
    else
      action="$dispatcher${arg:+ $arg}"
    fi

    # friendlier wording than the raw dispatcher or script name. Also keeps
    # the widest line sane: the cliphist bind is a ~200 char pipeline of store
    # paths, which otherwise decides the centring margin for everything.
    case $action in
    *cliphist*) action="clipboard history" ;;
    *"switchxkblayout all 0") action="layout: US" ;;
    *"switchxkblayout all 1") action="layout: UA" ;;
    "zoom 0.5") action="zoom in" ;;
    "zoom -0.5") action="zoom out" ;;
    "systemctl poweroff") action="power off" ;;
    "systemctl reboot") action="reboot" ;;
    hyprlock) action="lock screen" ;;
    exit) action="log out" ;;
    alacritty) action="terminal" ;;
    "rofi -show drun") action="app launcher" ;;
    "rofi -show calc") action="calculator" ;;
    "rofi -show clipboard") action="clipboard history" ;;
    dolphin) action="file manager" ;;
    firefox) action="browser" ;;
    killactive) action="close window" ;;
    forcekillactive) action="kill window" ;;
    "fullscreen 0") action="fullscreen" ;;
    togglefloating) action="toggle floating" ;;
    "layoutmsg togglesplit") action="toggle split" ;;
    pseudo) action="pseudo-tile" ;;
    cyclenext) action="next window" ;;
    "cyclenext prev") action="previous window" ;;
    "movefocus d") action="focus down" ;;
    "movefocus u") action="focus up" ;;
    "movefocus l") action="focus left" ;;
    "movefocus r") action="focus right" ;;
    "movetoworkspace "*) action="move window to ${action##* }" ;;
    esac

    case $action in
    "grid-workspace left") action="previous workspace" ;;
    "grid-workspace right") action="next workspace" ;;
    "grid-workspace left move") action="move window to previous" ;;
    "grid-workspace right move") action="move window to next" ;;
    "hypr-screenshot copy") action="area to clipboard" ;;
    "hypr-screenshot edit") action="area, then annotate" ;;
    "hypr-screenshot screen") action="whole screen" ;;
    "variety-next") action="next wallpaper" ;;
    "variety-previous") action="previous wallpaper" ;;
    "variety-black") action="blank wallpaper" ;;
    "mouse movewindow") action="drag to move" ;;
    "mouse resizewindow") action="drag to resize" ;;
    "layoutmsg swapcol l") action="move column left" ;;
    "layoutmsg swapcol r") action="move column right" ;;
    "layoutmsg consume_or_expel prev") action="stack window into column" ;;
    "layoutmsg consume_or_expel next") action="push window out of column" ;;
    "layoutmsg colresize +0.05") action="column wider" ;;
    "layoutmsg colresize -0.05") action="column narrower" ;;
    "layoutmsg colresize 0.5") action="column half width" ;;
    "layoutmsg colresize 1") action="column full width" ;;
    *"set-mute @DEFAULT_AUDIO_SINK@"*) action="mute output" ;;
    *"set-mute @DEFAULT_AUDIO_SOURCE@"*) action="mute microphone" ;;
    *"@DEFAULT_AUDIO_SINK@ 5%+") action="volume up" ;;
    *"@DEFAULT_AUDIO_SINK@ 5%-") action="volume down" ;;
    *"@DEFAULT_AUDIO_SINK@ 1%+") action="volume up (fine)" ;;
    *"@DEFAULT_AUDIO_SINK@ 1%-") action="volume down (fine)" ;;
    *"playerctl play-pause") action="play / pause" ;;
    *"playerctl next") action="next track" ;;
    *"playerctl previous") action="previous track" ;;
    *"brightnessctl set 5%+") action="brightness up" ;;
    *"brightnessctl set 5%-") action="brightness down" ;;
    *kbd_backlight*10%+) action="keyboard backlight up" ;;
    *kbd_backlight*10%-) action="keyboard backlight down" ;;
    esac

    combo="$(mods "$modmask")$key"
    case $combo in
    Super+SUPER_L) combo="Super (tap)" ;;
    # this keyboard's fn row, captured with wev. the firmware emits these
    # keysyms, so nothing downstream ever sees "Fn".
    *XF86Explorer) combo="Fn+F1" ;;
    *XF86HomePage) combo="Fn+F2" ;;
    *XF86Mail) combo="Fn+F3" ;;
    *XF86Calculator) combo="Fn+F4" ;;
    *XF86AudioStop) combo="Fn+F5" ;;
    *XF86AudioPrev) combo="Fn+F6" ;;
    *XF86AudioPlay) combo="Fn+F7" ;;
    *XF86AudioNext) combo="Fn+F8" ;;
    *XF86AudioLowerVolume) combo="${combo%XF86*}Fn+F10" ;;
    *XF86AudioRaiseVolume) combo="${combo%XF86*}Fn+F11" ;;
    *XF86AudioMute) combo="${combo%XF86*}Fn+F12" ;;
    *XF86*) combo=${combo//XF86/} ;;
    *mouse_up) combo="${combo%mouse_up}Scroll up" ;;
    *mouse_down) combo="${combo%mouse_down}Scroll down" ;;
    *mouse:272) combo="Super+Drag" ;;
    *mouse:273) combo="Super+Right-drag" ;;
    esac

    ((${#action} > 40)) && action="${action:0:39}…"
    body+=("$(printf '%-26s   %s' "$combo" "$action")")
  done <<<"$all"

  ((${#body[@]} == 0)) && continue
  # -V so Fn+F6 sorts before Fn+F10 instead of after it
  mapfile -t body < <(printf '%s\n' "${body[@]}" | sort -V)
  lines+=("" "@H@$group" "")
  lines+=("${body[@]}")
done
lines+=("" "@M@q to close, / to search" "")

# Widest row decides the left margin, so the block sits centred as a whole.
width=0
for l in "${lines[@]}"; do
  t=${l#@?@}
  ((${#t} > width)) && width=${#t}
done

# stdout is a pipe into less, so tput sees no terminal and falls back to 80.
# Ask the controlling tty directly.
cols=$(stty size </dev/tty 2>/dev/null | cut -d' ' -f2)
[[ -z ${cols:-} || $cols -lt 20 ]] && cols=$(tput cols 2>/dev/null || echo 80)
pad=$(((cols - width) / 2))
((pad < 2)) && pad=2
margin=$(printf '%*s' "$pad" "")

for l in "${lines[@]}"; do
  case $l in
  @H@*) printf '%s%s%s%s%s\n' "$margin" "$B" "$MAUVE" "${l#@H@}" "$D" ;;
  @M@*) printf '%s%s%s%s\n' "$margin" "$MUTED" "${l#@M@}" "$D" ;;
  "") printf '\n' ;;
  *)
    combo=${l%%   *}
    rest=${l#*   }
    printf '%s%s%s%s   %s%s%s\n' "$margin" "$BLUE" "$combo" "$D" "$TEXT" "$rest" "$D"
    ;;
  esac
done
