# Herz und Feder · 3D-Fassung 4.0

Die zwölf Stunden der Nacht in der Spiel-Engine Godot (begonnen als Probe der ersten Stunde, „Das Tor des Westens“).
Diese Fassung ist das Spiel. Der Ordner `nebelmark/` enthält die frühere Webfassung in HTML und wird nicht weiterentwickelt.
Wohin es geht, steht in `ROADMAPS.md`, was die Prüfung vom Dezember fand, in `ANGRIFF_2026-12.md`.

## So startest du die Probe (Windows)

**Weg A: fertiges Programm.** Wenn du die Datei `HerzUndFeder-Probe.zip` bekommen hast:
entpacken, `HerzUndFeder.exe` doppelklicken. Windows warnt bei unbekannten Programmen
(„Der Computer wurde durch Windows geschützt“): „Weitere Informationen“ und dann
„Trotzdem ausführen“ wählen.

**Weg B: mit Godot.** Dauert fünf Minuten und du kannst danach selbst hineinschauen.

1. Godot 4.7 herunterladen: https://godotengine.org/download/windows/ („Godot Engine“, nicht „.NET“).
   Es ist eine einzelne Datei, keine Installation.
2. Diesen Ordner `herz-und-feder-3d` auf den PC holen (als ZIP von GitHub oder aus der Datei, die Claude geschickt hat) und entpacken.
3. Godot starten, „Importieren“ wählen, die Datei `project.godot` in diesem Ordner auswählen.
4. Beim ersten Öffnen bereitet Godot die Modelle vor (etwa eine Minute). Danach **F5** drücken.

## Mac, Windows und Web (auch iPhone)

Das Projekt hat vier Export-Voreinstellungen (`export_presets.cfg`): **macOS**, **Windows**, **Web** und Linux.

- **Automatisch:** Bei jedem Push nach `main` baut GitHub (Workflow `.github/workflows/bauen.yml`) die **Web-Fassung**
  und stellt sie auf GitHub Pages. Mac und Windows ruhen vorerst; ihre Voreinstellungen bleiben im Projekt.
- **Selbst bauen:** In Godot „Projekt → Exportieren“, Voreinstellung wählen, „Projekt exportieren“.
  Beim ersten Mal bietet Godot an, die Exportvorlagen herunterzuladen (rund 1,2 GB).
  Von der Befehlszeile: `godot --path . --export-release macOS` (oder `Windows`, `Web`). Die Ergebnisse landen in `build/`.
- **Mac:** `build/HerzUndFeder-Mac.zip` entpacken. Das Programm ist nicht bei Apple angemeldet. Beim ersten Start
  deshalb Rechtsklick auf das Programm und „Öffnen“ wählen, oder in den Systemeinstellungen unter
  „Datenschutz & Sicherheit“ auf „Dennoch öffnen“ klicken.
- **Web:** Der Ordner `build/web/` muss von einem Webserver über https ausgeliefert werden; ein Doppelklick auf
  `index.html` genügt nicht. Zum Ausprobieren am eigenen Rechner: `python3 -m http.server` in `build/web/`
  und dann `http://localhost:8000` öffnen.
- **Vollbild im Browser:** Beim Druck auf „Eintreten“ schaltet das Spiel selbst auf Vollbild (der Browser verlangt dafür
  eine Berührung). Danach schalten der Knopf „Vollbild“ (Handy) oder die Taste V um, mit Esc verlässt der Browser es wieder.
  **Auf dem iPhone gibt es für Webseiten kein Vollbild**: Dort unten auf Teilen tippen, „Zum Home-Bildschirm“ wählen und
  das Spiel vom Symbol aus starten, dann läuft es ohne Adressleiste. Die Tafel zu Beginn weist darauf hin.
- **iPhone und iPad:** die Web-Adresse in Safari öffnen und das Gerät quer halten. Auf Geräten mit Berührungsbildschirm startet es von selbst im **Handy-Modus**:
  größere Anzeige, Knöpfe für Vollbild, Beutel, Grafik, Ton und Bildrate, niedrige Grafik und geringere 3D-Auflösung.
  Finger halten heißt laufen, Gegner antippen heißt angreifen (auch ein flüchtiger Tipp), Fähigkeiten unten antippen (auch mit dem zweiten Finger im Laufen).
  Am Rechner lässt sich der Handy-Modus mit `godot --path . -- --touch` ansehen.

## Prüfläufe: Bildschirmfotos aller Stunden

`-- --neu --fotos --seed=1` legt eine neue Figur an, besucht die zwölf Stunden und speichert nach `test_out/fotos/` je Stunde zwei Bilder (`stunde_01_start.png` am Eingang, `stunde_01_rudel.png` vor dem ersten Rudel) sowie Titelbild, Fähigkeitenbaum und Tasche; am Ende steht `FOTOS: n Bilder`, der Rückgabewert ist 0 (bei Fehlern 1, ein schwarzes oder einfarbiges Bild zählt als Fehler). Eine Auswahl: `--fotos=1,5,7` oder `--fotos=3-6`. Ohne Grafikkarte, mit Software-Rendering (etwa 70 Sekunden für alle zwölf Stunden, 27 Bilder):

```
xvfb-run -a -s "-screen 0 1280x720x24" .godot-bin/Godot_v4.7.2-stable_linux.x86_64 --path . --rendering-driver opengl3 --resolution 1280x720 -- --neu --fotos --seed=1
```

Mit Grafikkarte genügt `godot --path . -- --neu --fotos`. Achtung: `--neu` löscht den eigenen Spielstand; wer ihn behalten will, setzt vorher einen eigenen Datenordner (Linux: `XDG_DATA_HOME=/tmp/fotodaten`). Bei Pull Requests läuft derselbe Lauf als Job „fotos“ in `bauen.yml`; die Bilder hängen als Artefakt „bildschirmfotos“ am Lauf.

## Steuerung

| Taste | Wirkung |
|---|---|
| W A S D oder linke Maustaste halten | laufen (steht ein Gegner in Reichweite und du tust nichts, greift die Figur von selbst an) |
| Linke Maustaste auf einen Gegner | hinlaufen und zuschlagen |
| Umschalt + linke Maustaste | auf der Stelle zuschlagen |
| 1 2 3 4 | Fähigkeiten der Klasse, gezielt auf den Mauszeiger (auf dem Handy: Knöpfe unten, sie zielen selbst) |
| Rechte Maustaste | fünfte Fähigkeit der Klasse |
| K | Fähigkeitenbaum |
| Q | Rotbier der Sachmet (heilt) |
| F | Bildrate anzeigen |
| G | Grafik hoch/niedrig (ohne Schatten und Glühen) |
| M | Ton an/aus |
| I | Tasche: Ausrüstung, Werte, Material, Aufwerten, Neuwürfeln, Grabräuber, Buch des Thot (das Spiel steht, solange sie offen ist) |
| V | Vollbild an/aus |
| E oder Eingabe | Fenster bestätigen |

## Was drin ist

- Eidträger als 3D-Figur mit ineinander überblendeten Bewegungen
- Laterne mit Schattenwurf, Fackeln, Mondlicht, Nebel
- Ruhelose, die am Boden liegen und aufstehen, wenn du näher kommst; Priester, die schießen; Mahaf als Hüter
- Mauern und Eckpfeiler, die die Figur verdecken würden, sinken in den Boden
- Steinmauern aus Sandstein mit hellem Gesims, die Gruft des Hüters aus dunklem Granit mit Feuerschalen auf den Säulen,
  Böden aus Gruftplatten, Gänge mit Wüstensand (Texturen von Higgsfield)
- Geräusche, Umgebungston und Erzählerstimme von ElevenLabs
- Tafel am Anfang, Pforte mit Bestätigung am Ende

### Aus der 2D-Fassung übernommen (Etappe 1 von 4: Gerüst)

Regeln und Zahlen stammen aus `nebelmark/src` (Daten in `scripts/daten.gd`, Figur in `scripts/spiel.gd`).
- **Startbildschirm** mit Schwierigkeit (Normal, Schwer, Albtraum), Hardcore und „Weiterspielen“.
- **Spielstand** (`user://spielstand.json`, im Browser dauerhaft gespeichert): Stufe, Erfahrung, Ausrüstung, Tasche,
  Scherben, Material, Buch des Thot, Schwierigkeit. Wie im Original beginnt eine Stunde nach dem Laden von vorn.
  Hardcore: Stirbt die Figur, ist der Spielstand sofort gelöscht.
- **Werte und Stufen**: Schaden, Leben, Rüstung, Krit, Angriffstempo, Lauftempo, Kraft je Sekunde, Dornen, Lebensraub,
  Erfahrung und Beuteglück nach den Formeln des Originals; Erfahrungskurve 60 · Stufe^1,6.
- **Gegner** nach Stunde und Schwierigkeit skaliert, Elite-Gegner (flink, zäh, rasend) mit goldenem Ring.
- **Beute**: Gegenstände in vier Seltenheiten mit 12 Affixen und 16 legendären Kräften (die für den Eidträger wirken),
  Scherben, vier Materialien, Isisblut, Seiten aus dem Buch des Thot. Truhen (Truhe, Eisentruhe, Prunktruhe) mit
  Fundfenster, zerschlagbare Fässer und Kisten, der Hüter lässt vier Gegenstände fallen.
- **Tasche**: acht Ausrüstungsplätze, Werte, Material, 32 Plätze, Vergleich mit dem Angelegten (▲), Anlegen,
  Aufwerten bis +5, Neuwürfeln eines Affixes, Wegwerfen, „Alles Gewöhnliche wegwerfen“, Grabräuber, Buch des Thot.

### Etappe 2: vier Klassen und Fähigkeitenbaum

| Klasse | Modell (KayKit) | Standardangriff | 1 · 2 · 3 · 4 · rechte Maustaste |
|---|---|---|---|
| Eidträger | Ritter mit Zweihänder | Hieb | Falkenkreis · Sturz des Falken · Eid der Maat · Blick des Udjat · Strahl des Re |
| Priester des Schu | Barbar ohne Waffe | Faustfolge, jeder dritte Schlag weiter und härter | Fäuste des Month · Schritt des Schu · Kreis des Ka · Gebs Lachen · Atem des Schu |
| Wüstenjägerin | Schurkin mit Armbrust (statt Bogen), Fuchs als leuchtender Geist | Pfeil | Neiths Fächer · Sprung der Gazelle · Upuauts Hatz · Sieben Pfeile der Sachmet · Pfeil der Neith |
| Sternleserin | Magierin mit Stab | Funke, durchschlägt einmal | Zorn des Seth · Schritt durch die Duat · Seschats Maß · Hu, das Machtwort · Fallender Stern der Nut |

