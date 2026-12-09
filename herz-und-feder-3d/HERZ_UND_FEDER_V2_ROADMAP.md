# Herz und Feder 2.0: Qualitäts- und Erlebnisoffensive

Stand 09.12.2026. Ausgangsfassung 4.6.4, erreicht 4.7.1 (über 4.6.5, 4.6.6 und 4.7.0). Die Fassungsnummer des Spiels zählt
weiter; „2.0“ ist nur der Name der Offensive.

## 1. Ausgangszustand (Fassung 4.6.4)

Beurteilt an 43 Fotos aus dem Spiel (Rechnergröße, Gamepad, Handy), am Code und an einer Probe der fertigen
Webfassung im Browser.

**Stark und unangetastet:** Titelbild mit Video, Schriftzug, Fähigkeitssymbole, Bodenzeichen, Porträts, Hüterbilder,
Hüterleiste, Championschild, Gesprächsfenster, Fähigkeitenbaum mit Sternenhimmel.

**Schwach:**

1. **Lesbarkeit.** Rund 100 von 160 Schriftgrößen lagen bei 14 Einheiten oder darunter; in der Leiste unten waren Namen,
   Tasten und Kosten im 720p-Bild 6 bis 8 Pixel hoch. Almendra als Kapitälchen und Fließtext war unter 16 Pixeln kaum
   zu lesen.
2. **Material.** Fenstergrund aus rotbrauner Tierhaut, gestreckt statt gekachelt (Schlieren), im Streit mit dem Blau
   des Titels. Bis zu fünf Goldrahmen ineinander.
3. **Meldungen.** Einführung, Fundmeldungen und Systemhinweise lagen übereinander.
4. **Fenster zu groß.** Tasche, Händler, Einstellungen liefen unten aus dem Bild, am Handy auch der Fähigkeitenbaum.
5. **Gegenstandsbilder** im Stil des europäischen Mittelalters (Nasalhelm, Plattenpanzer, Schnürstiefel).
6. **Fehler:** Doppelklick löste Wahl und Lohn doppelt aus, ein Segen lief in Nebengrüften nicht ab, eine Legende war
   nicht zu bekommen, „Ton aus“ vergaß sich, Texte nannten falsche Tasten.
7. **Paket:** 78,7 MB Webpaket, davon 37 MB unkomprimierte Szenen- und Porträtbilder.
8. **Browser:** Es gab keine Prüfung der fertigen Webfassung; der Spieltest lief nur im Godot-Programm.

## 2. Zielbild

Ein Spieler am Laptop oder Handy sieht in den ersten Sekunden ein ruhiges, wertiges Bild in Nachtblau und Gold, kann
jede Zeile lesen, versteht, was er drücken soll, und kein Fenster und kein Hinweis verdeckt ein anderes. Die
Oberfläche wirkt wie aus der Welt des Spiels: Stein, Gold, Lapis, Fayence, nicht Leder und Ritterrüstung.

## 3. Gestalterische Leitlinie „Duat“

Nacht aus Stein, Licht aus der Laterne, Schmuck in den vier Farben ägyptischer Goldschmiede (Gold, Lapis, Türkis,
Karneol).

- **Grund:** Basalt `#14161D`, gekachelt; Einlagen in `#0B0D13`, Haarlinien `#2C3140`. Papyrus nur für Schriftstücke.
- **Gold** nur für Fensterrahmen, Hauptknopf und Auszeichnung: höchstens zwei Goldebenen je Fenster.
- **Schrift:** Almendra fett für Titel (die Marke), Alegreya für Text, Alegreya Sans in Kapitälchen für Etiketten,
  Alegreya fett mit Tabellenziffern für Zahlen. Untergrenze 15 Einheiten am Rechner, 17 am Handy (`Zier.gr`).
- **Tasten** als gezeichnete Kappen, je Gerät richtig (Tastatur, Gamepad, keine am Handy).
- **Ein Hinweis zur Zeit.** Fenster liegen über allem.
- Texte, Zahlen, Balken und Knöpfe bleiben Godot-Elemente; gemalt werden nur Flächen und Schmuckstücke.

