# Briefing: „Herz und Feder“ → Prompt für Claude Fable mit Unteragenten, Red Team und Blue Team

Stand: 09.12.2026 · Spiel-Fassung 4.6.4 · `main` bei Commit 3e07608 (Pull Request 73, letzter Commit 30.11.2026)
Erstellt aus einer Durchsicht des ganzen Repos (Code, alle Planungsdokumente, Git-Verlauf, ein eigener Spieltest-Lauf).

---

## 0. Gebrauchsanweisung für dich, die KI, die den Prompt schreibt

**Dein Auftrag:** Schreibe aus diesem Briefing einen fertigen Prompt (Startnachricht) für eine Sitzung von **Claude Code mit dem Modell Claude Fable** (Fable 5.2, Modellkennung `claude-fable-5-2`). Die Sitzung läuft in der Cloud (claude.ai/code) auf dem Repository `Horemhabb/Feder-und-Herz`. Fable soll die Arbeit selbst steuern, **mehrere Unteragenten** einsetzen und ein **Blue Team** (baut) gegen ein **Red Team** (greift an) antreten lassen.

> Annahme: Mit „Faible“ ist das Modell Claude **Fable** gemeint. Ist ein anderes Werkzeug gemeint, gilt Abschnitt 12 sinngemäß.

**Was der fertige Prompt enthalten muss:**

1. **Die Mission** in einem Satz. Frage den Auftraggeber zuerst, welche es sein soll, wenn er es nicht gesagt hat. Kandidaten stehen in Abschnitt 11.
2. **Den Kontext** aus den Abschnitten 1 bis 10, so weit die Mission ihn braucht: Fakten, Pfade, Befehle, Regeln. Nicht alles abschreiben, aber nichts weglassen, was ein Agent zum Arbeiten braucht.
3. **Die Rollen und den Ablauf** aus Abschnitt 12: Orchestrator, Unteragenten, Blue Team, Red Team, Schiedsrichter.
4. **Tore und Abbruchregeln:** Wann gilt etwas als fertig, wann wird verworfen?
5. **Die Form des Berichts an den Auftraggeber:** Deutsch, kurz, je Pull Request eine Zeile „So probierst du es aus“.
6. **Den Freigabesatz für Mehragenten-Arbeit**, wörtlich (siehe 12.1). Ohne ihn darf Claude Code keinen Workflow mit vielen Agenten starten.

**Was du nicht tun sollst:** Erfinde keine Fakten über das Spiel. Was hier „ungeprüft“ heißt, bleibt im Prompt ungeprüft. Übernimm keine Zahlen aus älteren Dokumenten, wenn dieses Briefing sie berichtigt (Abschnitt 10.3).

**Sprache:** Prompt auf Deutsch; Code-Bezeichner, Pfade und Befehle unverändert.

---

## 1. Das Projekt in einem Absatz

„Herz und Feder“ (Repo-Name „Feder und Herz“) ist ein **3D-Action-Rollenspiel im Stil von Diablo**, angesiedelt in der **altägyptischen Unterwelt (Duat)**. Die zwölf Stunden der Nacht sind zwölf Kapitel in drei Akten. Man spielt einen Laternenträger oder eine Laternenträgerin, der oder die hinabsteigt, um vor dem Morgengrauen die stillstehende Herzwaage wieder in Gang zu bringen. Nur so bricht das Fieber der kleinen Schwester Nebet. Gebaut ist es in **Godot 4.7.2 mit GDScript**, fast alles entsteht im Code. Es läuft als **Webfassung** auf GitHub Pages, auch auf dem iPhone; dazu gibt es Mac- und Windows-Voreinstellungen. Es ist ein **Lernprojekt ohne Verkauf**. Der Auftraggeber ist kein Programmierer; die Programmierarbeit macht Claude in Cloud-Sitzungen. Bilder entstehen nachts lokal mit ComfyUI auf dem Windows-PC des Auftraggebers.

---

## 2. Eckdaten

| Was | Wert |
|---|---|
| Engine | Godot 4.7.2 stable, GDScript, Renderer **GL Compatibility** (überall), Web-Export **ohne Threads** |
| Plattformen | Web (automatisch bei jedem Push nach `main`), Mac/Windows/Linux als Export-Voreinstellungen (ruhen). Rechner und iPhone gelten als gleich wichtig. |
| Fassung | `Spiel.FASSUNG = "4.6.4"` in `herz-und-feder-3d/scripts/spiel.gd:13`. Sie steht auf dem Titel und im Menü; dahinter der Bau (GitHub) oder „eigener Stand“. |
| Code | 88 `.gd`-Dateien in `herz-und-feder-3d/scripts/` mit zusammen 40.576 Zeilen, 4 `.gdshader`-Dateien plus 13 Shader als Text im Code. |
| Größte Dateien | `main.gd` 2.836, `playtest.gd` 2.537, `hud.gd` 2.275, `karte.gd` 1.405, `hueter.gd` 1.392, `foe.gd` 1.251, `orte.gd` 989, `tier.gd` 938, `szene.gd` 856, `affixe.gd` 852 |
| Szenen | `main.tscn` hat nur einen `Node3D` mit `main.gd`, alles andere entsteht im Code. `schau.tscn` ist der Schaukasten der Figurenfabrik. |
| Autoloads | `Spiel` (Spielstand in `user://spielstand.json`, `FASSUNG`) und `Protokoll` (Logger, Messung) |
| Repo | eingecheckt etwa 106 MB in 1.808 Dateien, `.git` etwa 104 MB, **kein Git LFS** |
| Bestand | `models/` 14 MB (21 GLB), `textures/` 15 MB, `ui/` 13 MB, `audio/` 19 MB (304 OGG), `tools/` 33 MB |
| CI/CD | eine Datei, `.github/workflows/bauen.yml`: Spieltest, Web-Export, Fotos (nur bei Pull Requests) und Veröffentlichung auf Pages (jeder Push nach `main`, ohne Freigabe) |
| Zweige | `main` (wird sofort veröffentlicht), `mac-pc` (Upload vom Windows-PC über `tools/sync.bat`), `claude/*` (Sitzungen) |
| Verlauf | 73 Pull Requests. Im flachen Klon sind 290 Commits zu sehen (18.11. bis 30.11.2026); die frühe Geschichte liegt im Repo `mena-lage`, Zweig `claude/nebelmark`. |
| Vorläufer | `nebelmark/`: die frühere 2D-Fassung in HTML und JavaScript. Nur noch Herkunft, wird **nicht** weiterentwickelt. |

---

## 3. Menschen, Rollen, Arbeitsweise

- **Der Auftraggeber:**
  - kein Programmierer, schreibt Deutsch, hat **höchstens etwa 5 Stunden je Woche**, spielt etwa 30 Minuten je Woche
  - bestätigt die Vorauswahl bei Bildern und führt Pull Requests zusammen
  - **Engpass des Projekts ist seine Aufmerksamkeit, nicht der Code.** Darum: kleine Pull Requests, klare Anweisungen zum Ausprobieren, keine Fachsprache.
- **Claude:**
  - arbeitet in Cloud-Sitzungen, startet das Spiel dort headless oder unter xvfb und prüft mit dem Spieltest
  - jede Änderung kommt als Pull Request, `main` veröffentlicht sofort
  - frühere Sitzungen haben bereits mit Helfern gearbeitet: je Befundgruppe ein Opus-Helfer in eigenem Worktree (Zweige `worktree-agent-…`), ein Koordinator führt zusammen, dazu ein unabhängiger Kritiker („Helfer K“)
