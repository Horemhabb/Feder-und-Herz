# ElevenLabs-Budget für die Offensive „Version 2.0“

Harte Grenze: **15.000 Credits** für alles zusammen (Bilder, Bearbeitung, Varianten, Hochskalieren, Fehlversuche).
Nur der Orchestrator löst Generierungen aus. Keine Aufstockung, kein Tarifwechsel, keine anderen bezahlten Dienste.

## Stand des Kontos

| Zeitpunkt | Verbraucht (Konto gesamt) | Grenze des Kontos | Frei |
|---|---:|---:|---:|
| 09.12.2026, vor der ersten Generierung | 17.481 | 34.739 | 17.258 |
| 09.12.2026, 16:54 UTC, nach Nr. 7 | 19.188 | 34.739 | 15.551 |
| 09.12.2026, Abschlussprüfung | 19.188 | 34.739 | 15.551 |

**Verbraucht für diesen Auftrag: 1.707 von 15.000 Credits (11,4 %).** Der Kontostand stimmt auf den Credit genau mit der
Summe des Protokolls überein (17.481 + 1.707 = 19.188). Nach Nr. 7 wurde nichts mehr erzeugt.

Das Konto (Tarif „Starter“) hat vor Beginn nur 17.258 Credits frei. Würden die 15.000 ganz ausgeschöpft, blieben für den Rest des Monats etwa 2.250 für Stimmen und Ton. Auch darum wird sparsam gearbeitet.

## Geprüfter Connector

Zwei ElevenLabs-Connectoren sind verbunden: ein eingeschränkter (nur Stimme) und der vollständige Kreativ-Connector mit Bild, Bildbearbeitung und Video. Benutzt wird nur der vollständige, und davon nur Bild und Bildbearbeitung.

## Preise (vor jeder Generierung mit `estimate_only` ermittelt, ein Bild)

| Modell | Einstellung | Credits je Bild |
|---|---|---:|
| GPT Image 2.5 Sunburst | 1K, 1:1, Güte niedrig, deckend | 54 |
| Seedream 5.5 | 1K, 1:1, durchsichtig | 73 |
| GPT Image 2.5 Sunburst | 1K, 1:1, Güte mittel, durchsichtig | 98 |
| Seedream 5.5 | 2K, 16:9 (Voreinstellung) | 98 |
| GPT Image 2.5 Sunburst | 1K, 16:9, Güte hoch (Voreinstellung) | 190 |
| Nano Banana 3 | Voreinstellung | 204 |
| Recraft V4.1 | Voreinstellung | 242 |
| FLUX 3 Image | Voreinstellung | 291 |
| GPT Image 2.5 Sunburst | 1K, 1:1, Güte hoch, durchsichtig | 337 |
| Nano Banana 2 | Voreinstellung | 406 |

Schätzungen kosten nichts. Regel: Jede Anfrage bleibt unter 1.500 Credits, die nächste startet erst, wenn die vorige fertig und verbucht ist.

## Aufteilung

| Bereich | Höchstens | Verbraucht |
|---|---:|---:|
| Erste Stil- und Konzeptentwürfe | 1.200 | 0 (der Stil kam aus den vorhandenen Spielbildern, kein eigener Entwurfslauf) |
| Flächen und Elemente der Oberfläche | 5.800 | 1.186 (Nr. 1, 3, 5, 6, 7) |
| Symbole und Spielgrafik | 4.000 | 521 (Nr. 2, 4) |
| Gezielte Überarbeitung | 1.500 | 0 |
| Gesperrte Reserve | 2.500 | 0 (nicht angetastet) |
| **Summe** | **15.000** | **1.707** |

## Protokoll

