# mikowhy-shell

Snapshot i restore otwartych okien GNOME (Wayland) wokół restartu systemu
(np. po aktualizacji kernela): aplikacje, tytuły, pozycje, rozmiary, workspace.

## Wymagania

- GNOME on Wayland
- rozszerzenie [Window Calls](https://extensions.gnome.org/extension/4724/window-calls/) — D-Bus `org.gnome.Shell.Extensions.Windows`
- `jq`, `gdbus`, `gtk-launch`

Na Wayland `wmctrl` / `xdotool` / `Shell.Eval` nie mają dostępu do okien;
jedynie rozszerzenie shella może je listować i przesuwać.

## Instalacja

```bash
git clone <repo-url> ~/scripts/mikowhy-shell
chmod +x ~/scripts/mikowhy-shell/*.sh

# Window Calls: pobierz zip dla swojej wersji GNOME z EGO, potem:
gnome-extensions install --force window-calls@domandoman.xyz.shell-extension.zip
# na Wayland rozszerzenie ładuje się dopiero przy kolejnym logowaniu

# autostart restore po każdym zalogowaniu:
mkdir -p ~/.config/autostart
sed "s|@DIR@|$HOME/scripts/mikowhy-shell|" \
  ~/scripts/mikowhy-shell/autostart/restore-windows.desktop \
  > ~/.config/autostart/restore-windows.desktop
```

## Użycie

```bash
~/scripts/mikowhy-shell/save-windows.sh   # PRZED restartem
sudo reboot
# po restarcie restore odpala się z autostartu; ręcznie: ~/scripts/mikowhy-shell/restore-windows.sh
```

## Pliki

- `save-windows.sh` — `Windows.List` + `GetFrameRect` per okno → `~/.config/window-snapshot.json` (poprzedni snapshot jako `.bak`).
- `restore-windows.sh` — uruchamia brakujące apki (`wm_class` → `.desktop` → `gtk-launch`), potem `Windows.MoveResize(id, x, y, w, h)`. Okna dopasowuje po tytule, bo id zmienia się między sesjami.
- `autostart/restore-windows.desktop` — szablon autostartu (`@DIR@` = katalog repo).

## Uwagi

- Przeglądarki i VS Code mają własny restore sesji — włącz go w ich ustawieniach; może powstać dublet okna.
- Mutter sam pamięta pozycje okien per aplikacja między restartami; skrypt robi to deterministycznie dla wszystkich okien.
- Hibernacja nie zastępuje tego przy aktualizacji kernela (resume wraca do starego kernela z RAM).

## Debug

```bash
gdbus call --session --dest org.gnome.Shell \
  --object-path /org/gnome/Shell/Extensions/Windows \
  --method org.gnome.Shell.Extensions.Windows.List | jq -r '.[1]' | jq '.[0]'
gsettings get org.gnome.shell enabled-extensions   # czy Window Calls włączone
```
