# Feder und Herz: Übergabeseite für Sitzungen

Kurz halten und aktuell halten. Wer hier etwas ändert, das nicht mehr stimmt, berichtigt es sofort.

## Was wo liegt

- `herz-und-feder-3d/`: **das Spiel** (Godot 4.7.2, GDScript, Renderer GL Compatibility, Web-Export ohne Threads).
- `nebelmark/`: die frühere HTML-Fassung. Nur Herkunft, nicht weiterentwickeln.
- `herz-und-feder-3d/ROADMAPS.md`: **wohin es geht**: vier Wege mit Preis und Tor, Empfehlung, offene Fragen an den Auftraggeber. Vor neuer Arbeit lesen.
- `herz-und-feder-3d/ANGRIFF_2026-12.md`: was die Prüfung des ganzen Projekts im Dezember fand, was behoben und was offen ist.
- `herz-und-feder-3d/FAHRPLAN.md`: abgelöst; gültig nur noch die Proben (Abschnitt 7) und was bewusst nicht getan wird (Abschnitt 8).
- `herz-und-feder-3d/BEFUNDE.md`: die Hinweise des Auftraggebers aus dem Spieltest vom 29.11., nach Themen geordnet, mit Stand.
- `herz-und-feder-3d/BILDWERK.md`: Bilder aus ComfyUI (Werkzeuge in `tools/bildwerk/`, laufen auf dem Windows-PC des Auftraggebers unter `C:\CF`).
- `herz-und-feder-3d/NACHTSCHICHTEN.md`: die geplanten ComfyUI-Nächte (`bildwerk.bat nacht <n>`), Befehle in Häppchen, offene Einbaustellen im Spiel.
- `herz-und-feder-3d/WERKSTATT.md`: Figurenfabrik (Blender-Python, `tools/figurenfabrik/`).
- `herz-und-feder-3d/GEGNERFABRIK.md`: vom ComfyUI-Entwurf zum 3D-Gegner (Vorlagenbogen, Bild-zu-3D, `tools/gegnerfabrik/aus_netz.py`). Bild-zu-3D ist auf der AMD-Karte noch ungeprüft.
- `herz-und-feder-3d/BEWEGUNGSWERK.md`: neue Bewegungen (CC0-Bibliothek, Umrechner in `tools/bewegung/`, fertige Sätze in `models/anim/`, eingehängt über `scripts/bewegungen.gd`).
- `herz-und-feder-3d/HERZ_UND_FEDER_V2_ROADMAP.md`: die Offensive „2.0“ (Fassungen 4.6.5 bis 4.7.1): Ausgangslage, Leitlinie „Duat“ für die Oberfläche, Entscheidungen, offene Aufgaben nach Nutzen. `ELEVENLABS_BUDGET.md`: Protokoll jeder bezahlten Bilderzeugung.
- `herz-und-feder-3d/SPEC_4.0.md`, `LIESMICH.md`: Stand der Fassung 4.0 und Verlauf.
- `herz-und-feder-3d/GESCHICHTE.md`: die Geschichte (Neufassung 4.3 als Thriller: Bauplan, Stunden, Entscheidungen, Enden); `SZENEN.md`: Drehbuch der Zwischensequenzen.

## Aufbau des Codes (`herz-und-feder-3d/scripts/`)