- **Der PC des Auftraggebers:**
  - Windows, AMD **RX 6800 XT** (16 GB), ComfyUI unter `C:\CF`
  - rechnet nachts Bilder in „Nächten“ (`bildwerk.bat nacht <n>`). Claude wählt auf den Übersichtstafeln vor, der Auftraggeber bestätigt.
- **Frühere Dienste:**
  - ElevenLabs für Erzählerstimme „Samuel Storm“, Geräusche und Musikteile; Higgsfield für Texturen und Bilder der 2D-Fassung
  - heutige Linie laut Fahrplan: **keine bezahlten Dienste**, nur offen und lokal

---

## 4. Das Spiel

Alle Angaben unten sind aus dem Code gelesen (`herz-und-feder-3d/scripts/`), nicht aus den Dokumenten.

### 4.1 Genre und Spielgefühl

- **Action-Rollenspiel wie Diablo:**
  - Ansicht von schräg oben, eine Kamera folgt der Figur
  - Rudel von Gegnern, Champions mit Eigenschaften, ein Hüter am Ende jeder Stunde
  - Beute in vier Seltenheiten, Fähigkeitenbaum
- **Ablauf einer Stunde:**
  - Tafel mit Leitsatz und Uhr, dann die Karte erkunden
  - Feuerschalen entzünden (Rückkehrpunkte; alle entzündet schwächen den Hüter)
  - Schreine, Seelenkrüge, Leute mit kleinen Bitten
  - Figur der Stunde mit Fundstück und Entscheidung
  - freiwillige Nebengruft mit Kleinhüter
  - Hüterkampf, dann steigt die Pforte auf und man geht in die nächste Stunde
- **Zielmaß:** 15 bis 20 Minuten je Stunde. Akt 1 (Stunden 1 bis 4) ist voll ausgebaut.

### 4.2 Klassen (`klassen.gd`)

Die internen Kennungen stammen aus der 2D-Fassung und weichen vom angezeigten Namen ab.

| Kennung | Name | Grundangriff | Fähigkeiten 1 bis 4 / rechte Maustaste | Kraft |
|---|---|---|---|---|
| `ermittler` | Eidträger (Zweihänder) | Hieb | Falkenkreis, Sturz des Falken, Eid der Maat, Blick des Udjat / Strahl des Re | Eidkraft |
| `moench` | Priester des Schu | Faustfolge | Fäuste des Month, Schritt des Schu, Kreis des Ka, Gebs Lachen / Atem des Schu | Atem |
| `jaegerin` | Wüstenjägerin (Armbrust, Fuchs als Geist) | Pfeil | Neiths Fächer, Sprung der Gazelle, Upuauts Hatz, Sieben Pfeile der Sachmet / Pfeil der Neith | Instinkt |
| `forensiker` | Sternleserin (Stab) | Funke | Zorn des Seth, Schritt durch die Duat, Seschats Maß, Hu das Machtwort / Fallender Stern der Nut | Heka |

- **Freischaltung** der Fähigkeiten nach Stufe 1, 2, 3, 5 und 1 (`UNLOCK`). Q heilt mit Rotbier 60 %. Die Leertaste ist ein Ausweichschritt.
- **Fähigkeitenbaum** (`baum.gd`, Daten in `Klassen.baum`):
  - 23 Knoten je Klasse in drei Ästen, 5 Ränge je Fähigkeit, Verstärkung „Wucht“ oder „Eile“, 6 Stärken, 1 Schlüsselstein
  - Lernen nur neben einem schon gelernten Knoten
  - kostenloses Umlernen nur am Schrein des Thot
  - Ausbau auf 25 bis 35 Knoten offen
- **Bewegungsprofile je Klasse** in `GANG`: Anlauf, Bremsen, Wendetempo, Federung, Art des Ausweichens, Takt der Schläge.

### 4.3 Kampf, Gegner, Hüter

- **Schaden der Figur** (`spiel.gd`):
  - `(Waffe oder 4 + 3 + Stufe · 1,2) · 1,2 · (1 + Schadensbonus)`
  - Krit 5 % bis höchstens 60 %
  - Rüstung `armor / (armor + 100)`
  - Die Herzwaage wirkt ab ±25 und ±60 auf die Werte.
  - Erfahrungskurve `60 · Stufe^1,6`
- **Gegnerarten:**
  - `wisp` Irrende Ba, in Reigen tanzend
  - `skorp` Tefens Brut
  - `lance` Sebau-Krieger
  - `seer` Sebau-Priesterin
  - `haut` Brut der Mutter
  - `guard`, `fahl`, `hohl`
- **Gegner-Skalierung** (`foe.gd`):
  - Leben `· 1,28^(Stunde−1)`, Schaden `· 1,2^(Stunde−1)`, beides mal Schwierigkeit mal `HAERTER = 1,25`
  - Normal: Leben 0,65, Schaden 0,5, 2 Nahkämpfer zugleich
  - Schwer: 1,3 / 1,2 / 4
  - Albtraum: 2,5 / 2,0 / 6
  - Hardcore löscht den Spielstand beim Tod.
- **Eigenheiten je Akt:**
  - Akt 1: ein waches Rudel ruft die Nachbarn
  - Akt 2: Gegner heilen sich, wenn sie eine Weile nicht getroffen werden
  - Akt 3: Gegner sind 12 % schneller
- **Champions** (`affixe.gd`):
  - Leben ×3,4, Schaden ×1,35
  - neun Eigenschaften: glut, sturm, feder, ruf, sprung, klage, fessel, spalt, kette (je nach Stunde freigeschaltet)
  - 1 Champion je Stunde, ab Stunde 3 zwei, ab Stunde 7 drei
- **Hüter** (`hueter.gd`):
  - Angriffsfolge Ansage, Ausführung, Erholung; in der Erholung nimmt der Hüter ×1,3 Schaden
  - Mahaf: 3 Phasen
  - Mutter der Häute: 4 Phasen
  - König: unverwundbar, bis die Kartuschen brennen
  - Sammler: heilt sich aus Krügen
  - **Stummer Türhüter** (`foe.gd › _tuerhueter`): Endgegner von Akt 1 in drei Phasen (Stampfer, Schild mit Wellen, Dunkelheit mit fallenden Sternen); Leben ×2,2, Schaden ×1,7, Wut nach 150 s
  - **Die Hüter der Stunden 6 bis 12 leihen Gestalt und Muster aus den Stunden 1 bis 5.** Apophis kämpft wie die Mutter. Akt 2 und 3 haben noch keinen eigenen Endgegner-Ablauf.
  - Schwächung durch Feuerschalen oder Entscheidungen beim Türhüter höchstens 20 %.
  - Niederlage beim Hüter: Neubeginn vor der Arena. Sonst Rückkehr an der nächsten entzündeten Feuerschale.

### 4.4 Welt (`karte.gd`, `gelaende.gd`, `baukunst.gd`, `gruft.gd`)

- **Karten entstehen aus einem Samen.**
  - Stunden 1 bis 4: 74 × 56 Zellen zu 2 m, also etwa 148 × 112 m
  - ab Stunde 5: 52 × 40 Zellen