## 4. Umgesetzte Verbesserungen

| Paket | Fassung | Was | Für den Spieler sichtbar |
|---|---|---|---|
| p1 Fehler | 4.6.5 | Doppelklick zählt einmal; Segen läuft in Nebengrüften ab; die Waage wiegt jede Entscheidung nur einmal; Legende „Sonnenrichter“ erhältlich; „Ton aus“ bleibt gespeichert; Texte nennen die richtigen Tasten | ja, in Einzelfällen |
| p2 Oberfläche | 4.6.6 | Neue Schriften und Mindestgröße; Leiste unten ohne Namenszeile, mit Tastenkappen, Restsekunden, Tonsiegel für Gesperrtes, tieferen Kugeln, Vorgabe 90 %; Erfahrungsbalken mit Stufen- und Punktesiegel; Kurzknöpfe oben rechts (Tasche, Fähigkeiten, Karte, Menü); Einführung unten mittig, lesbar; Fenster und Titel liegen über der Leiste | ja, überall |
| p3 Material | 4.7.0 | Basalt statt Fell, weniger Gold; gemalte Bausteine (Gegenstandsbogen, Kugelfassung, Flügelsonne, Tonsiegel, Bilder für Pforte und Niederlage); Fenster passen ins Bild und rollen innen, Kopf mit „Schließen“ bleibt stehen; ein Hinweis zur Zeit; Webpaket 48 statt 79 MB | ja, überall |
| p5 Titel | 4.7.1 | Klassenwahl zeigt die fünf Fähigkeiten als Zeichen statt einer Namenszeile | ja, auf dem Titel |
| p4 Browserprobe | (unsichtbar) | Die fertige Webfassung wird in Chromium geprüft, in Rechner- und Handygröße, auch auf GitHub bei jedem Pull Request | nein |

## 5. Neue Assets (ElevenCreative)

Sieben Generierungen, alle im Spiel. Einzelheiten, Kennungen und Kosten in `ELEVENLABS_BUDGET.md`.

| Datei | Zweck |
|---|---|
| `ui/zier/gemalt/grund_dunkel.webp` | Basalt, nahtlos, Fenstergrund |
| `ui/icons.webp` | Gegenstandsbogen 6 × 6, ägyptisch |
| `ui/zier/gemalt/kugel_fassung.webp` | Goldfassung der Kugeln |
| `ui/zier/gemalt/siegel.webp` | Tonsiegel auf gesperrten Fähigkeiten |
| `ui/zier/gemalt/fluegelsonne.webp` | Flügelsonne über Fenstern, doppelt so fein |
| `ui/szenen/pforte.webp`, `ui/szenen/niederlage.webp` | Hintergründe für „Stunde vollendet“ und Niederlage |

Zugeschnitten und freigestellt mit `tools/ui/gemalt_einbau.py`. Fehlt eine Datei, nimmt das Spiel die alte.

## 6. Budget

**1.707 von 15.000 Credits** (11,4 %). Reserve unangetastet. Kontostand und Protokoll stimmen auf den Credit überein.

## 7. Arbeitspakete und Reihenfolge der Pull Requests

```
main ─ p1 Fehler (4.6.5) ─┬─ p2 Oberfläche (4.6.6) ─ p3 Material (4.7.0) ─ p5 Titel (4.7.1)
                          └─ p4 Browserprobe
```

Zuerst p1 freigeben, dann p2, dann p3 (enthält p2), dann p5 (enthält p3). Jeder Pull Request zeigt nur seine eigenen
Änderungen, weil er auf den vorigen Zweig zielt; nach dem Zusammenführen stellt GitHub den nächsten auf `main` um.
p4 ist unabhängig von p2, p3 und p5 und kann jederzeit nach p1 kommen.
Dieses Dokument und das Budgetprotokoll kommen mit dem Zweig `claude/fervent-lamport-y4v0pm`.

## 8. Entscheidungen