Alles wird im Code gebaut, `main.tscn` enthält nur einen Knoten. Seit 4.2: Hüterkämpfe in `hueter.gd` (Angriffsfolge Ansage → Ausführung → Erholung), Eigenschaften der Champions in `affixe.gd`, Körperschicht (Neigen, Haltung, Blick) in `koerper.gd`, Ragdoll und Scherben in `physik.gd`, Bewegungsprofile je Klasse in `klassen.gd › GANG`. Oberfläche seit 4.3 als Gestaltungssystem in `zier.gd` (Rahmen, Knöpfe, Kartusche, Zierleisten; Grafiken erzeugt `tools/ui/zier.py` nach `ui/zier/`, gemalte Flächen nach `tools/bildwerk/wunsch_ui.md`). Hinweise für Neulinge (Laufen, Angreifen, Beute, Feuerschalen, Pforte …) kommen aus `einfuehrung.gd` (Kennungen `ef_<id>` in `Spiel.wissen`, Schalter in den Einstellungen, Bilder später als `ui/szenen/lehr_<id>.webp`). Mauern, Türen, Säulen und Hausrat im Freiland seit 4.5 in `baukunst.gd` (dünne Mauern durch die Zellmitte, Stil je Zelle in `Karte.stil`; Nahaufnahmen mit `-- --neu --baufotos=1,3`). Kleintiere und Vögel seit 4.3 in `tiere.gd` (Gestalt), `tier.gd` (Verhalten), `tiere.gdshader` (Bewegung), Zubehör und Körperschicht der Leute in `leute.gd` (siehe `WERKSTATT.md` 3e). Das Freiland hat seit 4.4 Gelände (Dünen, Senken, Wall um die Oase, Dünen am Kartenrand) aus `gelaende.gd`: `Gelaende.hoehe(x, z)` gibt die Bodenhöhe, alles Platzierte setzt `Gelaende.auf_boden` am Ende des Aufbaus darauf; Fotos davon mit `-- --neu --fotos=1,7 --gelaende` (`--stufe=0,1,2,3` je Grafikstufe). Den Sand im Freiland rechnet seit 4.6.2 `boden.gdshader` selbst (Rippel, Dünenlicht; Korn aus `tools/sandkorn.py`), das Sandfoto `t09_sand` gilt nur noch drinnen. Wirtschaft seit 4.4: Händler mit Stand und Fenster in `haendler.gd` (Rechnung der Preise im Kopf), Beuteregeln und Mengenrechnung in `beuteplan.gd` (`-- --neu --beutemessung`), Sammlung der Fundstücke mit Gaben in `sammlung.gd`. Seit 4.4 Bäume und Sträucher in `pflanzen.gd` (Tafel aus `tools/pflanzen_tafel.py`, Wind in `pflanzen.gdshader`), Standbilder in `standbilder.gd`, Dinge der Bitten in `fundstuecke.gd`, Formen-Baukasten `gestalt.gd`, Nahaufnahmen mit `-- --neu --naturfotos=1,2`. Gemalte Bilder in der 3D-Welt (Bodenzeichen `ui/zeichen/`, Effektbilder `textures/fx/`, Friese `textures/fries/`) seit 4.3 über `zierwelt.gd`; fehlt eine Datei, bleibt es beim alten Bild. Kampfbild (Strahl des Re, Pfeile, Seelenlicht, Krüge unter Beschuss) seit 4.4 in `wirkung.gd`, Beute am Boden in `beute.gd`; Nahaufnahmen davon mit `-- --neu --klasse=<id> --wirkfotos=strahl,pfeil,tod,krug,beute` (`wirkfotos.gd`, Bilder nach `test_out/wirk/`). Nebengrüfte seit 4.6: Grabeingang und Wechsel (die Stunde wird beiseitegelegt, nicht abgebaut) in `gruft.gd`, Erzeuger `karte.gd › gen_gruft`, Türen, Sarkophage, Schrein und Krüge in `bauwerk.gd`, Fallen in `fallen.gd`, Lichtkreis der Grüfte in `dunkel.gd`; Fotos mit `-- --neu --gruftfotos`. Bildrate seit 4.6.2: was jedes Bild spart (ein Licht mit Schatten, Wirkungen ohne Schatten, ferne Teilchen ruhen, im Browser Grenze der 3D-Bildpunkte je Stufe) in `bildrate.gd`, gemessen mit `-- --neu --leistung=1 [--zerlegen] [--vergleich]` (`leistung.gd`, unter `tools/godot_lauf.sh --bild`, Ergebnis nach `test_out/leistung/`). Webfassung auf dem Prozessor seit 4.6.3: jedes Bild zerteilt in Physik, Skripte, Animationen, Videos, Skelette, Zeichnen (`rechenzeit.gd`, Zeilen `RECHENZEIT` und `RUCKLER` im Protokoll), Rechentempo und Hinweis bei Browsern ohne JIT (`webtempo.gd`, Zeile `RECHENTEMPO`), Videos im Browser als HTML-Video hinter durchsichtiger Spielfläche (`webfilm.gd`, Dateien `web/<name>.webm` und `.mp4`), Animationen und Skelette außer Sicht ruhen (`sichtruhe.gd`). Große Dateien: `main.gd` (2.900 Zeilen, soll zerlegt werden, FAHRPLAN B7), `hud.gd` (2.808 Zeilen), `foe.gd`, `orte.gd`. Texte der Geschichte: `geschichte.gd`, `stunden.gd`, `worte.gd`; Zwischensequenzen: `szene.gd` (Ablauf, Ersatz ohne Bild), Daten in `szenen.gd`, Bilder unter `ui/szenen/`, Fotos mit `-- --neu --szenenfotos --aus=/pfad`. Bewegte Bilder: Liegt zu einem Hintergrundbild ein gleichnamiges Video unter `ui/videos/` (Ogg Theora, 1280 × 720), läuft es als Schleife darüber (`Zier.video`: auf dem Titel als Schleife, in Zwischensequenzen einmal; heute `titel.ogv` und `sz_auftakt_4.ogv`). Aufbau einer Stunde seit 4.6.2 in Schritten über `aufbau.gd` (Titel ohne Welt, Tafel und Auftakt sofort, Welt dahinter, Shader vorgewärmt; messen mit `-- --neu --startmessung [--ueberspringen]`, im Browser `?startmessung`). Den Titelbildschirm (erst Vorhang, dann Wahl als Tafel am Rand) baut `titelbuehne.gd`; Oberfläche seit 4.7: Schriftrollen `Zier.schrift("text"|"kursiv"|"stark"|"zahl"|"zier"|"etikett"|"fett")`, Untergrenze der Schrift `Zier.gr`, Tastenkappen `Zier.Kappe` (Knöpfe mit „[E]“ im Text bekommen sie in `hud.gd › _kappe_an` von selbst), gemalte Bausteine aus `ui/zier/gemalt/` über `Zier.tex` (zugeschnitten mit `tools/ui/gemalt_einbau.py`), Fenster mit festem Kopf und innerem Rollbereich (`hud.gd › _sheet`, `fenster_kopf`), Fenster und Titel auf Ebene `z_index` 40 über allem aus der Leiste (Spieltest `_ueber_fenster`); Anleitung für Videos: `BILDWERK.md` 8. Die Skripte greifen über `game` (untypisiert) auf `main.gd` zu: Tippfehler fallen erst zur Laufzeit auf, darum immer den Spieltest laufen lassen.