- Klassenwahl auf dem Startbildschirm mit den gemalten Porträts der 2D-Fassung; Symbole der Fähigkeiten aus dem Original.
- **Fähigkeitenbaum** (K, auf dem Handy „Fähigk.“): ein Punkt je Stufe, fünf Ränge je Fähigkeit (+12 % Stärke,
  Hilfsfähigkeiten −6 % Abklingzeit), ab Rang 2 Wucht oder Eile, sechs dauerhafte Stärken, ein Schlüsselstein je
  Klasse ab 8 verteilten Punkten. Seit 3.3 als gezeichneter Baum mit drei Ästen; Umlernen kostenlos am Schrein des Thot.
- Daten in `scripts/klassen.gd`; Klassentest: `godot --path . -- --neu --klasse=jaegerin --klassentest`.

### Etappe 3: Gegner und Hüter

- Neun Gegnerarten aus der 2D-Fassung mit ihren Kampfweisen: **Irrende Ba** (leuchtende Lichter, schwärmen und beißen),
  **Tefens Brut** (Skorpione, Tiere: fliehen vor Upuauts Hatz), **Sebau-Krieger** (holen sichtbar aus: roter Kegel),
  **Sebau-Priesterin** und **Erloschene** (halten Abstand und schießen, ein gemeinsamer Schusstakt je Schwierigkeit),
  **Sebau-Koloss** (Aufschlag mit rotem Kreis), **Ruhelose** (liegen am Boden und stehen auf), **Herzlose** (schnell, glühen).
  Aussehen: KayKit-Skelette, eingefärbt; Lichter und Skorpione sind aus Grundformen gebaut.
- Rudel nach den Daten der Stunde (`scripts/stunden.gd`), Größe je Schwierigkeit, Aufstellung als Lager (mit Feuer),
  Wache, Streife, Ruhe oder Hinterhalt (unsichtbar, bis du nah bist). Sie bemerken dich mit Sichtkegel („?“, dann „!“),
  bei Schwer und Albtraum rufen sie Nachbarrudel. Nur so viele greifen zugleich an, wie die Schwierigkeit erlaubt.
- **Hüter**: Gestalt und Name aus der Stunde (in Stunde 1 Mahaf als großes Licht), Geschossring, Beschwörung von
  Dienern, Ansturm mit rotem Streifen als Ansage, unter 30 % Leben schneller.

### Etappe 4: zwölf Stunden mit generierten Karten

- Jede Stunde wird beim Betreten neu erzeugt (`scripts/karte.gd`, nach dem Kartengenerator der 2D-Fassung):
  Stunde 1 ist Freiland mit Felsen, Glasnadeln und Ruinen, die Stunden 2 bis 5 sind Dungeons
  (Felder von Wernes: Lehmruinen · König ohne Namen: Grabkammern · Rosetau: Glas · Höhle des Sokar: Höhle).
  Die Stunden 6 bis 12 nutzen Landschaft und Hüter-Gestalt einer früheren Stunde und mischen alle Rudel.
  Nach der zwölften Stunde beginnt die nächste Nacht, die Gegner werden weiter stärker.
- `scripts/welt.gd` baut daraus Böden, Mauern (unterschiedlich hoch, Reste und Türme), Hindernisse, Wandfackeln,
  Teppiche, Truhen, Fässer, Rudel und den Hüter.
- **Durchblick:** Mauern zwischen Kamera und Figur werden oberhalb der Hüfte gerastert ausgespart
  (`scripts/mauer.gdshader`), statt wie bisher abzusinken. Niedrige Mauerreste versperren nur den Weg, nicht Sicht und Geschosse.
- **Karte** oben rechts: Mauern, Rudel (gelb), wache Gegner (rot), Truhen, Pforte und Figur; im Dungeon nur, was du schon gesehen hast.
- Die **Pforte** führt in die nächste Stunde. **Stundenwahl**: im Startbildschirm (◀ ▶) und in der Tasche („Stunde wechseln“)
  lässt sich jede schon erreichte Stunde noch einmal betreten.
- Der Startbildschirm zeigt das Titelbild der Nebelmark (X01, Sandtor bei Nacht, `ui/titel.webp`) hinter einem Verlauf, wie in der 2D-Fassung.
- Die Figur wirft im Licht der eigenen Laterne keinen Schatten mehr (vorher lag ein dunkler Fleck um sie).

## Fassung 2.0

Vorbild für Licht und Stimmung sind die alten Dungeon-Spiele mit Blick von oben: kühles Grundlicht, in dem man alles
erkennt, dazu warme Lichtinseln. Alles spielt im alten Ägypten.

- **Licht und Kulisse:** Die erste Stunde war fast einfarbig dunkelblau, und Geröllhaufen verdeckten die Figur. Jetzt
  scheint draußen der Mond, jede Dungeon-Art hat ihre eigene Farbe (`LICHT` in `scripts/main.gd`), und die Kulisse ist
  ägyptisch und aus Grundformen gebaut (`scripts/deko.gd`): Obelisken mit goldener Spitze, Anubis-Wächter, sitzende
  Kolosse, Palmen, eine Oase mit Wasserbecken, Säulenstümpfe, Sarkophage, Felsen in passender Größe. Ein gepflasterter
  Prozessionsweg führt vom Start durch das Tor bis zur Kapelle des Hüters.
- **Feuerschalen:** In jeder Stunde stehen erloschene Feuerschalen. Wer sie berührt, entzündet sie mit dem Funken des Re:
  Die Gegend wird hell, die Karte deckt sich auf, die Figur heilt etwas. Brennen alle, ist der Hüter geschwächt.
- **Schreine:** Sachmet (Schaden), Thot (Erfahrung), Isis (Heilung), Bastet (Tempo), Hathor (Fundchance) geben für
  eine Weile ihren Segen.
- **Seelenkrüge:** In ihnen schlagen die Herzen, die der Sammler genommen hat. Freilassen oder plündern.
- **Herzwaage:** Das Spiel heißt „Herz und Feder“, und jetzt wiegt es auch. Entscheidungen, Feuerschalen und Krüge machen
  das eigene Herz leichter (Maat) oder schwerer (Isfet). Ein leichtes Herz lässt die Laterne weiter leuchten und bringt
  mehr Erfahrung, ein schweres schlägt härter zu und findet mehr Scherben. Die kleine Waage über der Leiste zeigt den Stand.
- **Quests und Gespräche:** Am Eingang jeder Stunde wartet eine Figur (Senu am Tor, die Schnitterin Merit, der Schreiber
  Chaemwese, ein erloschener Stern, der alte Richter, Isis, Selket …), erzählt ihren Teil und bittet um ein Fundstück.
  Wer es findet, entscheidet, was damit geschieht. Das Questbuch oben links führt die Aufgaben der Stunde.
- **Geschichte:** Der Laternenträger ist im Herbst gestorben und weiß es nicht. Der Sammler war einer der 42 Richter und
  hat die Waage aus Mitleid angehalten. Nach der fünften Stunde wird das eigene Herz als erstes wieder gewogen, am Tor
  des Ostens fällt das Urteil: drei Enden je nach Herz. Texte in `scripts/geschichte.gd`.
- **Oberfläche:** Lebens- und Kraftkugel wie in der 2D-Fassung (`scripts/kugel.gd`), Fähigkeiten dazwischen in einer
  Leiste mit Bronzerand, Zierschrift Cinzel und Textschrift EB Garamond (beide frei, OFL, `ui/fonts/`).
- **Musik:** je ein eigenes Stück für die Stunden 2 bis 5; die Stücke einer Stunde wechseln sich alle anderthalb Minuten ab.
- Logik der Orte und Aufgaben: `scripts/orte.gd`. Der Spieltest prüft sie mit.

### Fassung 2.1: Rückmeldung vom Mac

- **Symbole der Fähigkeiten neu gezeichnet** (`scripts/glyphen.gd`): goldene Hieroglyphen auf Steintafeln in der Farbe der
  Klasse (Lapislazuli, Türkis, Karneol, Amethyst). Jedes Zeichen lehnt sich an ein echtes an: Flügelsonne, Udjat-Auge,
  Feder der Maat, Aton mit Strahlenhänden, Wappen der Neith, Schakal des Upuaut, Seth-Tier, Stern im Kreis (Duat),
  Zeichen der Seschat, Mund (Hu), Arme des Ka, Segel (Atem), Land mit drei Körnern (Geb).
- **Fähigkeiten:** größere Symbole mit Namen darunter. Die Figur beginnt mit zwei Fähigkeiten und
  lernt die übrigen mit den Stufen 2, 3 und 5 (`Klassen.UNLOCK`). Jede neue Fähigkeit und jeder Aufstieg wird mit
  Symbol, Name und Erklärung in der Bildmitte angekündigt (`Hud.announce`). Sind Punkte frei, pulsiert ein goldener
  Knopf über der Leiste und öffnet den Fähigkeitenbaum.
- **Musik:** gut 7 dB leiser als zuvor, weicht weitere 9 dB zurück, solange die Erzählstimme spricht, und spielt nicht mehr
  pausenlos: Nach 75 Sekunden blendet sie aus, 40 Sekunden bleibt es still (nur Wind und Raum), dann setzt das nächste
  Stück ein (`scripts/sfx.gd`, Werte `MUS_…`). Im Hüterkampf läuft sie durch.
- **Leute und ihre Sorgen:** In jeder Stunde steht am Eingang ein gewöhnlicher Mensch mit einem gewöhnlichen Kummer:
  Der Hirte Djau sucht seine drei Schafe, die Bäuerin Ipi ihre Saatsäcke, der Steinmetz sein Werkzeug, die Wasserträgerin
  ihre Krüge, ein Kind seine Kätzchen (`Geschichte.LEUTE`, zwölf Stück). Wer alle drei findet und zurückkommt, wird belohnt.
- **Wegsuche repariert:** Stand die Figur oder ein Gegner dicht an einer der neuen Requisiten, fand die Wegsuche keinen
  Weg (die Zelle galt als belegt). Sie weicht jetzt auf die nächste freie Zelle aus (`main.gd › _free_cell`).