| Entscheidung | Grund |
|---|---|
| Keine gemalten Fensterbilder, nur Bausteine | Lesbar, an jede Bildgröße anpassbar, übersetzbar |
| Almendra bleibt Titelschrift | Sie ist die Marke; nur als Fließtext war sie zu schwer zu lesen |
| Leiste unten 90 % statt 75 % | Bei 75 % waren Tasten und Zahlen 6 Pixel hoch |
| Hinweis „Browser zeichnet ohne Grafikkarte“ bleibt in der Bildmitte | Er ist die wichtigste Abhilfe für Spieler, bei denen das Spiel ruckelt; er wartet aber nicht mehr mit anderen Hinweisen übereinander |
| Szenen und Porträts verlustbehaftet (Güte 0,85) | 33 MB weniger Ladezeit, kein sichtbarer Unterschied (gemessen, mindestens 41,8 dB) |
| Die Waage wiegt jede gespielte Stunde nur einmal; die zweite Nacht ist eine neue Wahl | Sonst ließe sich die Waage durch Wiederholen beliebig füllen. Die Sperre hängt am gespielten Fall, nicht an der Stundennummer: In Nacht 2 (dem Weg aus „Zu schwer“) wiegt dieselbe Stunde neu. **Offen für den Auftraggeber:** Soll beim Wiederholen die neue Wahl die alte ersetzen, statt nicht zu zählen? |
| Kein eigener Konzeptlauf bei ElevenCreative | Der Stil liegt in den vorhandenen Bildern; Bearbeitung mit dem alten Bild als Vorlage hielt Form und Maß |

## 9. Tests

| Prüfung | Ergebnis |
|---|---|
| Spieltest p1 | 371 ok, 0 Fehler |
| Spieltest p2 (enthält p1) | 392 ok, 0 Fehler |
| Spieltest p3 (enthält p2) | 423 ok, 0 Fehler |
| Spieltest p5 (enthält p3) | 424 ok, 0 Fehler |
| Browserprobe Gesamtstand, Rechner 1280 × 720 | 5 ok, 0 Fehler |
| Browserprobe Gesamtstand, Handy 844 × 390 mit Berührung | 5 ok, 0 Fehler |
| Sichtprüfung | Fotos vorher und nachher, Rechner, Gamepad und Handy; Ausschnitte bis 300 % |
| Red Team Spieler und Technik, Schiedsrichter | siehe Abschnitt 11 |

## 10. Bekannte Einschränkungen

- **Nicht auf einem echten iPhone geprüft.** Die Browserprobe ist Chromium in Handygröße, kein Safari.
- Alle Browserproben laufen ohne Grafikkarte (Software-Grafik); Bildraten sagen dort nichts über echte Geräte.
- Die Flügelsonne des Grafikkarten-Hinweises berührt die Zeile „Die Pforte der Stunde steht offen“, wenn beides
  zugleich steht.

## 11. Gegenprüfung (Red Team)

Zwei Prüfer griffen den Stand 4.7.1 an, ohne die Begründungen der Bauenden zu kennen: einer als Spieler (Fotos am
Rechner, am Handy und im Browser), einer als Techniker (Code, Abläufe, Werkzeuge). Ein dritter, der Schiedsrichter,
prüfte jeden Fund selbst nach (eigene Fotos in drei Bildgrößen, Vergleich mit 4.6.4, eigener Spieltest) und urteilte:
Bestätigt, Plausibel (nur im Code belegt) oder Verworfen. Er trennte dabei, was neu ist und was es schon vorher gab.

**30 Funde: 24 bestätigt oder plausibel, 4 verworfen, 1 war schon behoben, 1 ist Teil eines anderen (T2 = S8).**

Vor der Freigabe behoben (alles Neue ab mittlerer Schwere und das Billige):

