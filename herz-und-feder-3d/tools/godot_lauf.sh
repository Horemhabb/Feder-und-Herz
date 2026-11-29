#!/bin/bash
# Godot für Prüfungen starten, wenn mehrere Agenten zugleich arbeiten (vier Kerne für alle):
#   - höchstens GODOT_PLAETZE Läufe rechnen zugleich (Vorgabe 2), die übrigen warten in der Schlange.
#     Unter Last scheitern sonst einzelne Prüfungen, die mit dem eigenen Stand nichts zu tun haben.
#   - jeder Arbeitsordner bekommt seinen eigenen Spielstandordner (XDG_DATA_HOME), damit sich die Läufe nicht stören.
# Aufruf im Ordner herz-und-feder-3d:
#   tools/godot_lauf.sh --headless --path . --import
#   tools/godot_lauf.sh --headless --path . -- --neu --playtest --seed=1
#   tools/godot_lauf.sh --bild --path . -- --neu --fotos=1 --seed=1      (--bild: mit Bildschirm unter xvfb, für Fotos)
# Das Warten kann Minuten dauern: den Aufruf mit langer Frist starten (oder im Hintergrund).
HIER="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$(ls "$HIER"/.godot-bin/Godot_v*_linux.x86_64 2>/dev/null | head -1)}"
[ -x "$GODOT" ] || GODOT=/home/user/Feder-und-Herz/herz-und-feder-3d/.godot-bin/Godot_v4.7.2-stable_linux.x86_64
[ -x "$GODOT" ] || { echo "Godot fehlt: bash tools/hol_godot.sh" >&2; exit 2; }
export XDG_DATA_HOME="${XDG_DATA_HOME:-/tmp/godot_daten_$(echo "$HIER" | md5sum | cut -c1-10)}"
BILD=0
if [ "$1" = "--bild" ]; then BILD=1; shift; fi
PLAETZE="${GODOT_PLAETZE:-2}"
while true; do
	for i in $(seq 1 "$PLAETZE"); do
		exec 9>"/tmp/godot_platz_$i.sperre"
		if flock -n 9; then
			if [ "$BILD" = 1 ]; then
				# 9>&-: der Bildschirm-Dienst (Xvfb) darf die Sperre nicht erben, sonst hält ein verwaister Dienst den Platz besetzt
				xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver opengl3 --resolution 1280x720 "$@" 9>&-
			else
				"$GODOT" "$@" 9>&-
			fi
			exit $?
		fi
		exec 9>&-
	done
	sleep 4
done