- **Freiland** nur in den Stunden 1, 7 und 12; mit Dünen, Senken, Oasen, Wehrmauern, dünnen Mauern, eingerichteten Häusern und Säulengang.
- **Dungeon-Arten:**
  - `ruin`: Stunden 2 und 10
  - `tomb`: 3, 6, 11
  - `glass`: 4, 8
  - `vault`: 5, 9
- **Nebengruft** in jeder Stunde (Arten fels, katakombe, flut):
  - Vorraum, Holztür, Siegeltür mit Hebel, Fallen, Sarkophage, Schatzkammer, Kleinhüter
  - Die Stunde draußen bleibt erhalten.
- **Leben in der Welt:**
  - Leute aus Sandtor: unverwundbar, mit Sprechblasen, jede fünfte Person mit einer Bitte
  - Tiere: Skarabäen, Mäuse, Eidechsen, Esel, Falken, Fledermäuse, Fische
  - Pflanzen, Standbilder, Fundstücke
- **Orte:**
  - Feuerschalen
  - Schreine: Sachmet, Seschat, Isis, Bastet, Hathor
  - Seelenkrüge (freilassen oder plündern)
  - Figur der Stunde
  - Werkstatt des Ptah (Aufwerten, Neu-Fassen)
  - Schrein des Thot (Umlernen)
  - Händler

### 4.5 Wirtschaft und Beute (`daten.gd`, `haendler.gd`, `beuteplan.gd`, `sammlung.gd`)

- **Währung:**
  - Scherben
  - vier Materialien: Fayencestaub, Schlangenhaut, Sethknochen, Himmelseisen
- **Gegenstände:**
  - 8 Ausrüstungsplätze, 4 Seltenheiten, 12 Eigenschaften, 16 Legendäre
  - Aufwerten bis +5
  - Tasche mit 32 Plätzen, erweiterbar beim Händler
- **Händler:** vier reihum (Scheri, Ipuit, Pai, Neferu); festes Sortiment je Spielstand und Stunde.
- **Beuteplan:**
  - höchstens etwa 9 Teile je Stunde
  - Gegner geben zu 6 % ein Teil, Champions zu 22 %
  - Truhen in drei Stufen
  - Hüter: Scherben und ein seltenes Teil
  - Die Tasche soll in Akt 1 nicht voll werden.
- **Sammlung:** 8 Arten von Fundstücken, jede gibt beim ersten Fund eine dauerhafte Gabe.

### 4.6 Spielstand

- **Ein einziger Speicherplatz**, `user://spielstand.json` (im Browser dauerhaft).
- **Gespeichert werden:**
  - Klasse, Stufe, Erfahrung, Ausrüstung, Tasche, Scherben, Material
  - Baum, Herz (Gewicht der Waage), `wahl` (Entscheidungen), `urteil5`, `wissen`, Funde, Handel
- Einstellungen liegen in `einstellungen.json`.
- **Eine Stunde beginnt nach dem Laden von vorn.**

### 4.7 Bedienung

- **Tastatur und Maus:**
  - WASD oder linke Maustaste laufen, Klick auf einen Gegner greift an, Umschalt schlägt auf der Stelle
  - 1 bis 4 und rechte Maustaste für Fähigkeiten, Q Rotbier, Leertaste Ausweichen, E Sprechen
  - K Baum, I Tasche, **Tab Karte**, Esc Menü
  - F Bildrate, G Grafik, V Vollbild, M Ton
  - **F9 Fehler melden, F10 Protokoll**
- **Gamepad:** in allen Fenstern; steht man still, greift die Figur von selbst an.
- **Touch** (Handy, iPhone): Finger halten heißt laufen, Gegner antippen heißt angreifen, Knöpfe für die Fähigkeiten.
- **Menü:**
  - Lexikon (37 Begriffe), Steuerung, Fehler melden
  - Einstellungen: Lautstärken für Musik, Geräusche und Stimmen; Grafik; Hinweise der Einführung
  - Erinnerungen, Stunde wechseln, Schwierigkeit
- **Ton:**
  - Erzähler mit 36 Ansagen
  - Klangkulisse in drei Schichten (`klang.gd`)
  - Musik nach Lage (Kampf bei drei wachen Gegnern)
  - Ladeklang



### 4.8 Geschichte (Neufassung 4.3 als Thriller, `GESCHICHTE.md`, `SZENEN.md`)

- **Kern:** In Sandtor liegt Nebet im Fieber, die kleine Schwester der Spielfigur, eine Weberin mit blauen Fingern. Das Fieber bricht im Morgengrauen, wenn eines kommt. Unten in der Duat steht die Waage still, ohne Gewogene zieht niemand die Sonnenbarke, und die Nacht hat zwölf Stunden. Jemand ist eine Stunde voraus und stellt Seelenkrüge auf; einer trägt Nebets Namen.
- **Auflösung (Spoiler):**
  - Die Spielfigur ist **tot**, gestorben am Abend an Nebets Bett. Ihr Herz liegt in der Laterne, und das Licht der Laterne ist das eigene Herz.
  - Der Vogel auf der Schulter ist **Nebets Ba**, nicht der eigene. Sie lügt, um zu leben.
  - Der eigene Ba sitzt ohne Namen in der stummen Gruft (Stunde 8).
  - **Der Sammler**, einer der 42 Richter, hat die Waage angehalten, weil er glaubte, seine Tochter werde gefressen. Das geschah nie; Thot hatte „Noch nicht“ geschrieben.
  - **Haremhab** ist General, Jäger und Rivale: Ordnung ohne Gnade gegen Gnade ohne Ordnung.
- **Drei Akte:**
  - Akt 1 „Der Abstieg“ (Stunden 1 bis 4), Wende: Der Türhüter findet deinen Namen auf der Liste der Toten
  - Akt 2 „Die Wahrheit“ (5 bis 8), Mitte: Isis nennt den Vogel „Nebet“
  - Akt 3 „Der Morgen“ (9 bis 12), Finale an der Waage
- **Uhr:** Jede Tafel nennt die verbleibenden Stunden („Noch elf Stunden.“).
- **Die zwölf Stunden und ihre Hüter** (`scripts/stunden.gd › ACT` für 1 bis 5, `OPEN` für 6 bis 12):

| Std. | Name | Hüter |
|---|---|---|
| 1 | Das Tor des Westens | Mahaf, das Leitlicht (Fährmann ohne Fähre) |
| 2 | Die Felder von Wernes | Die Mutter der Häute |
| 3 | Der König ohne Namen | Der König ohne Namen (unverwundbar, bis sein Name brennt) |
| 4 | Rosetau | Der Stumme Türhüter (Endgegner von Akt 1, drei Phasen) |
| 5 | Die Höhle des Sokar | Der Sammler |
| 6 | Der Leib des Osiris | Der falsche Osiris |
| 7 | Die Sandbank des Apophis | Eine Windung des Apophis |
| 8 | Die Grüfte der Götter | Der Hüter ohne Stimme |
| 9 | Die Ruderer | Der zwölfte Ruderer |
| 10 | Die Ertrunkenen im Nun | Der Ertrunkene König |
| 11 | Die Feuergruben | Die Entronnene |
| 12 | Das Tor des Ostens | Der Schatten des Sammlers |

- **Entscheidungen:**
  - Zwölf Entscheidungen, je Stunde eine, jeweils Maat oder Isfet, zum Beispiel Stunde 1 „Ruder aufheben oder verbrennen“ und Stunde 6 „Nebet heimschicken oder bleiben lassen“.
  - Jede kommt später zurück: in Gesprächen, auf Tafeln, im Rückblick von Akt 1, im Finale.
  - Bilder zu allen 24 Ausgängen liegen als `ui/szenen/wahl_<stunde>_<maat|isfet>.webp` vor.