- Die Aufgaben im Questbuch sind schlichter benannt (Der Hüter, Feuerschalen, Seelenkrüge).

### Fassung 2.2: Look und Gefühl (Pfad 1)

- **Papyrus:** Alle Fenster sind beschriebene Papyrusblätter (`ui/papyrus.webp`, erzeugt mit `tools/papyrus.py`: gekreuzte
  Faserlagen, ausgefranster Rand). Die Schrift ist Tinte, Überschriften stehen in rotem Ocker wie die Rubriken der
  Schreiber. Auch das Questbuch und die Ankündigungen sind Papyruszettel. Dunkle Einlagen (Felder für Gegenstände)
  behalten helle Schrift. Die Umfärbung macht `Hud._ink_all` für alles, was auf einem Blatt in `Hud.papier` liegt.
- **Schrift:** Almendra (Text), Almendra fett (Titel), Almendra SC (Stempel). Eine mit der Feder geschriebene Schrift, frei (OFL).
- **Zwischenbilder:** Die Physik rechnet 60-mal je Sekunde, viele Bildschirme (auch am Mac) zeigen 120 Bilder. Ohne
  Zwischenbilder ruckelte jede Bewegung. Jetzt eingeschaltet (`physics/common/physics_interpolation`) für Figur, Gegner,
  Geschosse und Fuchs; die Kamera folgt dem geglätteten Ort der Figur.
- **Kamera:** gedämpft, blickt ein Stück in Laufrichtung voraus, schwenkt beim Erwachen des Hüters kurz zu ihm und
  öffnet im Hüterkampf den Blick.
- **Ausweichschritt:** Leertaste (am Handy ein Knopf unten rechts): kurzer Satz in Laufrichtung, einen Moment unverwundbar.
- **Kampfgefühl:** halber Ausfallschritt in jeden Nahkampfhieb; Besiegte bleiben kurz liegen und versinken dann.
- **Bildwirkung:** Vignette (der Bildrand dunkelt ab), Staub im Laternenlicht.
- Geprüft und verworfen: Eckenverschattung (SSAO). Mit derselben Karte (`-- --seed=4242`) verglichen, ergab sie im
  Web-Renderer keinen sichtbaren Unterschied.

### Fassung 4.8.2: Keine Durststrecken

- **Ausrüstung kommt verlässlich:** Das erste Teil fällt spätestens beim dritten Gegner, danach spätestens nach 8, mit vier
  angelegten Teilen nach 18 Gegnern ohne Fund. Es ist mindestens magisch und für deinen schwächsten Platz. Vorher ergaben alle
  90 gewöhnlichen Gegner der ersten Stunde zusammen im Mittel ein halbes Teil (`beuteplan.gd › DURST_…`).

### Fassung 4.8.1: Die ersten Minuten

- **Schneller im Spiel:** Die Tafel der Stunde erklärt keine Begriffe mehr, sie nennt nur, was neu im Lexikon steht. Vor
  der ersten Stunde entfällt die Akttafel; an den anderen Aktanfängen kommt sie erst nach dem Namen der Stunde.
- **Niemand fällt dir ins Wort:** Wer am Eingang um Hilfe bittet (in der ersten Stunde Djau), wartet, bis du ihn ansprichst: Taste E,
  antippen oder A. Die Figur, die die Geschichte trägt (Senu), spricht dich weiter von selbst an.
- **Hinweise:** Jeder kommt höchstens zweimal, wenn du ihn lesen konntest, sonst höchstens viermal. Lange Erklärzeilen
  brechen um und bleiben über der Leiste.
- **Handy:** Die Hüterleiste lässt „Menü“ frei, „Ausweichen“ liegt über der Kraftkugel statt darauf, der Satz zur Steuerung
  geht nach den ersten Kämpfen.
- **Kampf:** Geschosse der Gegner glühen in der Farbe des Schützen und ziehen einen Schweif. Die Beute des Hüters springt
  vor die Pforte, der Figur entgegen, statt in ihr zu verschwinden.
- **Bild:** In den Szenen mit dem Hüter verdeckt kein Kampfzeichen mehr die Gestalt, und er blickt her. Im Auftakt steht deine
  Figur ruhig da. Der Schaukasten ist vom Titel ins Menü gezogen.

### Fassung 4.8.0: Was die Waage misst, und wer da spricht

- **Die Waage misst Entscheidungen:** Schalen, Krüge, Bitten und Nebengrüfte wiegen je Stunde zusammen höchstens 4 (die
  leichteste Entscheidung wiegt 8). Neuladen füllt das nicht noch einmal, und eine vollendete Stunde wiegt beim Wiederholen
  nur noch durch ihre Entscheidung. Alte Spielstände laden weiter, die Erklärung an der Herzwaage sagt, was gilt.
- **Hüter sprechen für sich:** Ab der sechsten Stunde leihen Hüter ein Kampfmuster, aber nicht mehr dessen Sätze. Phasen,
  Ansagen und die Zeile unter der Leiste stehen je Stunde in `hueter.gd › EIGEN`. Die Mechanik ist unverändert.
- **Drei Widersprüche:** Niemand spricht mehr vom Herbst (es ist eine einzige Nacht). Die Tafel der fünften Stunde sagt, dass
  Nebets Krug aus der Tasche fort ist. Nach der fünften Stunde hält Thot nur die Laterne gegen die Feder: eine Vorprüfung,
  das Herz bleibt bis zum Tor des Ostens darin.

### Fassung 4.7.2: Verlässlich und mit Dank

- **Spielstand mit Netz:** Neben dem Stand liegt immer der Stand davor. Ist der neue nicht zu lesen (Absturz beim
  Schreiben), springt der alte ein; der kaputte wird beiseitegelegt, nie überschrieben.
- **Laufend gespeichert, wirklich:** Erfahrung, Scherben und Herzwaage werden alle 20 Sekunden gesichert, dazu beim
  Öffnen des Menüs, beim Schließen und wenn das Fenster in den Hintergrund geht. Eine gefallene Hardcore-Figur bleibt gefallen.
- **Hält an, wenn du wegsiehst:** Klickst du in ein anderes Fenster oder wechselst den Tab, geht das Menü auf und das
  Spiel steht. Am Handy geschieht das beim Verlassen der App oder des Tabs.
- **Nebengruft:** Beginnst du die Stunde neu, ist auch die Gruft wieder ganz da: Die Krüge fragen erst, wenn der
  Krugträger gefallen ist, und sein Schacht öffnet sich jedes Mal. Unten hört niemand von oben mehr zu, beim Hinabsteigen
  geht kein Fenster auf, und besuchte Grüfte belegen nach der Stunde keinen Speicher mehr.
- **Fenster:** Beim Lohn des Aktes nehmen Esc und B nichts mehr weg. In Gesprächen heißt B am Gamepad „später“, wie Esc.
  Die Pforte wartet, bis die Szene nach dem Hüter vorbei ist.
- **Beute und Kampf:** Der Sonnenrichter fällt wieder, wenn du ihn liegen gelassen hast. Das besondere Stück des Händlers
  bleibt nach dem Laden dasselbe. Nach einer Niederlage beginnt der König ohne Namen den Kampf wirklich von vorn.
- **Menü › „Mitwirkende und Lizenzen“:** Dank und Pflichthinweise (Gomo Sounds, Godot, Schriften). Ganze Übersicht samt
  offener Fragen: `LIZENZEN.md`.

### Fassung 4.7.1: Klassenwahl mit Fähigkeitszeichen

- Auf dem Titel zeigt jede Klasse ihre fünf Fähigkeiten als Zeichen statt einer Zeile mit Namen.
- Nach der Gegenprüfung in 4.6.5 bis 4.7.0 nachgebessert: Die Knöpfe der Pforte stehen am Handy fest im Bild, der Einführungshinweis steht am Handy oben
  mittig, die Lebenskugel schlägt und pulsiert nur noch bei wenig Leben, die Waage wiegt in Nacht 2 neu.

### Fassung 4.7.0: Oberfläche „Duat“ (Offensive 2.0)

- **Lesbar:** neue Schriften (Almendra nur für Titel, Alegreya für Text, Alegreya Sans für Etiketten), keine Schrift
  unter 15 Einheiten am Rechner und 17 am Handy. Leiste unten ohne Namenszeile, mit Tastenkappen und Restsekunden,
  Vorgabe 90 %.
- **Ruhiger:** Basalt statt Fell als Fenstergrund, weniger Gold, gemalte Kugelfassung, Flügelsonne, Tonsiegel,
  ägyptische Gegenstandsbilder, eigene Bilder für Pforte und Niederlage (ElevenCreative, siehe `ELEVENLABS_BUDGET.md`).
- **Bedienbar:** Kurzknöpfe oben rechts, Einführung unten mittig, ein Hinweis zur Zeit, Fenster passen ins Bild und
  rollen innen, Fenster und Titel liegen über allem.
- **Kleiner:** `index.pck` 48 statt 79 MB (Szenen und Porträts verlustbehaftet).
- **Geprüft im Browser:** `tools/browserprobe/` startet die fertige Webfassung in Chromium, in Rechner- und Handygröße.
- Ganze Übersicht: `HERZ_UND_FEDER_V2_ROADMAP.md`.

### Fassung 4.0.6: Symbole in der Richtung „Magie“
- Alle 31 Symbole neu gerendert: Das Zeichen glüht von innen auf fast schwarzem, ruhigem Grund (kein Strahlenkranz,
  nur wenige Funken). Weiche, dünne Konturen, Licht und Volumen auf den Flächen, damit es nicht nach Comic aussieht.
  Der Rahmen ist eine dünne Goldlinie, der Schein trägt die Klassenfarbe.
- Erzeugt mit `tools/symbole/wand/magie.py` (die Reliefs der Fassung 4.0.5 kann `relief.py` weiterhin erzeugen).
- Neu: `tools/bildkatalog/` mit 54 fertigen Prompts für Bild-KI (Fähigkeiten, Baum, Lexikon), noch nicht benutzt.

### Fassung 4.0.5: Neue Symbole als bemaltes Relief
- Alle 31 Symbole (Fähigkeiten, Schlüsselsteine, dauerhafte Stärken, Rotbier) neu gezeichnet, im Stil ägyptischer
  Wandmalerei: Ägyptisch Blau, Malachitgrün, Rot- und Gelbocker, schwarze Kontur. Die Zeichen stehen als bemaltes Relief
  aus dem Sandstein, mit Licht, Schlagschatten, Blattgold und einem Schein dahinter. Der Rahmen ist aus Gold, das Band
  darin trägt die Farbe der Klasse.
