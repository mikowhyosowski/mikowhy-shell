#!/usr/bin/env bash
# Restore okien ze snapshota (save-windows.sh): brakujące apki + geometria.
# Autostart: autostart/restore-windows.desktop w ~/.config/autostart/
set -uo pipefail

SNAP="$HOME/.config/window-snapshot.json"
[ -f "$SNAP" ] || exit 0

sleep 10  # start sesji graficznej

gdbus introspect --session --dest org.gnome.Shell \
  --object-path /org/gnome/Shell/Extensions/Windows 2>/dev/null \
  | grep -q "interface org.gnome.Shell.Extensions.Windows" || {
    echo "ERR: Window Calls nie jest załadowany — pomijam restore." >&2
    exit 1
  }

list() {
  gdbus call --session --dest org.gnome.Shell \
    --object-path /org/gnome/Shell/Extensions/Windows \
    --method org.gnome.Shell.Extensions.Windows.List | jq -r '.[1]' | jq .
}

# brakujące apki: wm_class -> .desktop (StartupWMClass) -> gtk-launch
CUR=$(mktemp); NOW=$(mktemp)
list | jq -r '.[].wm_class // empty' | sort -u > "$CUR"
jq -r '.[].wm_class // empty' "$SNAP" | sort -u | while read -r cls; do
  [ -z "$cls" ] && continue
  grep -qix "$cls" "$CUR" && continue
  d=$(grep -rli --include='*.desktop' "StartupWMClass=$cls" \
        /usr/share/applications "$HOME/.local/share/applications" 2>/dev/null | head -1)
  [ -n "$d" ] && gtk-launch "$(basename "$d" .desktop)" &
done

sleep 8  # apki muszą utworzyć okna

# id okien zmienia się między sesjami — dopasowanie po tytule
list | jq -r '.[] | [.id, .title] | @tsv' > "$NOW"
jq -r '.[] | select(.title) | [.title, .x, .y, .width, .height] | @tsv' "$SNAP" \
| while IFS=$'\t' read -r t x y w h; do
    id=$(awk -F'\t' -v t="$t" '$2==t{print $1; exit}' "$NOW")
    [ -n "$id" ] && gdbus call --session --dest org.gnome.Shell \
      --object-path /org/gnome/Shell/Extensions/Windows \
      --method org.gnome.Shell.Extensions.Windows.MoveResize \
      "$id" "$x" "$y" "$w" "$h" >/dev/null 2>&1
    sleep 0.3
  done

rm -f "$CUR" "$NOW"