- **Enden:** Das Urteil an der Waage lautet „Wahr an Stimme“, „In der Schwebe“ oder „Zu schwer“ (die Fresserin droht, frisst aber nie). Grundton: bittersüß und versöhnlich, jedes Ende ist ein Weitergehen.
- **Zwischensequenzen:** 23 Abschnitte in `SZENEN.md`, Daten in `scripts/szenen.gd`, Ablauf in `szene.gd`, Bilder unter `ui/szenen/` (58 Dateien, darunter 24 Entscheidungs- und 8 Einführungsbilder).
- **Ehrlich, was fehlt:**
  - **Akt 2 und 3 sind als Text vollständig, spielerisch aber noch Akt-1-Landschaften.**
  - Die Hüterbilder 9 bis 12 fehlen (`ui/hueter/` hat nur h01 bis h08).
  - Haremhab und Nebet haben keine Gestalt in der Welt.
  - Die Klassensätze an der Waage und die Buchseiten 13 bis 24 sind nicht umgesetzt.
  - Hatschepsut ist bewusst nicht eingebaut.

---

## 5. Technik und Architektur

- **Steuerung durch `main.gd`:**
  - `_ready` legt Klang, Held und HUD an; danach kommt der Titel ohne 3D oder `_welt_bauen()`. Die Welt entsteht in Schritten über `aufbau.gd` (30 ms je Bild, Shader werden vorgewärmt).
  - Die Schleifen liegen in `_physics_process_innen` und `_process_innen`.
  - Ein Stundenwechsel lädt die Szene neu (`reload_current_scene`).
  - `main.gd` hat 132 Funktionen und rund 80 Felder als Allzweck-Behälter.
- **Kopplung über `game`:**
  - 22 Skripte halten `var game: Node`, einige ganz ohne Typ; dahinter steckt `main.gd`.
  - **1.076 dynamische `game.`-Zugriffe in 30 Dateien**, am häufigsten `game.sfx`, `game.hero`, `game.hud`, `game.touch`, `game.orte`.
  - Tippfehler fallen dadurch **erst zur Laufzeit** auf. Deshalb läuft immer der Spieltest.
- **Typisierung:** sonst sehr konsequent (über 99 % der Funktionen und Variablen typisiert). Datensätze sind aber oft Dictionaries (447), es gibt 95 `static var` (versteckter globaler Zustand) und kaum eigene Signale (nur eins).
- **Wo was liegt, als Auszug** (alles in `scripts/`; vollständige Liste in `CLAUDE.md`):
  - Kampf und Gegner:
    - `hueter.gd`: Hüterkämpfe, Angriffsfolge Ansage, Ausführung, Erholung
    - `affixe.gd`: Champion-Eigenschaften
    - `foe.gd`: Gegner
    - `wirkung.gd`: Kampfbild (Strahl des Re, Pfeile, Seelenlicht, Krüge)
    - `beute.gd`: Beute am Boden
    - `physik.gd`: Ragdoll und Scherben
  - Figuren:
    - `koerper.gd`: Körperschicht (Neigen, Haltung, Blick)
    - `klassen.gd › GANG`: Bewegungsprofile je Klasse
    - `bewegungen.gd`: neue Bewegungen aus `models/anim/`
  - Welt:
    - `karte.gd`: Karten aus dem Samen, `gen_gruft` für die Grüfte
    - `gelaende.gd`: `Gelaende.hoehe(x, z)` und `auf_boden`
    - `baukunst.gd`: dünne Mauern, Türen, Hausrat
    - `boden.gdshader`: Sand im Freiland
    - `pflanzen.gd` mit `pflanzen.gdshader`, `tiere.gd`, `tier.gd`, `tiere.gdshader`, `leute.gd`, `leben.gd`, `standbilder.gd`, `fundstuecke.gd`
    - Grüfte: `gruft.gd`, `bauwerk.gd`, `fallen.gd`, `dunkel.gd` (Lichtkreis)
  - Wirtschaft: `haendler.gd`, `beuteplan.gd`, `sammlung.gd`
  - Oberfläche:
    - `hud.gd`
    - `zier.gd`: Gestaltungssystem, Grafiken aus `tools/ui/zier.py`
    - `titelbuehne.gd`, `einfuehrung.gd` (Hinweise `ef_<id>`), `zierwelt.gd` (gemalte Bilder in der 3D-Welt)
    - `meldung.gd`: F9 meldet einen Fehler, F10 öffnet das Protokoll
  - Texte: `geschichte.gd`, `stunden.gd`, `worte.gd`, `szenen.gd`, `lexikon.gd`
- **Leistung, vor allem im Web:**
  - vier Grafikstufen (Hoch, Niedrig, Sparsam, Minimal) mit 14, 8, 5 oder 3 Lichtern und einer Automatik unter 30 Bildern/s (`guete.gd`)
  - `bildrate.gd`: nur ein Licht mit Schatten, im Browser eine Grenze der 3D-Bildpunkte je Stufe
  - `rechenzeit.gd`: Zeilen `RECHENZEIT` und `RUCKLER` im Protokoll
  - `webtempo.gd`: erkennt Browser ohne JIT
  - `webfilm.gd`: Videos im Browser als HTML-Video hinter durchsichtiger Spielfläche; jedes Video liegt dreifach vor (`.ogv`, `.webm`, `.mp4`)
  - `sichtruhe.gd`: Animationen und Skelette außer Sicht ruhen
  - Messlauf: `-- --neu --leistung=1 [--zerlegen] [--vergleich]`
- **Bekannte Fallen in GL Compatibility und WebGL:**
  - **`instance uniform` bleibt im Browser null:** Palmen und Tiere wurden schwarz, behoben in 4.6.4 mit eigenem Material je Tier und Pflanze.
  - Es gibt keine Decal-Knoten; Abziehbilder sind flache Vierecke über dem Boden.
  - Keine Threads.
  - Der Service Worker des Exports ist durch `web/dienst.js` ersetzt. Bei veraltetem Stand hilft `?neu=1`.

---

## 6. Werkzeugketten (`herz-und-feder-3d/tools/`)

