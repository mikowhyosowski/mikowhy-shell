#!/usr/bin/env bash
# Snapshot otwartych okien GNOME (Wayland) -> ~/.config/window-snapshot.json
# Wymaga rozszerzenia Window Calls: D-Bus org.gnome.Shell.Extensions.Windows
set -euo pipefail

# rozszerzenie musi być załadowane w shellu (po instalacji: wyloguj i zaloguj się)
gdbus introspect --session --dest org.gnome.Shell \
  --object-path /org/gnome/Shell/Extensions/Windows 2>/dev/null \
  | grep -q "interface org.gnome.Shell.Extensions.Windows" || {
    echo "ERR: Window Calls nie jest załadowany w GNOME Shell." >&2
    echo "Wyloguj się i zaloguj ponownie (na Wayland shell nie przeładowuje rozszerzeń w miejscu), potem odpal ponownie." >&2
    exit 1
  }

OUT="$HOME/.config/window-snapshot.json"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$HOME/.config"
[ -f "$OUT" ] && cp "$OUT" "$OUT.bak"

call() {
  gdbus call --session --dest org.gnome.Shell \
    --object-path /org/gnome/Shell/Extensions/Windows \
    --method "org.gnome.Shell.Extensions.Windows.$1" "${@:2}"
}

call List | jq -r '.[1]' | jq . > "$TMP/wins.json"

# List może nie zawierać x/y — geometria osobno przez GetFrameRect
jq -r '.[].id' "$TMP/wins.json" | while read -r id; do
  geo=$(call GetFrameRect "$id" | jq -r '.[1]' | jq -c '{x,y,width,height}')
  jq --argjson id "$id" --argjson g "$geo" \
     'map(if .id == $id then . + $g else . end)' \
     "$TMP/wins.json" > "$TMP/wins2.json" && mv "$TMP/wins2.json" "$TMP/wins.json"
done

jq . "$TMP/wins.json" > "$OUT"
echo "OK: $(jq 'length' "$OUT") okien -> $OUT"