| Fund | Was war | Behoben in |
|---|---|---|
| T1 (hoch) | „Durch die Pforte gehen“ lag am Handy unter dem Bildrand | p3: Knöpfe stehen fest unter dem Rollbereich; neue Prüfung |
| S8, T2 | Einführungshinweis am Handy über Stundenbanner und Figur | p2: am Handy oben mittig; neue Prüfung |
| T3 | Erfahrungsbalken und Wort der Waage lagen über Ansagen | p2/p3: Ansagen und Hinweise darüber, ein Hinweis zur Zeit |
| T4 (alt, hörbar) | Herzschlag und Puls der Lebenskugel liefen immer, auch bei vollem Leben | p2 |
| T5 | Leistenplätze zeichneten ohne Grund jedes Bild neu | p2 |
| S5 | Punktesiegel blieb nach dem Ausgeben stehen | p2 |
| T6 | Die Waage-Sperre galt für die Stundennummer, sperrte also auch Nacht 2 | p1: Sperre je gespielter Stunde |
| T12 | Spieltest räumte Ansagen vorzeitig weg (Meldung im Protokoll) | p3 |
| T13 | Legende „Sonnenrichter“ nach Verkauf erneut zu bekommen | p1: einmal je Figur |
| T15 | Browserprobe: Webserver brach bei Ordnern ab, Dateiarten fehlten | p4 |

Verworfen: S7 (nur ein Fehler im Fotoablauf, trotzdem behoben), S12 (die Fassung im Ladebild stimmt im
veröffentlichten Bau), T11 (kein Sonderfall), T14 (das Minuszeichen kommt aus der Ersatzschrift). Die übrigen Funde
stehen in Abschnitt 12.

## 12. Offene Aufgaben (nach Nutzen)

1. **Titel und Klassenwahl, Rest:** Wahl ohne Kasten, „Schaukasten“ ins Spielmenü, „Weiter: Stunde n“ bei
   vorhandenem Spielstand (Konzept Änderung 5; die fünf Fähigkeitszeichen kamen mit p5).
2. **Regie für Meldungen** vollständig: eine Ereigniszone, eine Untertitelzone, Systemhinweise auf den Titel.
3. **Tasche zweispaltig** mit Reitern, Händlerliste rollt in ihrer Spalte, Einstellungen mit Reitern.
4. **Karte:** Zeichen statt gleicher Punkte.
5. **Baum:** Detailspalte füllen, nur ein „Steigern“-Knopf.
6. **Erste 15 Minuten:** erste Fähigkeit von Anfang an gelernt, kürzere erste Stundentafel, „[E] Sprechen“ als Kappe.
7. Probe auf einem echten iPhone.

**Aus der Gegenprüfung, für später** (meist schon in 4.6.4 vorhanden, alle niedrig bis mittel):

- **Handy-Gestaltung insgesamt** (S2, S3, S9, S10): Ansagen reichen am kleinen Handy in die Leiste, „Ausweichen“
  deckt die Zahl der Kraftkugel, lange Fenster zeigen nur eine dünne Linie als Hinweis aufs Rollen, Knöpfe im Menü und
  „Überspringen“ sind mit rund 26 Bildpunkten zu klein für den Daumen.
- **S4:** Kurzmeldungen haben keinen Zeilenumbruch und laufen am Handy rechts aus dem Bild.
- **S11:** Held und Hirte stehen im Weltblick des Auftakts in Grundhaltung (Arme waagrecht).
- **S6:** Im Browser zeigt die Legende der Karte Kästchen statt ●▮○ (der Browser hat die Zeichen nicht); besser zeichnen.
- **S13:** Im Menü sieht die gewählte Stufe aus wie eine gesperrte. **S14:** Die Flügelsonne berührt die Zeile darunter.
  **S15:** Bei „Minimal“ ist das 3D-Bild grob (35 % Auflösung, gewollt).
- **T7:** Wer je die Leistengröße einstellte, behält 75 % statt der neuen Vorgabe 90 %. **T8:** Auf dem Punkte-Schild
  steht am Gamepad „B“, der Baum liegt aber auf Steuerkreuz hoch. **T9:** Zeiger über einer Kugel hält die Figur an.
  **T10:** Am Handy löst die Fähigkeit beim Aufsetzen aus, ihr Name erscheint erst danach.
- Nebenbefund: „slot >= slot_max“ im Protokoll, auch auf 4.6.4; Ursache offen.