| Kette | Dokument | Kurz |
|---|---|---|
| Bildwerk (ComfyUI, Z-Image Turbo) | `BILDWERK.md`, `NACHTSCHICHTEN.md` | `bildwerk.bat` (Batch und Python zugleich) rechnet Nächte nach `bildwerk_plan.json`, baut Tafeln mit Messwerten; `einbauen.bat <art>` bringt die Auswahl ins Repo; `pruefe_plan.py` muss vorher grün sein. **Prompt-Regeln:** keine Ziffern, Licht nur als Farbe, „dark …“-Hintergrund, wiederkehrende Figuren als Bausteine `{NEBET}` usw., Texturen „perfectly perpendicular“. |
| Figurenfabrik (Blender-Python) | `WERKSTATT.md` | baut Figuren und Tiere aus Daten auf dem KayKit-Skelett (CC0) |
| Gegnerfabrik | `GEGNERFABRIK.md` | Vorlagenbogen, dann Bild-zu-3D (TripoSG/TRELLIS), dann `aus_netz.py`. **Auf der AMD-Karte ungeprüft.** |
| Bewegungswerk | `BEWEGUNGSWERK.md` | CC0-Bewegungen (Quaternius u. a.) werden auf das KayKit-Skelett umgerechnet, nach `models/anim/` gelegt und über `scripts/bewegungen.gd` eingehängt |
| Videos (MAGI-2) | `BILDWERK.md` 8 | Ogg Theora 1280 × 720 unter `ui/videos/` (heute `titel.ogv`, `sz_auftakt_4.ogv`), dazu WebM und MP4 unter `web/` |
| Ton | `tools/ton/` | ElevenLabs-Rohdaten (`roh/`, 23 MB eingecheckt), Aufbereitung nach Lautheit und Schleife, kleiner Sequenzer. Laut `BESTAND.md` ist der Ton nur gemessen, nicht angehört. |
| Hilfen | | `hol_godot.sh` (Godot holen), `godot_lauf.sh` (höchstens 2 Läufe zugleich, eigener Spielstandordner, `--bild` für xvfb), `sync.bat`/`sync.sh` (PC auf `mac-pc`), `startseite.py`, `sandkorn.py`, `pflanzen_tafel.py`, `ui/zier.py` |

**Nachtplan:**
- gerechnet: Nacht 0 (Proben), Nacht 1 (Szenen), Nacht 6 (Wahl, eingebaut in 4.6.1)
- offen: Nacht 2 (Dinge der Tasche), 4 (Boden und Wand), 5 (Erzählung), 3 (Welt der Stunden 6 bis 12)
- **Regel:** keine neue Bildnacht, bevor die Bilder der letzten eingebaut sind
- 17 offene Einbaustellen für Bilder (Fellmuster, Oberflächen der Stunden 6 bis 12, zweite Wandart, Wasser, Requisiten, Champion-Zeichen, Ladebilder, Lexikonbilder …) stehen in `NACHTSCHICHTEN.md › Einbau im Spiel, offen`

---

## 7. Prüfen und Tests

```
bash herz-und-feder-3d/tools/hol_godot.sh        # lädt Godot nach herz-und-feder-3d/.godot-bin (einmal)
cd herz-und-feder-3d
.godot-bin/Godot_v4.7.2-stable_linux.x86_64 --headless --path . --import
tools/godot_lauf.sh --headless --path . -- --neu --playtest --seed=1
```

- **Erwartet:** `SPIELTEST: … ok, 0 Fehler`, Rückgabewert 0, kein `SCRIPT ERROR`. Dauer etwa 75 Sekunden auf einem freien Rechner.
- **Eigener Lauf am 09.12.2026:** `SPIELTEST: 359 ok, 0 Fehler`, Rückgabewert 0 (etwa 3 Minuten in der Cloud-Sitzung, während zwei weitere Agenten rechneten). Bosstest, Klassentests und Fotos sind in dieser Durchsicht nicht gelaufen.
- **Weitere Läufe:**
  - `--klassentest` (mit `--klasse=<id>`), `--bosstest` (mit `--nur=mahaf,koenig,…`) und `--autotest` brauchen einen Bildschirm: `tools/godot_lauf.sh --bild …`
  - Fotos: `--fotos=1,5,7`, `--baufotos`, `--naturfotos`, `--gruftfotos`, `--wirkfotos=…`, `--szenenfotos`
  - Messungen: `--startmessung`, `--leistung=1`, `--beutemessung`
- **Bekannte Wackler:**
  - Der Bosstest scheitert unter Last; in Ruhe wiederholen.
  - Der Spieltest spielt Eingaben in Echtzeit ein, darum gab es mehrere Korrekturen „schwankte unter Last“.
  - **Mehrere Godot-Läufe zugleich stören einander:** Sie teilen vier Kerne und den Spielstandordner. Darum immer über `tools/godot_lauf.sh`.
- **Was CI prüft:** nur den Spieltest (headless, Desktop). **Nicht in CI:** Bosstest, Klassentests, Autotest, Browser und WebGL, Handy, Gamepad. Browser-Fehler rutschen also durch (siehe die schwarzen Palmen in 4.6.4).
- **Der Spieltest sieht kein Bild.** Für alles Sichtbare gibt es Fotoläufe; bei Pull Requests hängt das Artefakt „bildschirmfotos“ am Lauf.

---

## 8. Verbindliche Regeln (aus `CLAUDE.md`, gelten für jeden Agenten)

1. **Jede Änderung als Pull Request.** `main` veröffentlicht sofort auf GitHub Pages.
2. **Bei jeder Änderung, die man im Spiel merkt, wird `Spiel.FASSUNG` in `scripts/spiel.gd` erhöht.**
3. Neue Kommentare und Texte im Spiel **auf Deutsch, im Ton der vorhandenen**: schlicht, bildhaft, keine Anglizismen. Bezeichner sind ebenfalls deutsch, zum Beispiel `zier`, `gelaende`, `beuteplan`.
4. Der Auftraggeber ist kein Programmierer und hat wenig Zeit: **kleine Schritte, Deutsch, klare Anweisungen zum Ausprobieren.**
5. Vor neuer Arbeit `FAHRPLAN.md` lesen. Wer an `CLAUDE.md` etwas findet, das nicht mehr stimmt, berichtigt es sofort.
6. Prompts für ComfyUI: keine Ziffern, Licht nur als Farbe, weitere Regeln in `BILDWERK.md` 2.
7. Jede Lösung muss **auch im Web und auf dem Handy** laufen: GL Compatibility, keine Threads, wenige Zeichenaufrufe, bei niedriger Grafik eine einfache Fassung.
8. Der Spieltest bleibt grün; jede Lösung bekommt, wo es geht, eine eigene Prüfung.
9. Godot-Läufe gehen über `tools/godot_lauf.sh`, höchstens zwei zugleich.
10. `nebelmark/` wird nicht angefasst.
11. Meldetaste ist **F9**, Protokoll **F10**.
12. Was bewusst **nicht** getan wird (`FAHRPLAN.md` 8):
    - alle zwölf Stunden zugleich ausbauen
    - weitere Klassen, Mehrspieler, offene Welt
    - Englisch, Steam, Rechtliches (kein Verkauf)
    - bezahlte Dienste
    - WebGPU oder gebackene Lightmaps
    - Sprachaufnahmen für alle Figuren, bevor die Texte stehen
    - neue Bildnächte, bevor die letzten Bilder eingebaut sind

---

## 9. Stand und Fahrplan

**Bisherige Etappen (Auszug):**

| Fassung | Inhalt |
|---|---|
| 2.x bis 3.x | 2D-Regeln übernommen, vier Klassen, Fähigkeitenbaum (23 Knoten je Klasse, drei Äste), zwölf Stunden aus dem Samen, Leute, Tiere, Pforte, Erzähler, Klangkulisse, Werkstatt des Ptah, Lexikon |
| 4.0 | drei Akte, Stummer Türhüter in drei Phasen, Schwierigkeit +25 %, klügere Gegner, Eigenheiten je Akt, Gamepad |
| 4.1 | Spieltest bei jedem Pull Request |
| 4.2 | Champions mit neun Eigenschaften, Hüter mit eigenen Mustern, Körperschicht, Ragdoll, 42 neue Bewegungen |
| 4.3 | Geschichte als Thriller, gemalte Oberfläche, 20 von 26 Szenenbildern, bewegter Titel |
| 4.4 | Fotos nach dem Hüter (B2), Entscheidungsbilder im Code (B3), Einführung mit 14 Hinweisen (B4), Gamepad in allen Fenstern (B8), F9-Meldetaste; Sandtor-Szenen und Porträts P25 bis P27 (4.4.1) |
| 4.5 | großer Wurf nach dem Spieltest vom 29.11.: Oberfläche, Händler, Beute, Kampfbild, Pflanzen, Tiere, dünne Mauern, Gelände; Feinschliff 4.5.1 nach unabhängiger Kritik |
| 4.6 | Grüfte mit Lichtkreis und Nebengrüften (4.6.0), Entscheidungs- und Einführungsbilder aus Nacht 6 (4.6.1), Bildrate, Start in Schritten, Sand im Shader (4.6.2), Webfassung auf dem Prozessor, HTML-Video (4.6.3), schwarze Palmen und Tiere im Browser behoben (4.6.4) |