## Prüfen

```
bash herz-und-feder-3d/tools/hol_godot.sh        # lädt Godot nach herz-und-feder-3d/.godot-bin (einmal)
cd herz-und-feder-3d
.godot-bin/Godot_v4.7.2-stable_linux.x86_64 --headless --path . --import
.godot-bin/Godot_v4.7.2-stable_linux.x86_64 --headless --path . --fixed-fps 60 -- --neu --playtest --seed=1
```

Erwartet: `SPIELTEST: … ok, 0 Fehler`, Rückgabewert 0, kein `SCRIPT ERROR` (etwa 70 Sekunden). `--fixed-fps 60` gibt jedem Bild genau 1/60 s Spielzeit und einen Physikschritt: so hängt das Ergebnis nicht an der Last des Rechners (ohne lief die Uhr der Prüfungen auf langsamen Servern der Physik davon). Prüfungen im Spieltest messen Wartezeiten darum in Spielzeit (`wait`), nicht mit `Time.get_ticks_msec`, außer wo das Spiel selbst die Wanduhr nimmt. Derselbe Test läuft in `.github/workflows/bauen.yml` bei jedem Pull Request und vor jeder Veröffentlichung. Laufen mehrere Godot-Läufe zugleich (mehrere Agenten), teilen sie sich den Spielstandordner und die vier Kerne und stören einander: dann jeden Lauf über `tools/godot_lauf.sh` starten (eigener Spielstandordner je Arbeitsordner, höchstens zwei Läufe zugleich; `--bild` für Fotos unter xvfb). Der Bosstest ist unter Last wacklig (einzelne Prüfungen scheitern, wenn mehrere Godot-Läufe zugleich rechnen): in Ruhe wiederholen, Teile mit `--nur=mahaf,koenig,…`. Die fertige Webfassung prüft `tools/browserprobe/probe.js` in Chromium (Rechner- und Handygröße, Anleitung in `tools/browserprobe/LIESMICH.md`, auf GitHub als Schritt „browser“). Weitere Läufe: `--klassentest`, `--bosstest`, `--autotest` (brauchen einen Bildschirm: `xvfb-run -a … --rendering-driver opengl3`).

## Notfall: eine kaputte Fassung ist online

Auf GitHub den zuletzt zusammengeführten Pull Request öffnen, unten **Revert** drücken, den neuen Pull Request
zusammenführen. Nach etwa zehn Minuten steht die alte Fassung wieder da (Fassung auf dem Titel prüfen). Spielstände
bleiben. Vor jeder Veröffentlichung müssen Spieltest und Browserprobe in Rechnergröße bestehen, sonst bleibt die alte
Fassung von selbst stehen.

## Regeln

- Meldetaste: **F9** (oder Menü › „Fehler melden“) speichert Foto und Angaben zur Stelle (`scripts/meldung.gd`; PC: `user://meldungen/`, Web: Download). Das Protokoll liegt dafür auf F10.

- Der Auftraggeber ist kein Programmierer und hat wenig Zeit: kleine Schritte, Deutsch, klare Anweisungen zum Ausprobieren.
- Jede Änderung als Pull Request. `main` veröffentlicht sofort auf GitHub Pages.
- Der Windows-PC lädt über `tools/sync.bat` auf den Zweig `mac-pc` hoch.
- Prompts für ComfyUI: keine Ziffern, Licht nur als Farbe, weitere Regeln in `BILDWERK.md`.
- Neue Kommentare und Texte im Spiel auf Deutsch, im Ton der vorhandenen.
- Bei jeder Änderung, die man im Spiel merkt, `Spiel.FASSUNG` (`scripts/spiel.gd`) erhöhen. Sie steht auf dem Titel und im Menü, dahinter der Bau (GitHub) oder „eigener Stand“ (PC).