- Jedes Bild zeigt, was die Fähigkeit tut (fünf Pfeile im Fächer, Risse in der Erde, Sternentor der Duat …).
- Gesperrte Fähigkeiten sind jetzt grau wie verblasste Farbe, statt fast schwarz: Man erkennt, was kommt.
- Erzeugt mit `tools/symbole/wand/relief.py` (Zeichen in `zeichen.py`, braucht `pip install cairosvg`).

### Fassung 4.0.4: Kleinere Leiste

- Die Leiste unten (Lebens- und Kraftkugel, Fähigkeiten) ist am Rechner von Haus aus auf 75 % verkleinert und sitzt weiter am unteren Rand. Menü › Einstellungen › „Leiste unten“ wechselt zwischen 60, 75, 90 und 100 %. Am Handy bleibt sie fingergroß.

### Fassung 4.0.3: Neue Fassungen kommen an, vier Grafikstufen, ehrliche Messung

- **Warum Verbesserungen nicht ankamen:** Der Web-Export legt einen Service Worker an, der Seite, Programm und Spieldaten im Zwischenspeicher hält und von dort ausliefert. Eine neue Fassung kam erst an, wenn alle Tabs des Spiels geschlossen waren. Jetzt ersetzt `web/dienst.js` diesen Service Worker beim Bauen (er speichert nichts und leert die alten Speicher), und die Startseite prüft vor dem Start selbst, ob etwas Altes vorliegt, räumt es ab und lädt einmal neu. Die Ladeseite zeigt die Fassung. **Wer noch eine alte Fassung sieht:** einmal `…/Feder-und-Herz/?neu=1` öffnen.
- **Ehrliche Messung:** Das Protokoll maß die Bildzeit über „delta“, das die Engine bei acht Physikschritten (133 ms) kappt. Jedes langsame Gerät sah deshalb nach „7 Bildern/s“ aus. Jetzt misst es die echte Zeit und nennt, wie viel davon als Zeitlupe verloren geht, dazu die Physikschritte je Bild.
- **Vier Grafikstufen** (Menü › Einstellungen › Grafik; G wechselt zwischen Hoch und Niedrig): Hoch · Niedrig (ohne Schatten, Glühen, Dunst; 3D 70 %, 8 Lichter) · Sparsam (3D 50 %, 5 Lichter, einfache Bildpunktdichte) · Minimal (3D 35 %, 3 Lichter). Die Automatik geht bei unter 30 Bildern/s eine Stufe hinunter, unter 14 gleich zwei, und merkt sich die Stufe über die Stunden.
- **Nur die nächsten Lichter brennen** (14, 8, 5 oder 3 je nach Stufe); vorher bis zu 50 im Umkreis.
- **Einfache Bildpunktdichte ab „Sparsam“:** Auf Bildschirmen mit 150 % oder 200 % Skalierung und auf Handys zeichnet das Spiel sonst das 2- bis 9-Fache an Bildpunkten, auch für die Oberfläche.
- **Messung** (`-- --neu --mess`): schaltet Teile des Bildes nacheinander ab und misst die Bildzeit.
- **Befund im Prüfbrowser ohne Grafikkarte:** etwa 7 Bilder/s, gleich ob mit oder ohne 3D-Welt; selbst mit einem Viertel der Bildpunkte nur 13. Ohne Grafikkarte ist das Spiel nicht flüssig zu bekommen; es erkennt den Fall und sagt, wie man die Hardwarebeschleunigung einschaltet.

### Fassung 4.0.2: Grafikkarte erkennen, Grafik-Automatik in Stufen

Anlass: das erste Protokoll eines Spielers. Konstant etwa 135 ms je Bild (7 Bilder/s), schon auf dem Startbildschirm, während die Skripte nur wenige Millisekunden brauchten. Genau dieses Bild zeigt ein Browser, der ohne Grafikkarte zeichnet (Software-Grafik, z. B. SwiftShader): Im Prüfbrowser hier, der so zeichnet, kam Fassung 3.0 auf 2,4 und die jetzige auf etwa 6 Bilder/s.
- **Echte Grafik im Protokoll:** Im Browser steht jetzt der echte Name der Grafik (über `WEBGL_debug_renderer_info`), dazu Pixeldichte, Kerne, Bildschirm und Browser. Zeichnet er ohne Grafikkarte, steht das als Warnung im Protokoll, das Spiel stellt sich sofort auf „Sparsam“ und sagt in einem Hinweis, wie man die Hardwarebeschleunigung einschaltet.
- **Grafik-Automatik in Stufen:** Hoch → Niedrig (ohne Schatten, Glühen, Dunst; 3D-Auflösung 70 %) → Sparsam (3D-Auflösung 50 %). Sie greift auch auf dem Startbildschirm, wenn die Bildrate drei Sekunden unter 30 liegt, und schreibt jeden Schritt ins Protokoll. Wer G drückt, entscheidet selbst.
- **Hinter fast dunklen Fenstern** (Startbild, Tafeln, Tasche, Baum, Karte, Menü) wird die 3D-Welt nicht mehr gezeichnet.
- Jede Leistungszeile nennt die 3D-Auflösung.

### Fassung 4.0.1: Protokoll, Bau-Prüfung, weniger Last

- **Protokoll** (`scripts/protokoll.gd`, eigener Autoload): Jede Spielsitzung schreibt eine Datei nach `user://protokoll/` (die letzten acht bleiben). Darin: Rechner, Browser, Grafikkarte und Fenster; jede betretene Stunde mit Planungs- und Bauzeit; alle fünf Sekunden Bildrate, schlechtestes Bild, Zahl der Ruckler (über 50 ms), Zeichenaufrufe, Dreiecke, Gegner, eingeschaltete Lichter und Raumklänge sowie die Rechenzeit je Teilsystem (Gegner, Held, Leben, Orte, Klang, Karte, Oberfläche, Beute, Kamera) mit Spitzenwert; jeder grobe Ruckler (über 120 ms) mit Ort; alle Fehler und Warnungen der Engine und der Skripte. **Abrufen:** Taste F10 oder Menü › Einstellungen › Protokoll. Im Browser wird die Datei heruntergeladen, auf dem Rechner öffnet sich der Ordner.
- **Bau-Prüfung jeder Stunde** (steht im Protokoll): Kulisse, die in Mauern ragt, Gegner und Orte in Mauern. Gefunden und behoben: Palmen und Kolosse wuchsen an Mauern und Türme neben Palmen (die Wedel steckten in der Mauer); in runden Räumen lag ein Rudelplatz in der Ecke außerhalb des Raumes, also in der Mauer; Gegner, die beim Verteilen in eine Mauer fallen würden, rücken jetzt auf die nächste freie Zelle. Stunden 1–5 und 9 mit zwei Seeds: 0 Auffälligkeiten.
- **Weniger Last:** Von den Raumklängen (Fackeln, Becken, Schreine, Krüge …) spielen nur noch die sechs nächsten in Hörweite; im Browser entpackt sonst jede laufende Ogg-Schleife ihren Klang auf dem einzigen Faden des Spiels. Lichter brennen nur bis 32 m um die Kamera (vorher 44 m). Leute werfen keine Schatten mehr und werden bis 26 m gezeichnet. Die Grafik schaltet von selbst auf „Niedrig“, wenn die Bildrate drei Sekunden unter 40 liegt (vorher 28).
- **Messung ohne Grafik** (`-- --neu --mess`): Die Skripte brauchen hier etwa 4 bis 5 ms je Bild für alles zusammen; das Ruckeln entsteht also beim Zeichnen. Wo genau, zeigt erst das Protokoll vom eigenen Gerät.

### Fassung 4.0: Der erste Akt

**Teil a: Akt 1 mit Endgegner**
- **Akte:** Die zwölf Stunden sind in drei Akte geteilt (Der Abstieg 1–4, Die Wahrheit 5–8, Der Morgen 9–12). Zu Beginn jedes Aktes steht groß, wohin er führt (`Stunden.AKTE`).
- **Der Stumme Türhüter in drei Phasen** (Stunde 4, `Foe._tuerhueter`): Phase 1 am Tor mit Geschossringen, Ansturm und einem Stampfer, den ein roter Kreis ankündigt und der fast alles Leben nimmt, wenn man nicht heraustritt. Bei zwei Dritteln hebt er einen Schild und ruft die Erloschenen von den Wegen, in Wellen auch danach (Phase 2). Bei einem Drittel zerbricht das Tor: Es wird dunkel, nur die Laterne brennt, und Sterne fallen, einer genau auf dich (Phase 3). Nach drei Minuten Kampf packt ihn die Wut. Feuerschalen und Entscheidungen schwächen ihn höchstens um ein Fünftel.
- **Niederlage im Kampf mit einem Hüter:** Man beginnt direkt vor seiner Arena neu. Der Türhüter beginnt dann ebenfalls von vorn, mit vollem Leben, und das Licht kehrt zurück.
- **Ende des ersten Aktes:** eine Tafel mit Rückblick (Zeit, Rückschläge, Herz) und dem Lohn: ein legendäres Stück zur Wahl aus drei, die man noch nicht trägt.
- **Test:** `godot --path . -- --neu --bosstest` (12 Prüfungen: Phasen, Schild, Wellen, Dunkelheit, Sterne, Neubeginn vor der Arena, Lohn).

**Teil b: Schwierigkeit und klügere Gegner**
- **Ein Viertel schwerer auf jeder Stufe**, auch auf „Normal“: Leben und Schaden aller Gegner ×1,25 (`Foe.HAERTER`).
- **Klügere Gegner:** Nahkämpfer kreisen ein (jeder nimmt eine eigene Seite, statt in einer Reihe anzulaufen); mit wenig Leben weichen sie einmal kurz zurück und kommen dann wieder.
- **Eigenheiten je Akt** (stehen auf der Akttafel): Akt 1 – wird ein Rudel wach, ruft es die Nachbarn, auch auf „Normal“; Akt 2 – Gegner, die vier Sekunden nicht getroffen werden, heilen 2 % je Sekunde; Akt 3 – Gegner sind 12 % schneller.
- **Schwierigkeit nachträglich wechseln:** Menü › Einstellungen › Schwierigkeit. Der Wechsel gilt ab der nächsten Stunde (oder wenn man eine Stunde neu betritt).