**Etappe B, „Akt 1 rund“** (`FAHRPLAN.md` 3). Der Stand ist hier berichtigt; der Fahrplan selbst ist veraltet:

| # | Was | Tatsächlicher Stand |
|---|---|---|
| B1 | Was dem Auftraggeber beim Durchspielen sonst auffiel: sammeln, ordnen, die drei schlimmsten beheben | weitgehend als `BEFUNDE.md` A bis H in 4.5 gebaut; **alles „vom Auftraggeber zu prüfen“** |
| B2 | Bildschirmfotos sichtbar machen | gebaut in 4.4 |
| B3 | Entscheidungen mit Bild | Code in 4.4, Bilder in 4.6.1 |
| B4 | Einführung | in 4.4 gebaut (14 Hinweise); 8 Bilder `lehr_*` liegen vor |
| B5 | **Schluss von Akt 1**: Rückblick mit Bildern, Abspann, „Akt 2 folgt“ | **offen** (Bilderreihe im Rückblick gebaut, Abspann und klarer Endpunkt nicht belegt) |
| B6 | Sandtor-Bilder und Porträts Nebet, Haremhab, Ba | gebaut in 4.4.1 |
| B7 | **`main.gd` zerlegen** (Ziel: keine Datei über 1.200 Zeilen) | **offen**; `main.gd` ist auf 2.836 Zeilen gewachsen, sechs Dateien liegen über 1.200 |
| B8 | Gamepad überall | gebaut in 4.4; **mit echtem Controller ungeprüft** |
| B9 | **Hüter und Champions von Akt 1 abstimmen** | **offen**, braucht einen Durchgang des Auftraggebers |

**Danach:**
- **Etappe C** (2 Wochen): 3 bis 5 Fremde spielen die Webfassung mit einem Fragezettel, dann urteilt ein unabhängiger Kritiker über Akt 1.
- **Etappe D** (4 bis 6 Monate): Akt 2 schlank, also Stunden 5 bis 8 mit eigenem Landschaftsmerkmal, Apophis als eigener Kampf in drei Phasen, zwei neue Gegnerarten, Nebet als sichtbarer Ba (`models/chars/Ba.glb`), vorläufiges Ende nach Stunde 8.
- **Ziel in einem Jahr:** Stunden 1 bis 8 durchspielbar, als Windows- und Webfassung.
- **Proben mit Tor** (`FAHRPLAN.md` 7):
  - Forward+ für den PC
  - Bild-zu-3D auf der AMD-Karte
  - Musik lokal (ACE-Step)
  - Figurenhaut
  - Bildzeit halbieren

**Offene Befunde, die noch niemand behoben hat:**
- Kritik K7 bis K16 (`BEFUNDE.md`): massive Mauern als graue Blöcke, riesiges Bodenzeichen „feder“, Krugscherben wie Papierschnipsel, klotzige Feuerschale, grüner Ballstrauch in Stunde 7, Stundentitel über dem Hüternamen, überstrahlender Ansagekreis, `--naturfotos`/`--baufotos` scheitern seit dem Zusammenführen
- Offen aus den Grüften:
  - Fallen nur in Gängen
  - kein Schlüssel als Alternative zum Hebel
  - Gruftnamen „des Tia“ passen nicht bei Frauennamen
  - Kleinhüter im Dunkeln nur als Silhouette
- **Nirgends geprüft:** Handy und iPhone/Safari, echter Controller, Bildrate der Webfassung mit Gelände und Video, mehrfaches Hinab und Hinauf in die Grüfte

---

## 10. Review-Befunde (eigene Durchsicht, 09.12.2026)

### 10.1 Stärken

- **Ungewöhnlich gute Dokumentation und Selbstehrlichkeit:**
  - Jedes Dokument trennt „im Spiel“, „geschrieben“, „offen“ und „ungeprüft“.
  - Der Fahrplan hat Tore und eine Liste „was wir nicht tun“.
  - Die Befunde tragen ihren Stand.
- **Testkultur:**
  - Spieltest mit 359 Prüfungen (Bosstest 82, Klassentest 34) bei jedem Pull Request
  - Fotoläufe, Messläufe für Leistung, Start und Beute
  - Protokoll mit Rechenzeit je Teilsystem
  - Meldetaste F9 für den Auftraggeber
- **Klare Erzählung** mit Fährten, falschen Fährten und Entscheidungen, die zurückkommen. Der Thriller-Umbau hat die alten Schwächen der Geschichte (Figur ohne Wunsch, keine Uhr, Gegenspieler zu spät) gezielt behoben.
- **Pipelines mit Prüfungen:**
  - `pruefe_plan.py`
  - Versionsgleichheit von Plan und Skripten
  - Messung der Perspektive und Dämpfung der Helligkeit beim Einbau
- **Web-Leistung wird ernst genommen und gemessen**, statt geraten.

### 10.2 Schwächen und Risiken, nach Schwere

1. **Akt 1 ist gebaut, aber nicht vom Menschen abgenommen.** Fast alles aus 4.4 bis 4.6 steht auf „vom Auftraggeber zu prüfen“. Seit dem 01.12. gibt es keinen neuen Commit auf `main`; die Arbeit ist liegen geblieben. Das größte Risiko ist der Stau beim Abnehmen, nicht der Code.
2. **Architektur: `main.gd` wächst statt zu schrumpfen** (B7 verfehlt). Dazu kommen 1.076 untypisierte `game.`-Zugriffe, 95 `static var` und Dictionaries als Datensätze. Jede Umbenennung ist ein Laufzeitrisiko; der Spieltest ist das einzige Netz.
3. **Prüflücke Browser und Handy:** Die Zielplattform Web und iPhone wird in CI nie ausgeführt. Die letzten zwei Korrekturen waren reine WebGL-Fehler, die der Spieltest nicht sehen konnte.
4. **Wacklige Tests unter Last:** Echtzeit-Eingaben machen Prüfungen zeitabhängig. Bei mehreren Agenten zugleich verschärft sich das; die Schlange in `godot_lauf.sh` hilft, macht aber langsam.
5. **Download-Größe:** Die Texturkompression ist für Desktop **und** Mobil (ETC2/ASTC) eingeschaltet, die Webdatei trägt die Texturen vermutlich doppelt (nicht nachgemessen). Videos liegen dreifach vor; es gibt kein LFS.
6. **Lizenzen:**
   - keine Lizenzdatei auf oberster Ebene
   - Nutzungsrechte von Higgsfield, ElevenLabs und Z-Image Turbo nur „laut Tarif“, nicht schriftlich geprüft
   - die Lizenzliste in `WERKSTATT.md` ist veraltet
   - Kein Verkauf geplant, darum niedrige Priorität, aber bei Etappe C (Fremde spielen) zu klären.
