# Angriff auf das ganze Projekt, Dezember 2026

Vier angreifende Teams (Spieler, Technik, Inhalt, Projekt) haben Fassung 4.7.1 geprüft, die schwersten Funde wurden
nachgeprüft, drei bauende Teams haben behoben, was klein und eindeutig war. Diese Seite hält fest, was gefunden wurde
und was offen ist.

## Behoben

| Fund | Wo |
|---|---|
| Hardcore-Figur stand nach dem Tod wieder im Spielstand | 4.7.2 |
| Erfahrung und Scherben seit dem letzten Speichern gingen verloren; kaputter Spielstand wurde überschrieben | 4.7.2 |
| Besuchte Nebengrüfte blieben im Speicher (rund 10 MB je Besuch), beim Wiederholen der Stunde stimmte dort nichts mehr | 4.7.2 |
| Esc beim Aktlohn nahm das dritte Stück; Sonnenrichter fiel nie wieder; König begann mit altem Fenster; Spiel lief hinter anderen Fenstern weiter; Szene lag über dem Pfortenfenster | 4.7.2 |
| Pflichthinweise (Gomo Sounds, Godot) fehlten | 4.7.2, `LIZENZEN.md` |
| Schalen und Krüge überstimmten jede Entscheidung auf der Herzwaage | 4.8.0 |
| Hüter ab Stunde 6 sprachen die Sätze fremder Hüter; drei Widersprüche in der Geschichte | 4.8.0 |
| Erste Minuten, wiederkehrende Hinweise, rosa Geschosse, Hüterbeute in der Pforte, abgeschnittene Erklärzeilen | 4.8.1, **in Arbeit** |
| `sync.bat` konnte fremde Arbeit überschreiben; die Browserprobe hielt eine kaputte Fassung nicht auf | Pull Request 81 |
| Wackelige Prüfung: Die Figur wurde zufällig auf die Grufttreppe gesetzt, das Spiel stand | 4.7.2 |

## Offen, gehört in einen Weg (`ROADMAPS.md`)

| Fund | Weg |
|---|---|
| „Normal“ ungefährlich; Stunde 5 leichter als 4; letzter Hüter ohne Gewicht | A2 |
| Jede Stunde hat dieselbe Aufgabenliste | A3 |
| Entscheidungen haben kaum sichtbare Folgen, die Figur antwortet immer mit einem von zwei Sätzen | B1, B2 |
| Akt 3 fast ohne Stimmen und mit wenig Bildern; zweite Nacht entwertet das Ende; kein Abspann | C |
| Stunden 3 bis 9 sehr dunkel (an echten Bildschirmen ungeprüft) | A, nach deinem Eindruck |
| Figur bleibt an Stellen hängen, die als frei gelten; Klicklauf ohne Wegsuche | D4 |
| Kartenzeichen kaum zu unterscheiden | D3 |
| Dornen, Beuteglück und Sprung der Gazelle bewirken kaum etwas | A4 |
| Erstbesuch lädt bis zu 87 MB | D2 |

## Offen, nur der Auftraggeber kann es tun

| Was | Warum |
|---|---|
| `tools/ton/roh/` (228 Rohtöne) sichern und löschen, oder das Repository privat stellen | ElevenLabs erlaubt keine einzelnen Dateien |
| Klären, wo und in welchem Tarif die beiden MAGI-2-Videos entstanden | ohne Beleg kein Verkauf |
| In GitHub „Keep my email addresses private“ einschalten | die private Adresse steht in jedem Zusammenführen öffentlich |
| `main` schützen: nur Pull Requests mit grüner Prüfung | heute kann man versehentlich direkt schreiben |
| Veröffentlichung „neueste“ vom 16.11. löschen; Pull Request 49 schließen | beide veraltet |

## Nicht geprüft

Echtes Handy, iPhone, Safari, echtes Windows, Controller, Ton und Stimmen nach Gehör, stundenlanges Spielen, ein
vollständiger Durchlauf von Stunde 1 bis 12 am Stück. **Und kein einziger fremder Mensch hat das Spiel gespielt.**