**Nachbesserung nach Prüfung**
- **Türhüter nachgestimmt nach einer Duell-Messung** (`-- --autotest --neu --stunde=4 --duell`: Stufe 7–8, gewöhnliche Ausrüstung der Stufe, Start vor der Arena; der Bot tritt aus roten Kreisen). Mit dem Leben eines gewöhnlichen Hüters fiel er in 45 Sekunden, ohne dass der Bot je fiel. Jetzt: 2,2-faches Leben, 1,7-facher Schaden, dichtere Geschossringe und Sterne, größere Wellen, Wut nach 150 s. Ergebnis über drei Seeds: zweimal ohne Niederlage gewonnen, einmal fünf Niederlagen vor dem sechsten Versuch; zusammen 5 von 8 Versuchen verloren (Ziel war etwa zwei von drei). Die Streuung zwischen den Seeds ist groß.
- **Lohn am Aktende:** Die Pforte fragt erst, wenn der Lohn gewählt ist. Er wird je Akt und Nacht nur einmal vergeben (wer Stunde 4 wiederholt, bekommt ihn nicht noch einmal).
- **Neuversuch beim Türhüter:** Was er gerufen hat, vergeht mit dem Versuch; die Schwächung durch Feuerschalen bleibt erhalten.
- **Rückkehr am Feuer:** nur an Schalen außer Sichtweite der Rudel (18 m), damit man nicht neben Wachen erwacht.
- **Schwierigkeit im Menü:** Der Text sagt jetzt richtig, was sofort wirkt (Verhalten) und was ab der nächsten Stunde (Leben, Schaden).

**Teil c: Gamepad am Rechner**
- Linker Stick: laufen · rechter Stick: zielen (sonst zielt alles auf den nächsten Gegner) · A gehalten: angreifen, A neben jemandem: sprechen · B: ausweichen · X, Y, LB, RB: Fähigkeiten 1 bis 4 · RT: Fähigkeit der rechten Maustaste · LT: Rotbier · Start: Menü · Zurück: große Karte · Steuerkreuz hoch: Fähigkeitenbaum, runter: Tasche.
- In Fenstern: A bestätigt (bzw. erste Antwort), X und Y wählen die zweite und dritte Antwort, B schließt. Im Baum wählt das Steuerkreuz links/rechts einen Knoten, A lernt ihn.
- Nach einer Niederlage verklingen angefangene Rufe der Rudel (sonst weckten sie nach der Rückkehr noch Nachbarn).
- **Noch nicht mit dem Gamepad:** die Klassenwahl auf dem Startbildschirm, die Tasche und die Einstellungen im Menü (dafür braucht es Maus oder Finger).

### Fassung 3.4: Größere Stunden, Rückkehr am Feuer, die große Karte

- **Doppelte Fläche für Akt 1:** Die Stunden 1 bis 4 haben 74 × 56 Zellen (etwa 148 × 112 m) statt 52 × 40. Was eine Stunde füllt, wächst mit der Fläche: im Dungeon doppelt so viele Räume (und damit Rudel, Truhen, Teppiche), im Freiland doppelt so viele Bauten, Rudelplätze, Felsen, Palmen und Türme, zwei Oasen statt einer und zwei Wehrmauern, die die Stunde in Abschnitte teilen. Dazu fünf zusätzliche Orte (drei Feuerschalen, ein Krug, ein Schrein). Stunde 1 hat jetzt rund 97 Gegner statt 55, Stunde 2 rund 52 statt 20. Die Stunden ab 5 bleiben vorerst, wie sie sind (`Karte.groesse`).
- **Rückkehr am Feuer:** Nach einer Niederlage erwacht man an der nächsten entzündeten Feuerschale, an der kein Gegner wartet (sonst am Eingang). Ein Hinweis und ein eigener Klang sagen, wo.
- **Große Karte:** Tab (am Handy: die kleine Karte antippen) zeigt die Karte der Stunde groß, mit Legende: Feuerschalen (gefüllt = Rückkehrpunkt), Schrein des Thot, Werkstatt, Rudel, Fundstück, Pforte. Im Dungeon nur, was man schon gesehen hat. Die Tasche liegt seitdem nur noch auf I.
- **Leistung:** Die Kamera sieht so viel wie vorher; die Zeichenaufrufe in Stunde 1 liegen weiter zwischen etwa 375 und 475. Der Aufbau der Welt dauert wenige Sekunden.

### Fassung 3.3: Ein Baum, der wie ein Baum wächst

- **Der Fähigkeitenbaum ist ein Baum** (`scripts/baum.gd`, Daten in `Klassen.baum`): unten der Stamm, darüber drei Äste mit eigenem Thema (Eidträger: Klinge, Licht, Eid · Priester: Faust, Atem, Ka · Jägerin: Fächer, Neith, Sachmet · Sternleserin: Gewitter, Sterne, Wort). 23 Knoten je Klasse: fünf Fähigkeiten (rund, mit ihrem Relief), an jeder die Blätter Wucht und Eile, sechs dauerhafte Stärken (Rauten) und der Schlüsselstein oben am mittleren Ast. Zwei Querverbindungen lassen andere Wege zu.
- **Lernregel:** Ein Knoten lässt sich nur lernen, wenn ein Nachbar schon gelernt ist. Die beiden Fähigkeiten der Stufe 1 hängen am Stamm; jede spätere ist auf ihrer Stufe über reine Fähigkeitswege erreichbar, Stärken kosten also keinen Umweg. Gelernte Äste leuchten golden, lernbare Knoten atmen in Türkis.
- **Bedienung:** Knoten antippen oder anklicken; daneben (am Handy darunter) steht, was er tut, und direkt unter dem Knoten erscheint ein Knopf „Lernen“ oder „Steigern“. Die Leiste zeigt bei Fähigkeiten, zu denen noch kein Weg führt, „WEG FEHLT“.
- **Schrein des Thot:** steht in jeder Stunde nahe am Eingang. Dort wischt Thot die Tafel glatt: alle Punkte zurück, kostenlos, danach öffnet sich der Baum. Woanders gibt es kein Umlernen mehr. Der Erfahrungssegen, den bisher ein Schrein des Thot gab, kommt jetzt von Seschat.
- **Alte Spielstände:** Hängt alles Gelernte über gelernte Knoten am Stamm, bleibt der Baum, wie er war. Sonst gibt es alle Punkte zurück und einmal einen Hinweis.
- **Noch nicht:** Der Ausbau auf 25 bis 35 Knoten (neue Verstärkungen und Stärken) folgt im zweiten Schritt, weil er Balancearbeit für vier Klassen braucht.

### Fassung 3.2: Eine Welt, in der jemand wohnt

- **Leute unterwegs** (`scripts/leben.gd`): drei bis acht je Stunde, aus Mann, Frau und Alter mit leicht abgetönter Tracht. Sie gehen Wege ab, bleiben stehen, setzen sich, schauen dem Helden nach und sagen beim Vorbeigehen einen Satz als Sprechblase (25 Sätze, nie zwei Blasen zugleich). Wer sie sind, bleibt offen. Sie sind unverwundbar; wird in ihrer Nähe gekämpft, rennen sie davon und gehen danach ihrer Wege. Läuft man in jemanden hinein, tritt er zur Seite. Die drei Figuren haben dafür in der Figurenfabrik Gehen, Laufen, Sitzen und Aufheben bekommen.
- **Kleine Bitten:** Etwa jede fünfte Person hat etwas verloren (einen Kamm, eine Schöpfkelle, ein Amulett, einen Pinsel, ein Sistrum, Lotossamen). Sie wartet an ihrem Platz, ein grünes Anch über dem Kopf. Mit E oder Antippen sagt sie, was fehlt; das Stück liegt an einem stillen Ort und steht dann im Questbuch. Zurückgebracht gibt es Splitter, Erfahrung und ein etwas leichteres Herz.
- **Kleintiere:** Skarabäen, Wüstenmäuse, Eidechsen (im Freiland, in Ruinen und Glas), Esel und kreisende Falken unter freiem Himmel, Fledermäuse unter Dächern, Fische in jedem Becken (ab und zu springt einer). Alle aus Grundformen gebaut, jedes unter 400 Dreiecken; sie weichen aus, wenn man ihnen zu nahe kommt.
- **Pflanzen:** Papyrus rings um die Becken, Lotos auf dem Wasser, Grasbüschel im Freiland und in Ruinen, als MultiMesh gezeichnet.
- **Fundstücke:** drei bis vier je Stunde an stillen Orten, mit einem pulsierenden Glanz: Uschebti, Herzskarabäus, Kanopenkrug, Papyrusrolle, Anch, Salbgefäß, Udjat-Auge, Bronzespiegel. Im Vorbeigehen aufgehoben, mit einem Satz dazu, was es ist; dazu Splitter und etwas Erfahrung.
- **Wegsuche:** Ein Hindernis sperrt jetzt jede Zelle, deren Mitte unter ihm liegt (vorher nur die Zelle seiner Mitte). Ein Felsblock auf der Grenze zweier Zellen ließ den Weg durch sich hindurchlaufen; Gegner und der Testbot liefen dagegen fest. Der Bot besiegt in Stunde 1 jetzt alle 55 Gegner (vorher blieb er nach 11 stehen) und meidet Gegner, zu denen kein Weg führt.
- **Leistung:** Leute werden nur bis 32 m gezeichnet, Tiere und Funde bis 46 m. Mit niedriger Grafik gibt es etwa halb so viele. In Stunde 1 kostet das rund 25 Zeichenaufrufe mehr (etwa 9 %).

### Fassung 3.1: Die Pforte, die Stimme und der Klang der Nacht

Erste Etappe des großen Wurfs nach dem Fragebogen (siehe `SPEC_4.0.md`).