7. **Lieferkette:**
   - Godot wird ohne Prüfsumme geladen.
   - Die Actions hängen an Versions-Tags statt an SHAs.
   - Jeder Push nach `main` geht ohne Freigabe live.
   - `sync.bat` macht `git add -A` mit einer `.gitignore`, die keine `.env` und keine ComfyUI-Ausgaben ausschließt.
8. **Inhaltliche Lücke:** Akt 2 und 3 sind spielerisch Akt-1-Kopien mit anderem Text. Den Hüterbildern 9 bis 12 und den Oberflächen der Stunden 6 bis 12 fehlen Bilder oder Code.

### 10.3 Widersprüche und veraltete Angaben in den Dokumenten (vor Gebrauch berichtigen)

- `CLAUDE.md` und `FAHRPLAN.md` B7 nennen für `main.gd` **2.665 Zeilen**; richtig sind **2.836**.
- `FAHRPLAN.md` (Stand 29.11.) führt B2, B3, B4, B6 und B8 als offen und stellt in Frage 2 die Sandtor-Bilder in Frage. Alles davon ist seit 4.4 bis 4.6.1 gebaut.
- `NACHTSCHICHTEN.md` Punkt 19 sagt „Einführung noch zu bauen“; sie ist gebaut (`einfuehrung.gd`), die Bilder `lehr_*` liegen vor.
- `LIESMICH.md` heißt noch „3D-Fassung 4.0“; der Verlauf der Fassungen 4.1 bis 4.6 fehlt dort und steht nur im Fahrplan und im Git-Verlauf.
- `SPEC_4.0.md` spricht von 97 Prüfungen im Spieltest, der Fahrplan von 147, `BEFUNDE.md` von 270. Der aktuelle Lauf zählt 359.
- Die Lizenzliste in `WERKSTATT.md` nennt Gomo, aber nicht ElevenLabs.

### 10.4 Fehler und Lücken im Spielcode

Aus dem Code gelesen und an den genannten Stellen nachgesehen; im laufenden Spiel nicht nachgestellt. Erst nachstellen, dann beheben.

1. **Entscheidungen lassen sich wiederholen.**
   - `orte.gd › relikt_done` gilt nur für den laufenden Durchgang.
   - `_relic()` (`orte.gd:895ff.`) schaut nicht nach, ob `Spiel.wahl` für diese Stunde schon gesetzt ist.
   - Wer über „Stunde wechseln“ zurückgeht, kann neu wählen, wiegt das Herz erneut und bekommt den Lohn noch einmal. So lässt sich die Waage hochtreiben.
   - Der Lohn am Aktende hat dagegen eine Sperre.
2. **Der Segen des Schreins in der Nebengruft läuft dort nie ab.**
   - `bauwerk.gd:305` setzt `buffs["sachmet"]`.
   - Abgezogen wird die Zeit nur in `orte.tick`, und das ruht in der Gruft.
3. **Die Legende „Sonnenrichter“ (`sun`) ist nicht zu bekommen.**
   - Sie trägt `quest:true` und ist damit vom Zufall ausgenommen.
   - Kein Code erzeugt sie gezielt, obwohl der Kommentar sagt, der König lasse sie fallen.
4. **„Ton aus“ geht beim Neustart verloren:** `Spiel.muted` wird gespeichert und geladen, aber nie gesetzt; M schaltet nur `sfx.muted`.
5. **Die Steuerungsseite ist falsch:** `menue.gd:157` und `LIESMICH.md` sagen „I oder Tab: Tasche“, Tab öffnet aber die Karte.
6. **Kommentar und Code weichen voneinander ab:**
   - Wut des Türhüters: Kommentar „drei Minuten“, Code 150 s
   - Nahkämpfer: Kommentar „höchstens zwei“, Code je Schwierigkeit 2, 4 oder 6
7. **Geschichte und Code weichen voneinander ab:**
   - `GESCHICHTE.md` sagt: Der Hüter der Stunde 10 sei der König, wenn man dessen Namen verkauft hat (Wahl 3). Im Code ist der Hüter immer derselbe.
   - Akt 2 und 3 haben keinen eigenen Endgegner-Ablauf, obwohl `SPEC_4.0.md` ihn vorsieht.
8. **Balance-Risiko für „Nacht 2“:** Gegner wachsen exponentiell mit der Stunde (`1,28^(F−1)`), die Figur nur linear. Ab Stunde 13 ff. wachsen die Zahlen davon.
9. **Kleinigkeiten:**
   - `Spiel.neu3d` wird nirgends benutzt.
   - Das Rotbier wird beim Laden aufgefüllt, weil es nicht gespeichert ist.
   - `laden()` prüft die Werte in `wahl` nicht.


---

## 11. Mögliche Missionen für die Fable-Sitzung (der Auftraggeber wählt eine)

| Mission | Blue Team baut | Red Team greift an |
|---|---|---|
| **M1 Akt 1 abschließen (B5 und B9)** | Schluss von Akt 1 (Rückblick mit Bildern, Abspann, „Akt 2 folgt“), Abstimmung von Hütern und Champions nach Messläufen | spielt als Neuling, sucht Stellen ohne Rückmeldung, misst Unfairness mit Bot und Duell, prüft Web und Handy |
| **M2 `main.gd` zerlegen (B7)** | Kamera, Pforte und Hüterende, Truhen und Beute, Stundenwechsel in eigene Dateien, typisierte Schnittstellen statt `game: Node` | sucht Verhaltensänderungen, Laufzeitfehler, vergessene `game.get`-Pfade, Wackler; vergleicht Spieltest, Bosstest, Klassentests und Fotos vor und nach |
| **M3 Prüfnetz für Web und Handy** | Browser-Lauf in CI (Headless-Chromium mit WebGL über Playwright), Messung der Exportgröße, Abschalten der doppelten Texturkompression, Fotos im Browser | versucht WebGL-Fehler durchzuschmuggeln (z. B. `instance uniform`), prüft Ladezeit und Bildrate, prüft Service Worker und `?neu=1` |
| **M4 Fehler aus 10.4, Kritik K7 bis K16 und offene Gruftpunkte** | Fehlerbehebung mit je einer eigenen Prüfung; Aussehen und Gruftlogik | Fotovergleich, Spieler-Perspektive, Regelverstöße (Web, Zeichenaufrufe) |
| **M5 Dokumente geradeziehen und Lizenzlage** | Fahrplan, `CLAUDE.md`, Verlauf in `LIESMICH.md`, Lizenzliste, `LICENSE` | prüft jede Behauptung gegen Code und Git-Verlauf |
| **M6 Vorbereitung Etappe C** | Fragezettel, Hinweise in der Webfassung, Bericht aus dem Protokoll | spielt wie ein Fremder ohne Vorwissen und meldet die drei größten Stolpersteine |

Empfehlung aus dem Review: **zuerst M5 und die Fehler aus 10.4 (klein, schnell zu belegen), dann M1 oder M3.** M2 ist wichtig, aber teuer und ohne Browserprüfung riskant.

---

## 12. Bauplan für den Prompt: Unteragenten, Blue Team, Red Team

### 12.1 Was Claude Code dafür braucht (Fakten zur Umgebung)