| Nr. | Datum | Zweck | Modell und Einstellung | Varianten | Schätzung | Tatsächlich | Summe | Rest von 15.000 | Ergebnis und Auswahl | Kennung (Flow / Knoten) |
|---|---|---|---|---:|---:|---:|---:|---:|---|---|
| 1 | 09.12. 16:46 | Fenstergrund „Basalt“, nahtlos kachelbar (`grund_dunkel`) | GPT Image 2.5 Sunburst, 1K, 1:1, Güte mittel, deckend | 2 | 196 | 196 (2 × 98) | 196 | 14.804 | beide brauchbar; gewählt Nr. 1 (ruhiger) | Flow 7LeNgS2oX7L3HRyA7M86 / b0h7yOodAuxDg9OkNHNf |
| 2 | 09.12. 16:49 | Gegenstandsbogen 6 × 6, ägyptisch (Bearbeitung, alter Bogen als Vorlage) | GPT Image 2.5 Sunburst, 2K, 1:1, Güte mittel, durchsichtig, 1 Vorlage (Güte hoch hätte 909 gekostet) | 1 | 423 | 423 | 619 | 14.381 | alle 36 Felder im Raster; übernommen (`ui/icons.webp`) | Flow 7LeNgS2oX7L3HRyA7M86 / VTbcvOzlhzaJNEgZavG2 |
| 3 | 09.12. 16:51 | Goldfassung der Kugeln (Bearbeitung, alte Fassung als Vorlage) | GPT Image 2.5 Sunburst, 1K, 1:1, Güte hoch, durchsichtig, 1 Vorlage | 1 | 580 | 580 | 1.199 | 13.801 | übernommen; Loch 0,625 der halben Breite, im Spiel eingepasst | Flow 7LeNgS2oX7L3HRyA7M86 / NijCi6Qg1pzzRtMFJvAi |
| 4 | 09.12. 16:51 | Tonsiegel für gesperrte Fähigkeiten (`siegel`) | GPT Image 2.5 Sunburst, 1K, 1:1, Güte mittel, durchsichtig | 1 | 98 | 98 | 1.297 | 13.703 | übernommen | Flow 7LeNgS2oX7L3HRyA7M86 / sMiydcrFFRUCQ4JBVydX |
| 5 | 09.12. 16:51 | Hintergrund „Stunde vollendet“ (`pforte`) | GPT Image 2.5 Sunburst, 1K, 16:9, Güte mittel, deckend | 1 | 63 | 63 | 1.360 | 13.640 | übernommen (`ui/szenen/pforte.webp`) | Flow 7LeNgS2oX7L3HRyA7M86 / MSCgJjEsPiMK6wnT0p1w |
| 6 | 09.12. 16:51 | Hintergrund Niederlage (`niederlage`) | GPT Image 2.5 Sunburst, 1K, 16:9, Güte mittel, deckend | 1 | 63 | 63 | 1.423 | 13.577 | übernommen (`ui/szenen/niederlage.webp`) | Flow 7LeNgS2oX7L3HRyA7M86 / nDlZZQXhwUt7vDVIbFpl |
| 7 | 09.12. 16:53 | Flügelsonne (Bearbeitung, alte Flügelsonne als Vorlage) | GPT Image 2.5 Sunburst, 1K, 3:1, Güte mittel, durchsichtig, 1 Vorlage | 1 | 284 | 284 | 1.707 | 13.293 | übernommen (doppelt so fein, gleich groß gezeichnet) | Flow 7LeNgS2oX7L3HRyA7M86 / 2qebjdQNkcvykxXp2jXX |

Alle sieben Bilder sind im Spiel. Keine Anfrage lag über 1.500 Credits, keine wurde wiederholt, keine schlug fehl.
Jede Schätzung (`estimate_only`) stimmte mit der Abbuchung überein. Die Rohbilder wurden mit
`tools/ui/gemalt_einbau.py` zugeschnitten, freigestellt und verkleinert; darin steht nichts geschrieben, keine Zahlen,
keine Wasserzeichen.

## Was bewusst nicht erzeugt wurde

- Keine ganzen Fensterbilder oder Bildschirmhintergründe für die Oberfläche: Texte, Zahlen, Balken und Knöpfe bleiben
  Godot-Elemente, sonst wären sie weder lesbar noch übersetzbar noch an andere Bildgrößen anpassbar.
- Kein Titelbild und keine neuen Szenen: Die vorhandenen Bilder aus ComfyUI tragen den Stil schon; ein fremdes Modell
  hätte ihn verwässert.
- Keine Varianten „auf Vorrat“: Bei Nr. 2 bis 7 genügte je ein Bild, weil die Vorlage (altes Bild) die Form festlegte.