- **Die Pforte ist neu.** Ein Pylon in Stein und Farbe der Stunde: zwei Türme mit Hohlkehle und Goldband, geflügelte Sonnenscheibe, Fries aus Zeichen, zwei Anubis-Wächter. Im Durchgang liegt ein gemalter Blick in die nächste Stunde (Himmel, Hügel, Sterne, ziehender Nebel, ein Licht in ihrer Farbe). Wenn der Hüter fällt, bebt der Boden, Sand rieselt, die Pforte steigt aus dem Boden, und die Kamera schaut hin. Am Ende eines Aktes (Stunde 4, 8, 12) ist sie größer. Sie wendet ihr Gesicht immer der Kamera zu.
- **Erzähler je Stunde.** 36 Ansagen (Leitsatz, Satz des Hüters, Epilog für jede der zwölf Stunden) mit der Stimme „Samuel Storm“ von ElevenLabs. Jede spielt einmal je Figur, Stunde und Nacht.
- **Klangkulisse in drei Schichten** (`scripts/klang.gd`): ein leiser Teppich je Landschaft (Wüste, Felder, Grab, Glas, Höhle), einzelne Geräusche aus zufälliger Richtung (Schakal, Falke, Esel, Maus, Skarabäus, Fledermäuse, Tropfen, fallende Steine, ein fernes Tor, ein Seufzen) und Quellen mit Ort im Raum: Wasserbecken, Schreine, Seelenkrüge (verstummen, wenn der Krug geöffnet ist), die Werkstatt, die Mitte jedes Reigens. 30 neue Aufnahmen (Sound Effects v2).
- **Musik nach Lage:** Sind drei oder mehr wache Gegner in der Nähe, wechselt die Musik in den Kampf, und der Teppich tritt zurück; sechs Sekunden Ruhe beenden das.
- **Schritte leiser und weicher:** etwa 9 dB leiser, mit Tiefpass und weichem Anschlag; sie liegen jetzt im Hintergrund.
- **Klang auf dem Ladebildschirm:** ein 30-Sekunden-Teppich aus zwei Spuren (Ney-Flöte, Harfe, Wüstenwind, Fackeln, ferner Gesang, Sistrum), nahtlos geschleift. Browser spielen Ton erst nach einer Geste ab; darum beginnt er mit dem ersten Tippen oder Klick, der Knopf oben rechts schaltet ihn an oder aus (gemerkt), und wenn das Spiel startet, verklingt er in 2,5 Sekunden. Er steckt in der Startseite selbst (etwa 280 KB) und ist deshalb sofort da.
- **Kosten bei ElevenLabs** für diese Fassung: etwa 3.500 Zeichen Sprache und gut 750 Credits Geräusche, zusammen unter einem Dollar.

### Fassung 3.0: Spielmenü, Werkstatt, Lexikon und eine Geschichte, die jeden abholt

**Spiel**
- **Fähigkeiten wirken erst, wenn sie gelernt sind.** Es gibt keinen Grundmodus mehr. Eine neue Figur hat zwei Punkte und wählt im Fähigkeitenbaum (K), womit sie beginnt; der Baum öffnet sich beim ersten Betreten von selbst. Jede Stufe bringt einen Punkt. Lernen geht ab der Stufe der Fähigkeit (1, 2, 3, 5; rechte Maustaste ab 1), Rang 1 ist die Grundstärke, jeder weitere Rang gibt +12 %. Die Leiste zeigt „LERNEN“ oder „AB STUFE n“. Alte Spielstände behalten, was sie konnten (die Punkte dafür sind geschenkt).
- **Werkstatt des Ptah.** Am Eingang jeder Stunde steht ein Goldschmied mit Werkbank, Lehmofen und Amboss. Nur dort (Taste E oder antippen) wird Ausrüstung aufgewertet und neu gefasst, gegen Material und eine Gebühr in Scherben (Aufwerten 6 + 5 je Stufe, Neu-Fassen 10 + 2 je Gegenstandsstufe). Neu-Fassen würfelt nicht mehr blind: Der Goldschmied legt zwei Eigenschaften hin, man nimmt eine oder behält die alte. Auch die Fundkiste des Grabräubers steht jetzt dort. In der Tasche wird nur noch angelegt und weggeworfen.
- **Spielmenü (Esc, auf dem Handy der Knopf „Menü“).** Hält das Spiel an. Weiterspielen, Lexikon, Steuerung, Einstellungen (Ton, Lautstärke gesamt, Musik, Grafik, Vollbild, Bildrate; gespeichert für alle Figuren), Stunde wechseln, zum Titel, neue Figur.

**Geschichte und Sprache**
- **Lexikon** (`scripts/lexikon.gd`): 37 Begriffe in schlichten Sätzen (Duat, Re, Maat, Isfet, Herzwaage, Ba, Ka, Hüter, Seelenkrug, die Götter …). Beim ersten Auftauchen wird ein Begriff erklärt: als Fußnote unter Gesprächen und Tafeln, als kurzer Hinweis nach geflüsterten Sätzen. Danach steht er im Menü.
- **Einstieg in schlichten Worten:** Der Startbildschirm erklärt, worum es geht, wer man ist und was man tun soll. Die Tafel jeder Stunde zeigt ab der zweiten einen Rückblick („Bisher“), die erste zusätzlich „So geht es“.
- **Keine Wiederholungen** (`scripts/worte.gd`): Sätze des Ba, Seelenkrüge (jeder mit eigenem Bild und Namen), Niederlage, gefallener Hüter und die Leute am Eingang ziehen aus Stapeln, die sich erst wiederholen, wenn alle Sätze dran waren. Die vier Aufnahmen der Erzählerstimme liefen in jeder Stunde gleich; jede spielt jetzt nur noch einmal je Figur.

**Bild und Ton**
- **Questbuch:** je Aufgabe ein Zeichen, der Stand rechts, ein Fortschrittsbalken; Erledigtes schrumpft auf eine Zeile mit Haken.
- **Figuren:** schwebendes Anch statt Ausrufezeichen, Namensschild mit Beruf, ein leiser Kreis am Boden.
- **Welt:** gewebte Teppiche mit Borte und Rauten (vorher einfarbig rot), Nadeln aus dunklem Wüstenglas (vorher türkis leuchtend), Seelenkrug als Kanope mit Kopfdeckel, Schild und Speer am Ständer, Treffer blitzen auf, ohne die Figur weiß zu übermalen.
- **Schritte neu** (`tools/ton/schritte.py`): je vier Einzelschritte für Sand und Stein aus vier neuen Aufnahmen von ElevenLabs (Sound Effects v2, zusammen etwa 70 Credits), geschichtet aus Tritt, Sohle und Körnern. Die alten Schritte hatten fast alle Energie zwischen 500 und 2000 Hz und mehrere Klacker je Datei: das klang hohl.

**Tests:** Spieltest 97 Prüfungen, vier Klassentests (je 23 bis 24), Bots, Browser im Handy-Format. Neue Prüfbilder: `-- --autotest --ort=werkstatt,figur,helfer,krug`.

### Fassung 2.9.1: Der Schleier

- Der Ba ohne Namen trägt einen flimmernden Gesichtsschleier (`Stimmung.schleier`): ovaler Dunst mit aufsteigenden Hitzeschlieren, ausgefranstem Rand und einzelnen Funken. Er hängt am Kopfknochen, macht also Flügelschlag und Wippen mit, dreht sich immer zur Kamera und wird im Shader ein Stück nach vorn geschoben. So ist das Gesicht von keiner Seite zu sehen. Ein Zeichenaufruf, kein Bild.

### Fassung 2.9: Der Reigen und der Ba ohne Namen

- **Reigen:** Reine Schwärme aus Irrlichtern (fünf und mehr) stehen nicht mehr herum. Sie tanzen auf einer ovalen Bahn, hochkant wie eine Kartusche, um eine leere Mitte, und ziehen eine feine Lichtspur hinter sich her. Sie greifen erst an, wenn man ihnen zu nahe kommt (etwa 3 m statt 14 m Sicht) oder einen von ihnen trifft.
- **Der Ba ohne Namen:** Um den ersten Reigen einer Stunde schwebt manchmal (rund 7 von 10 Stunden mit Reigen) ein blasser Ba in einer goldenen Kartusche, aus der zwei Glieder fehlen. Er sieht nicht den Helden an, sondern unverwandt in die Richtung, wo das Stück liegt: weit weg, in einem schwachen Lichtschein, meist dort, wo andere Gegner wachen.
  - Wer das Stück trägt, dem weicht der Reigen aus.
  - **Zurücklegen:** Die Kartusche schließt sich und glüht. Für einen Herzschlag lässt sich eine Silbe lesen („Mer…“, „…hotep“), dann ist sie fort. Der Ba steigt auf, flüstert einen Satz und zeigt auf der Karte, was er gesehen hat. Das Herz wird leichter, und der Reigen bleibt friedlich.
  - **Behalten:** Das Gold bringt Scherben, das Herz wird schwerer, der Ba versinkt, und der Reigen zerfällt in einen Angriff.
- **Das Rätsel:** Jeder heimgeführte Ba sagt einen Satz mehr (`Orte.BA_WORTE`, gespeichert als `baHeim`). Die Sätze deuten auf ein Buch, in dem die geraubten Namen stehen, lösen es aber nicht auf. Wer das Rätsel später auflöst, muss bei diesen Sätzen anknüpfen.
- Prüfbilder: `-- --autotest --namenlos --neu --stunde=1 --seed=7` (mit `--namenlos` erscheint der Ba immer).

### Fassung 2.8.1: Das Federkleid des Ba

- Statt neun breiter Platten je Flügel jetzt vier Lagen geformter Einzelfedern wie beim echten Vogel: Handschwingen, Armschwingen, große Deckfedern mit schmalem Goldsaum, kleine Deckfedern an der Vorderkante, dazu ein Schwanzfächer. Jede Feder ist gemalt (Kiel, schräge Äste, kleine Lücken in der Fahne) und läuft von tiefem Jade zu einer nebligen, hellen Spitze.
- Das Leuchten sitzt nur noch an den Federspitzen und am Kiel, Leib und Kopf glimmen kaum: weniger grell, mehr Geist. 1205 Dreiecke.

### Fassung 2.8: Tiere aus der Fabrik, schnellere Startseite