- **Unteragenten:**
  - Das Werkzeug **Agent** startet Helfer, etwa `general-purpose`, `Explore` (nur lesen, Suche), `Plan` (Entwurf) oder `fork` (übernimmt den ganzen Kontext).
  - Mit `isolation: "worktree"` bekommt jeder Helfer einen eigenen Git-Worktree; das hat sich im Projekt bewährt.
  - Helfer laufen im Hintergrund und melden sich mit einem Bericht.
  - **Ein frischer Helfer weiß nur, was im Auftrag steht**: Ziel, Pfade, was schon ausgeschlossen ist, und den Rahmen ausdrücklich nennen.
- **Workflow (viele Agenten deterministisch):**
  - Claude Code darf das Werkzeug **Workflow** nur nutzen, wenn der Nutzer es **selbst ausdrücklich** verlangt, etwa mit „nutze einen Workflow“ oder „orchestriere das mit Unteragenten“, oder mit dem Schlüsselwort **„ultracode“**.
  - **Der Prompt muss diesen Freigabesatz darum wörtlich enthalten**, zum Beispiel: *„Ich erlaube ausdrücklich Mehragenten-Orchestrierung: Nutze einen Workflow mit Unteragenten (Blue Team, Red Team, Schiedsrichter).“*
  - Die Standardgröße liegt bei unter 10 Agenten je Workflow; mehr nur, wenn der Prompt es sagt. **Kosten:** Jeder Agent verbraucht Kontingent; für dieses Projekt reichen 4 bis 8.
- **Engpass der Maschine:** vier Kerne, höchstens **zwei Godot-Läufe zugleich** über `tools/godot_lauf.sh`. Mehr Agenten heißt nicht mehr Tempo bei Tests. Die Läufe müssen in die Schlange.
- **GitHub:** nur `gh api` (REST). Pull Requests nur, wenn der Auftraggeber es will, und nach `CLAUDE.md` ist jede Änderung ein Pull Request. Push auf den Sitzungszweig `claude/…`.
- **Keine Modellnamen** in Commits, Pull Requests oder Code.

### 12.2 Rollen

| Rolle | Auftrag | Werkzeug und Rahmen |
|---|---|---|
| **Orchestrator** (Hauptsitzung, Fable) | liest `CLAUDE.md`, `FAHRPLAN.md`, `BEFUNDE.md`; zerlegt die Mission in Pakete; verteilt; führt zusammen; schreibt den Bericht | einziger, der Pull Requests öffnet und mit dem Auftraggeber spricht |
| **Kundschafter** (1 bis 2, `Explore`) | Ist-Stand je Paket ermitteln: Dateien, Funktionen, bestehende Prüfungen | nur lesen; liefern Fundstellen, keine Meinungen |
| **Blue Team** (2 bis 4, je Paket einer, eigener Worktree) | baut die Lösung, schreibt eine eigene Prüfung im Spieltest, erhöht die Fassung, führt den Spieltest aus | hält die Regeln aus Abschnitt 8 ein; meldet ehrlich, was ungeprüft blieb |
| **Red Team** (2 bis 3, unabhängig) | **bekommt den Code bzw. die Änderung, nicht die Begründung des Blue Teams**; sucht Fehler, Regelverstöße, Web- und Handy-Fallen, Wackler, Verschlechterungen in Fotos und Messwerten, Widersprüche zur Geschichte; versucht jede Behauptung „geprüft“ zu widerlegen | Rollen: (a) **Spieler-Advokat**: Neuling, ungeduldig, Handy; (b) **Technik-Angreifer**: WebGL, Zeichenaufrufe, Laufzeitfehler über `game.`, Speicherstand; (c) **Regelwächter**: `CLAUDE.md`, Deutsch, Fassung, Dokumente |
| **Schiedsrichter** (1, frisch) | wertet jeden Red-Team-Befund: *bestätigt*, *plausibel* oder *verworfen*, mit Beleg (Befehl und Ausgabe oder Datei:Zeile) | nur Bestätigtes geht zurück ans Blue Team |

### 12.3 Ablauf in Runden

1. **Lagebild:** Orchestrator und Kundschafter. Ergebnis ist ein Plan mit 2 bis 4 Paketen, jedes so klein wie ein Pull Request.
2. **Bau:** Blue Team, parallel in Worktrees. Godot-Läufe gehen in die Schlange.
3. **Angriff:** Red Team auf jedes Paket, unabhängig voneinander.
4. **Urteil:** Der Schiedsrichter filtert. Bestätigte Befunde gehen ans Blue Team zurück. **Höchstens zwei Runden** je Paket; danach wird verworfen oder als „offen“ vermerkt.
5. **Tor** (alles muss gelten):
   - Spieltest `0 Fehler`, kein `SCRIPT ERROR`
   - betroffene Fotos oder Messläufe angesehen
   - Fassung erhöht
   - Dokumente nachgezogen (`CLAUDE.md`, Befunde, Fahrplan)
   - keine offenen bestätigten Red-Team-Befunde der Schwere „Fehler“
6. **Zusammenführen und Bericht:**
   - ein Pull Request je Paket, mit der Zeile **„So probierst du es aus“** (höchstens drei Schritte, ohne Fachsprache)
   - ein Abschnitt „Ungeprüft“, ehrlich

### 12.4 Was im fertigen Prompt sonst noch stehen soll

- **Skepsis als Pflicht:** Jede Aussage „geht“ braucht einen Beleg aus einem Lauf. Aussehen wird nur mit Foto geprüft, der Spieltest sieht kein Bild.
- **Kleinheit:** lieber zwei kleine fertige Pull Requests als einen großen halben.
- **Kostenrahmen:** Zahl der Agenten und Runden nach oben begrenzen (Vorschlag: höchstens 8 Agenten, 2 Runden).
- **Haltepunkte:** wo der Auftraggeber entscheiden muss. Dann stoppen und **eine** klare Frage auf Deutsch stellen, statt zu raten. Beispiele:
  - Geschmack beim Aussehen
  - Schwierigkeit
  - Geschichte
  - Lizenzfragen
- **Nicht tun:** die Liste aus Abschnitt 8, Punkt 12; außerdem kein Force-Push auf fremde Zweige, nichts auf `main` direkt, kein Ausschalten von Prüfungen, um grün zu werden.

### 12.5 Gerüst des Ziel-Prompts (zum Ausfüllen)

```
Rolle: Du bist Orchestrator einer Claude-Code-Sitzung (Modell Fable) im Repo Horemhabb/Feder-und-Herz.
Mission: <eine aus Abschnitt 11, ein Satz, mit „fertig, wenn …“>
Freigabe: Ich erlaube ausdrücklich Mehragenten-Orchestrierung. Nutze Unteragenten bzw. einen Workflow
  mit Kundschaftern, Blue Team, Red Team und Schiedsrichter, höchstens <8> Agenten, höchstens <2> Runden je Paket.
Kontext: <Auszug aus Abschnitt 1–10, passend zur Mission>
Regeln: <Abschnitt 8 vollständig>
Rollen und Ablauf: <Abschnitt 12.2 und 12.3>
Tore: <Abschnitt 12.3, Punkt 5>
Bericht an mich: Deutsch, kurz; je PR „So probierst du es aus“; Abschnitt „Ungeprüft“; offene Fragen gesammelt am Ende.
Wenn unklar: eine Frage stellen, nicht raten.
```