- **Fuchs, Skorpion und Ba neu gebaut** (`tools/figurenfabrik/tiere.py`): eigene Skelette, Bewegungen aus Formeln (Laufen, Gehen, Ruhen, Biss/Stich, Treffer, Tod), Texturtafeln gemalt nach G17/G18. Fuchs rund 1000 Dreiecke, Skorpion 1270 mit glühenden Augen, Ba 590 mit schwebendem Federkleid. Der Fuchs der Jägerin läuft, geht oder ruht je nach Tempo und beißt sichtbar zu; Irrlichter erscheinen als Ba-Seelen, Skorpione als neue Skorpione, der Ba-Hüter als große Ba.
- **Startseite im Browser**: Titelbild und Zierschrift stecken direkt in der Seite (54 KB), sind also da, bevor die großen Dateien geladen sind. Goldener Ladebalken mit Megabyte-Angabe, wechselnde Sprüche, sanftes Ausblenden. Danach zeigt die Engine dasselbe Bild als Startbild (`ui/start.png`, 110 KB), so gibt es keinen schwarzen oder Godot-Zwischenschirm mehr. (Das Werkzeug `tools/startseite.py` ist seit dem Umzug der Fassung nach `spiel.gd` nicht mehr lauffähig; `web/huelle.html` wird von Hand geändert.)
- Neue Tiertafeln verlustbehaftet gepackt.
- Ehrlich: Die eigentliche Ladezeit hängt weiter vor allem an `index.wasm` (39,5 MB, gepackt etwa 9 MB) und `index.pck` (rund 20 MB). Beim zweiten Start kommt alles aus dem Zwischenspeicher (PWA).

### Higgsfield-Bilder: Endstand (18.11.2026)

| Kürzel | Verwendet als | Fassung |
|---|---|---|
| W03, T10, W04, T11, W05, T12 | Mauern und Böden der Stunden 2 bis 5 (`textures/`) | Paket D (zweite Fassung) |
| F01 | Fels im Freiland | Paket C |
| X02 | Titelbild (`ui/titel.webp`) | Paket C |
| P01, P02, P03 | Porträts von Senu, Merit, Chaemwese im Gespräch (`ui/portraits/`) | Paket D |
| K11–K14 | Vorlagen der Heldenfiguren (Figurenfabrik) | Datei A |
| G12–G15 | Vorlagen der Gegnerfiguren (Figurenfabrik) | Datei B |

Geprüft: Die Kacheltexturen hatten sichtbare Nähte (Kantenmaß 1,5 bis 1,9); `tools/texturen.py` glättet sie auf
0,4 bis 0,6. Die „transparenten“ Bilder (K, G) haben einen echten Alphakanal.
Noch offen: P04 bis P10 (werden ohne Codeänderung angezeigt, sobald sie unter `ui/portraits/` liegen);
G17 (kleine Gegner) und G18 (Fuchs) sind noch nicht als 3D-Figuren umgesetzt.

### Fassung 2.7.1: Symbole als Reliefs

- **Alle Symbole** der Fähigkeiten sind jetzt Reliefs: Steintafel in der Farbe der Klasse (Lapis, Türkis, Karneol,
  Amethyst), die Hieroglyphe erhaben in Gold mit Glanz, Patina und Schlagschatten, die feinen Linien eingeritzt.
  `tools/symbole/masken.gd` zeichnet die Zeichen aus `scripts/glyphen.gd` als Masken, `tools/symbole/symbole.py`
  macht daraus Höhenfeld, Normalen und Licht. Ergebnis in `ui/symbole/` (256 Pixel). Fehlt eine Datei, nimmt das Spiel
  das gezeichnete Zeichen.
- **Neue Zeichen** für die sechs dauerhaften Stärken (Ka-Arme, Auge, Ba-Vogel, Wasser des Hapi, Faust mit Chepesch,
  Speer des Seth; auf Basalt) und die vier Schlüsselsteine (Waage, Feder im Wind, Schakal-Standarte, Ibis mit Palette).
- **Fähigkeitenbaum:** Symbole doppelt so groß, dauerhafte Stärken und Schlüsselstein mit Bild, oben die gemalte
  Klassenfigur mit ihrer Beschreibung. Ungelernte Fähigkeiten etwas matter.
- **Truhen** kleiner (sie wirkten neben den Figuren übergroß).

Neu bauen: `godot --headless --path . --script res://tools/symbole/masken.gd -- /tmp/masken`, dann
`python tools/symbole/symbole.py /tmp/masken ui/symbole`.

### Fassung 2.7: Keine fremde Kulisse mehr

- **Truhen** wie aus einem Grab (`Deko.truhe`): Kasten auf Füßen, Deckel in Schreinform, Beschläge je nach Rang in Bronze,
  Eisen oder Gold mit Lapis. Der Deckel klappt auf wie bisher.
- **Wandlampen** (`Deko.wandlampe`): Bronzearm mit Ölschale und Shader-Flamme statt der Fackeln.
- **Grabbeigaben** (`Deko.requisit`): Öllämpchen, Waffenständer mit Schild und Sichelschwert, Goldschatz, Bruchstein.
- **Feuer** überall als Shader-Flamme statt Funken-Partikeln (auch die Feuerschalen): ruhiger, ein Zeichenaufruf,
  in jedem Browser gleich.
- **Der Ordner `models/dungeon` ist entfernt.** Im Spiel stammt jetzt nichts Sichtbares mehr aus den KayKit-Paketen;
  von dort kommen nur noch Skelett und Bewegungen der Figuren (CC0).
- Spielpaket 19,7 MB.

### Fassung 2.6: Die Welt der Stunden 2 bis 5

- **Gemalte Oberflächen** (Higgsfield, Paket D, zweite Fassung): Lehmziegel und Stoppelfeld (Stunde 2), Hieroglyphenwand
  (Stunde 3), Glasboden (Stunde 4), Höhlenfels und Geröll (Stunde 5), dazu der Fels im Freiland (F01). Eingetragen in
  `tools/texturen.py`; das Skript lädt, glättet die Kachelnaht und erzeugt die Reliefkarte.
- **Titelbild** X02 (`ui/titel.webp`), **Porträt** P01 für Senu (`ui/portraits/P01.webp`). P02 bis P10 fehlen noch:
  als `ui/portraits/P02.webp` usw. ablegen, das Spiel zeigt sie dann von selbst.
- **Atmosphäre je Stunde** (`welt.gd`, `_stimmung`): warmer Dunst und Spreu über den Feldern, Lichtschächte mit Staub im
  Grab, kalter Dunst und Sternzeichen in Rosetau, violetter Dunst in der Höhle; im Freiland Dunst über dem Wasser und
  Mondlicht auf den Obelisken.
- **Krüge, Kisten, Körbe** statt Fässern (`Deko.requisit`), **feinere Palmen** mit Fiederblättern, geringeltem Stamm und
  Datteln. Texturen dafür errechnet `tools/texturen_proz.py` (Ton, Holz, Palmrinde, Palmblatt, Korb).
- **Kamera** 18 % näher (`NAH` in `main.gd`). **Schritte** deutlich leiser.
- **Minikarte** durchsichtig: Mauerkanten in Gold, Böden als Hauch, Rahmen mit Rauten, die Figur als Pfeil in Blickrichtung.
- Spielpaket 20,3 MB (die gemalten Texturen bringen 3 MB mit).

### Fassung 2.5: Alle Figuren aus der Figurenfabrik, halbe Ladezeit

Einzelheiten in `WERKSTATT.md`, Abschnitte 3c und 3d.

- **Baukasten** (`tools/figurenfabrik/mensch.py`, Baupläne in `figuren.py`): Körperbau über Faktoren, Teile zum An- und
  Abwählen, Texturen aus dem gemalten Bogen. Aufruf: `python tools/figurenfabrik/figuren.py alle`.
- **Helden:** Priester des Schu (K12), Wüstenjägerin mit Bogen und Köcher (K13), Sternleserin mit Sternenstab (K14),
  dazu der Eidträger.
- **Gegner:** Ruheloser (Mumie mit leuchtendem Herzloch, G14), Sebau-Krieger mit Königstuch, Sichelschwert und Schild
  (G15), Sebau-Priesterin mit Kobrahaube (G12), Sebau-Koloss mit Keule, Erloschener mit Sternenstab, Herzloser.
  Die Hüter der Stunden 2 bis 5 sind große, getönte Varianten.
- **Leute und Gestalten der Geschichte:** Mann, Frau, Alter aus dem Baukasten.
- **Die KayKit-Figuren sind aus dem Spiel entfernt**; der Schalter „Neue 3D-Figuren“ ist entfallen. Fackeln, Fässer,
  Kisten und Truhen stammen weiter von dort.
- **Ladezeit:** Spielpaket 17,1 MB statt 54,7 MB (Texturen einmal statt doppelt gepackt, schlanke Figuren, Ton).
- **Schaukasten:** Knöpfe „Held“ und „Gegner“ schalten durch alle Figuren.

### Fassung 2.3.3: Das Tuch der Gewogenen

- Nach der fünften Stunde ruft Thot den Namen des Laternenträgers und wiegt sein Herz. Seitdem trägt der Eidträger
  das Nemes-Kopftuch mit Uräus: `models/chars/Eidtraeger_Nemes.glb`, gebaut mit
  `--gesicht=nemes`. Das Urteil der fünften Stunde erzählt es. Abgeleitet aus dem Spielstand (sechste Stunde erreicht),
  alte Spielstände brauchen kein neues Feld.
- **Tuchfarbe nach dem Urteil:** leichtes Herz Lapis und Gold, schweres Herz Rot und Schwarz (die Farben des Seth), in der
  Schwebe Leinen und Mondsilber. Das Urteil wird beim Durchschreiten der Pforte der fünften Stunde festgehalten
  (`Spiel.urteil5`, im Spielstand); ältere Spielstände nehmen das jetzige Herz. Die Figur tauscht dafür nur ihre
  Texturtafel (`models/chars/tuch_schwer.webp`, `tuch_schwebe.webp`, gebaut mit `--tuch=`).
- Schaukasten: Knopf „Tuch“ schaltet aus → Lapis und Gold → Rot und Schwarz → Leinen und Silber.

### Fassung 2.3.2

- **Gesicht des Eidträgers:** Sieben Wege ausprobiert (Einzelheiten in `WERKSTATT.md`, Abschnitt 3b). Gewählt: Gesicht aus
  dem Porträt der Klassenkarte, Schläfen, Ohren und Haar aus K11, Farben angeglichen. Die Nase trägt jetzt die gemalte
  Haut darunter statt eines einfarbigen Flecks.
- **Figurenlicht:** Bei „Neue 3D-Figuren“ beleuchtet die Laterne nur die Welt; die Figur bekommt ein eigenes warmes Licht.

### Fassung 2.3.1

- **Eidträger mit gemalten Texturen:** Schuppen, Kragen, Lasche, Leinen, Tuch, Klinge, Gesicht und Bronze stammen jetzt
  aus dem gemalten Bogen K11 (`tools/figurenfabrik/gemalt.py`, Einzelheiten in `WERKSTATT.md`, Abschnitt 3a).
- **Fehler behoben:** Besiegte Champions (z. B. „Irrender Ba, zäh“ oder ein Skorpion-Champion) ließen ihren goldenen
  Ring und ihr Namensschild stehen, als lebten sie noch. Beides verschwindet jetzt mit ihnen; der Spieltest prüft das.
- Spieltest: Die Prüfung „Fingertipp auf einen Gegner“ wählte manchmal einen Gegner an einer Mauer; sie versucht es jetzt
  bis zu dreimal mit Gegnern, die stillhalten.

### Fassung 2.3: Werkstatt (Pfad 2 und 3)

Der ganze Bericht steht in `WERKSTATT.md` (Bestandsaufnahme, Methodenvergleich, Performance, Lizenzen, Integrationsplan).

- **Figurenfabrik** (`tools/figurenfabrik/`): Ein Blender-Python-Skript baut aus einem Bauplan eine animierte Figur.
  Es übernimmt Skelett und Bewegungen der KayKit-Figuren (CC0), streckt das Skelett auf menschliche Maße, führt die
  Beine je Bild nach (Zweigelenk-IK), stellt jede Bewegung wieder auf den Boden und setzt einen neuen Körper mit
  ägyptischer Tracht und selbst gemalter Texturtafel darauf. Ein Lauf dauert rund 15 Sekunden.
- **Eidträger** (`models/chars/Eidtraeger.glb`, nach K11): 3.696 Dreiecke, ein Netz, 19 Bewegungen.
  **Herzloser** (`models/chars/Hohler.glb`, nach G13): 2.128 Dreiecke, ein Netz, 16 Bewegungen, Leuchtkarte.
- **Schalter „Neue 3D-Figuren“** auf dem Titelbild (auch `-- --neu3d`, im Web `?neu3d`): Der Krieger und die Herzlosen
  (Stunden 3 bis 5) erscheinen in neuer Gestalt. Die Einstellung liegt in `user://einstellungen.json`, getrennt vom
  Spielstand. Aus = alles wie bisher.
- **Schaukasten** (Knopf auf dem Titelbild, `-- --schau`, im Web `?schau`): Tempelkammer mit beiden Figuren, allen neun
  Bewegungen, Vergleich alt/neu und freiem Lauf (W A S D, Leertaste, J, K).
- **Atmosphäre als Illusion** (`scripts/stimmung.gd`): Lichtstrahlen, Bodennebel, glühende Runenkreise und Friese, Staub
  im Licht, Papyrussäulen. Im Spiel schon an Schreinen (Strahl und Kreis in der Farbe des Gottes), Seelenkrügen (kalter
  Nebel), Fundstücken und am Platz des Hüters (Bannkreis). Bei „Grafik niedrig“ aus.
- **Geräusche** (Gomo Sounds, 18 Stück): Schritte auf Sand und auf Stein (je vier, nach Untergrund), Ausweichen, Aufstieg,
  Feuerschale entzünden und brennen, Segen am Schrein, Herz freilassen, Krug zerschlagen, Truhe, Papyrus (Gespräche und
  Buchseiten), Aufheben, Schaf, Ziege, Esel, Katze (melden sich, wenn man sie findet), Skorpion, Irrlicht.
  Der Todeslaut der Gegner war kaum zu hören und ist jetzt angehoben.
- Prüfen: `-- --zeig=hohl` stellt drei Gegner einer Art neben den Eingang; der Bot schreibt Zeichenaufrufe und Dreiecke mit.

### Bilder aus dem Higgsfield-Auftrag der 2D-Fassung (K11–K14, G13–G18)

- Die Bögen sind für Sprites der 2D-Fassung gemacht (vier Haltungen je Figur). In der 3D-Fassung bewegen sich echte
  3D-Modelle, deshalb ersetzen die Bögen dort keine Figuren. Verwendet: die Standfigur jeder Klasse (K11–K14) groß in der
  Tasche neben den Ausrüstungsplätzen (`ui/figur_<klasse>.webp`). Alle Bögen liegen verkleinert in `bilder/` (nicht im Export).
- **Porträts in Gesprächen:** Das Gesprächsfenster zeigt links ein Porträt, sobald `ui/portraits/P01.webp` … `P10.webp`
  vorliegen (P01–P05 die Figuren der Geschichte, P06–P10 die Leute der Stunden 1–5). Bis dahin sieht es aus wie bisher.
  Der Auftrag dafür steht in `bilder/auftrag_3d_2.txt` (Block B), zusammen mit den noch offenen Oberflächen der
  Stunden 2–5 (Block A) und zwei Puffern.

### Sparsam mit der Maschine (nach Empfehlungen der Godot-Doku und anderer Entwickler)

Umgesetzt:
- **Schatten im Browser kleiner und weicher gerechnet** (`project.godot`, Einträge mit `.web`): Der Browser auf dem iPhone
  gilt für Godot nicht als „mobil“ und bekam bisher die Einstellungen für große Rechner (Schattenbilder mit 4096 Punkten).
- **Mondschatten in einem Durchgang** statt in vier Stufen (`SHADOW_ORTHOGONAL`).
- **Ferne Lichter aus:** Der Renderer rechnet höchstens 32 Lichter. Lichter weiter als 44 m von der Kamera schaltet
  `main.gd › _spar_tick` ab, sonst könnten in großen Stunden einzelne Fackeln ausfallen.
- **Ferne, schlafende Gegner stehen still** (keine Bewegung, keine Animation), bis die Figur auf 48 m heran ist.
- **Ecken der Fenster auf Handys ohne Kantenglättung:** Geglättete runde Ecken haben auf iPhones in Einzelfällen den
  Grafikkontext gekostet (Godot-Fehlerbericht 105945).
- **Farbtafeln der Modelle verkleinert:** Die 24 Farbtafeln der Figuren und Requisiten (als Datei je 14 KB) wurden als
  Texturen mit 1024 Punkten eingelesen und belegten 32 MB im Paket. Jetzt mit 512 Punkten (`process/size_limit` in den
  `.import`-Dateien unter `models/`): 8 MB. Das Paket schrumpft von 75 auf 51 MB, der Grafikspeicher wird ebenso entlastet.
- Schon vorher: Texturen im Grafikspeicher komprimiert (ETC2 fürs Handy), 3D-Auflösung auf dem Handy 60 %, Mauern und
  Böden je Abschnitt zu einem Körper zusammengefasst, Web-Export ohne Threads und ohne Erweiterungen.

Bewusst noch nicht umgesetzt (jeweils mit Risiko oder Aufwand):
- Physik mit 30 statt 60 Schritten je Sekunde und Zwischenbildern: spart Rechenzeit, ändert aber das Laufgefühl.
- Shader vorab hinter der Ladetafel aufwärmen: nähme den ersten Rucklern (erste Feuerschale, erster Treffer) die Spitze.
- Das Paket ist noch rund 51 MB groß. Den größten Teil machen jetzt die fünf Reliefkarten der Stein- und Bodentexturen
  aus (je 2,8 MB in zwei Formaten).

## Was noch Platzhalter ist

- **Musik** (`audio/mus_*.ogg`) baut seit 4.3 `tools/ton/musik.py` aus Instrumenttönen (ElevenLabs), sie kommt nicht mehr von Gomo Sounds. Herkunft aller Töne: `LIZENZEN.md`.
- Die Oberflächen der Stunden 2 bis 5 (Lehm, Feld, Grabwand, Glas, Höhle) sind getönte Verwandte der vorhandenen Texturen,
  bis die Bilder aus `bilder/auftrag_3d.txt` (W03, T10, W04, T11, W05, T12) da sind. Sie heißen dann `w03_lehm`,
  `t10_feld`, `w04_grab`, `t11_glas`, `w05_hoehle`, `t12_hoehlenboden` und werden ohne Codeänderung genutzt.

## Für Entwickler

- `scripts/main.gd` führt Licht, Kamera, Eingabe, Kampf und Beute; die Welt kommt aus `karte.gd` (Karte) und `welt.gd` (Bau),
  die Texte und Rudel der Stunde aus `stunden.gd`.
- `scripts/actor.gd`, `hero.gd`, `foe.gd`: Figuren. `scripts/hud.gd`: Anzeige. `scripts/sfx.gd`: Ton.
- Testmodus: `godot --path . -- --autotest` lässt einen Bot die Stunde durchspielen und speichert Bilder nach `test_out/`.
- `-- --stunde=3` beginnt in der dritten Stunde (für Tests).
- Rundgang: `godot --path . -- --autotest --rundgang --stunde=2` setzt die Figur an den Start, in drei Räume und vor den Hüter und macht je ein Bild, auch mit niedriger Grafik.
- Mauern derselben Art fasst `welt.gd` je Abschnitt von 6 × 6 Zellen zu einem Körper zusammen. Das spart Zeichenaufrufe, vor allem beim Schattenwurf.
- `tools/hol_godot.sh` lädt Godot 4.7.2 für Linux (zum Testen ohne Bildschirm).

### Stein- und Bodentexturen

- Liegen verkleinert (1024 px, JPG) in `textures/`, je mit Normalenkarte `_n.jpg` für das Relief im Fackellicht.
  Die 2048er Originale von Higgsfield liegen nicht im Repo.
- `tools/texturen.py` lädt die Originale, glättet die Kachelnaht, verkleinert und schreibt die Normalenkarte.
- Welche Fläche welche Textur trägt, steht in der Tabelle `SURF` oben in `scripts/main.gd` (Datei, Kachelgröße in Metern, Tönung).
  Die Mauern sind eigene Steinkörper mit passenden UV-Koordinaten (die KayKit-Mauern nutzten nur einen Farbatlas).
- **Wüstensand (T09)** ist eingebaut: Die Gänge und das Gelände hinter den Mauern tragen Sand statt Pflaster bzw. dunkler Erde.
- Taste G (niedrige Grafik) schaltet zusätzlich die Normalenkarten und die anisotrope Filterung ab.

## Herkunft

- Skelett und Bewegungen der Figuren: KayKit Adventurers und KayKit Skeletons von Kay Lousberg, Lizenz CC0. Alle Körper, Requisiten und Bauten baut das Projekt selbst.
- Stein- und Bodentexturen: erzeugt mit Higgsfield.
- Ton: erzeugt mit ElevenLabs (Sound Effects v2, Sprache mit der Stimme „Samuel Storm“).
