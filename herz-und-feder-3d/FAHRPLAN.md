# Fahrplan: von Akt 1 zum runden Spiel

> **Abgelöst am 25.12.2026 durch `ROADMAPS.md`.** Aus Etappe B sind B1 bis B4 und B8 erledigt. Weiter gültig sind hier nur
> Abschnitt 7 (Proben mit Tor) und die Liste „was wir nicht tun“ in Abschnitt 8. Der Rest bleibt als Verlauf stehen.

Stand 29.11.2026, Fassung 3. Der Auftraggeber hat Akt 1 (Stunden 1 bis 4) zum ersten Mal ganz durchgespielt.
Fassung 2 (23.11.) beruhte auf Berichten von Spieldirektor, Technikdirektor und einem unabhängigen Kritiker; ihre Einwände gelten weiter und stehen gekürzt in Abschnitt 8.

## 1. Kurzfassung

- **Engpass ist die Aufmerksamkeit des Auftraggebers** (bis 5 Stunden je Woche), nicht der Code. Darum: kleine Pull Requests, jeder mit einer Zeile „So probierst du es aus“.
- **Nächstes Ziel (Etappe B, etwa 6 Wochen):** Akt 1 ist ein rundes Ganzes: Einführung, Entscheidungen mit Bild, sichtbarer Schluss. Erst dann spielen Fremde (Etappe C).
- **Neu gelernt aus dem Durchspielen:** Der Spieltest prüft Regeln, aber kein Bild. Dass Namen hinter Säulen und hinter der Pforte verschwanden, konnte er nicht merken; die Fotos des Baus zeigen keinen Moment nach dem Hüter. Darum rücken die **Bildschirmfotos** nach vorn (B2).
- **Ziel in einem Jahr** bleibt: Stunden 1 bis 8 durchspielbar, Windows- und Webfassung. Akt 3 in dieser Zeit ist unwahrscheinlich.

## 2. Was seit Fassung 2 erledigt ist

| Was | Fassung |
|---|---|
| Spieltest bei jedem Pull Request (heute 147 Prüfungen) | 4.1 |
| Champions mit neun Eigenschaften, Hüter mit eigenen Kampfmustern, Körperschicht, Ragdoll, Trefferstopp, 42 neue Bewegungen | 4.2 |
| Geschichte als Thriller, Rückbezüge der Entscheidungen, Rückblick am Ende von Akt 1 (als Text) | 4.3 |
| Fehler „Ruder erscheint, obwohl verbrannt“ behoben | 4.3 |
| 20 von 26 Szenenbildern, gemalte Oberfläche, Bodenzeichen, Effektbilder, Friese | 4.3.1, 4.3.2 |
| **Namen von Gegnern, Beute, Truhen und Leuten stehen immer vorn** (verschwanden hinter Säulen, Mauern und der Pforte) | 4.3.3 |
| **Bewegtes Titelbild** (MAGI-2, zehn Sekunden als Schleife, `ui/videos/titel.ogv`); und das bewegte Tor im Auftakt | 4.3.3, 4.3.4 |
| B2 Fotos nach dem Hüter, B3 Code für die Entscheidungsbilder (Bilder kommen aus Nacht 6), B4 Einführung (14 Hinweise, abschaltbar), B8 Gamepad in allen Fenstern und Regler für Musik, Geräusche, Stimmen; Meldetaste F9 (Protokoll jetzt F10) | 4.4.0 |
| **Großer Wurf nach dem Spieltest vom 29.11.** (`BEFUNDE.md`): neue Oberfläche (Aufgabenliste, Aufstieg, Erfahrungsbalken, Waage, Lohn der Feuerschalen, Grafik-Automatik), Händler und neue Beuteregeln, Kampfbild (Strahl, Pfeile, Seelenlicht, Phiolen), Pflanzen, Standbilder, Tiere mit Versteck, dünne Mauern mit Türen und eingerichteten Häusern, Säulengang, Gelände mit Dünen, Titel mit Vorhang und Video auf der Ladeseite | 4.5.0 |
| Feinschliff nach unabhängiger Kritik (untere Leiste, Felsen, Strahl, Palme, Pflaster, Karten, Aufgabenliste halb so groß) | 4.5.1 |
| **Grüfte mit Diablo-Gefühl:** Lichtkreis der Laterne, freiwillige Nebengruft je Stunde mit Türen, Hebel, Fallen, Sarkophagen, Schatzkammer, Kleinhüter und einer Wahl über Herzen aus Sandtor | 4.6.0 |

## 3. Etappe B: Akt 1 rund (etwa 6 Wochen, Auftraggeber etwa 20 Stunden)

In dieser Reihenfolge. Jede Zeile ist ein eigener Pull Request.

| # | Was | Fertig, wenn | Auftraggeber |
|---|---|---|---|
| B1 | **Was dir beim Durchspielen sonst aufgefallen ist** (siehe Abschnitt 4): sammeln, nach Schwere ordnen, die drei schlimmsten beheben | du merkst sie beim zweiten Durchgang nicht mehr | 30 min erzählen |
| B2 | **Bildschirmfotos sichtbar machen**: Der Bau fotografiert schon alle zwölf Stunden (Job `fotos`, Artefakt „bildschirmfotos“), aber das Artefakt ist schwer zu finden und zeigt keinen Moment nach dem Hüter. Ergänzen: ein Bild nach dem Hüter (Pforte und Beute), und eine Übersicht direkt im Pull Request | du siehst Änderungen, ohne zu starten | – |
| B3 | **Entscheidungen mit Bild** (Nacht 6): das Bild des Ausgangs im Entscheidungsfenster, die vier Bilder im Rückblick am Ende von Akt 1 | jede Wahl der Stunden 1 bis 4 hat ein Bild | Tafeln ansehen, 20 min |
| B4 | **Einführung** in den ersten fünf Minuten, abschaltbar, mit den acht Bildern aus Nacht 6 (Laterne, Trank, Seelenkrug, Schrein, Feuer, Pforte, Champion, Truhe) | ein Neuling kommt ohne Erklärung durch Stunde 1 | einmal mit neuer Figur spielen |
| B5 | **Schluss von Akt 1**: Rückblick mit Bildern, Abspann, ein klarer Punkt zum Aufhören („Akt 2 folgt“) | nach Stunde 4 fühlt es sich wie ein Ende an | 15 min |
| B6 | **Sandtor am Anfang**: die fünf Szenenbilder in Sandtor und die Porträts von Nebet, Haremhab und Ba fehlen noch (siehe Abschnitt 4, Frage 2) | der Auftakt zeigt gemalte Bilder statt Ersatz | eine Antwort |
| B7 | `main.gd` zerlegen (heute 2.665 Zeilen, wächst weiter): Kamera, Pforte und Hüterende, Truhen und Beute, Stundenwechsel in eigene Dateien, Schritt für Schritt hinter den Tests | keine Datei über 1.200 Zeilen, Tests grün | – |
| B8 | Gamepad auch in Klassenwahl, Tasche und Menü; eigener Regler für Geräusche | | 10 min probieren |
| B9 | Schwierigkeit der Hüter und Champions von Akt 1 an deinem Durchgang abstimmen | kein Kampf fühlt sich unfair an, keiner zu leicht | Eindruck je Hüter in einem Satz |

## 4. Fragen an den Auftraggeber

1. **Was ist dir beim Durchspielen sonst aufgefallen?** Am besten je Stunde ein Satz: Was war schön, wo hast du gestutzt, was war zu schwer oder zu leicht, wo wusstest du nicht weiter?
2. **Sandtor-Bilder und Nebet:** Aus Nacht 1 sind die fünf Bilder in Sandtor, die Lichter über dem Auftakt und die Porträts von Nebet, Haremhab und Ba nicht eingebaut. Im Plan steht nicht, warum. Wurden sie gerechnet und haben nicht getragen (dann brauchen sie einen zweiten Anlauf mit anderen Worten), oder hat die Nacht sie nicht erreicht (dann reicht `.\bildwerk.bat nacht 1` noch einmal, Fertiges wird übersprungen)?
3. **Welche Nacht als Nächstes?** Vorschlag in Abschnitt 5.

## 5. Nachtschichten: Reihenfolge ab jetzt

Gerechnet sind Nacht 0 (Proben) und Nacht 1 (Szenen). Vorschlag für die nächsten Nächte, nach Nutzen für Akt 1:

| Reihenfolge | Nacht | Warum jetzt | Wirkt im Spiel |
|---|---|---|---|
| 1 | **6 Wahl** (neu) | trägt B3, B4 und B5, also genau Etappe B | nach Code (Claude) |
| 2 | 2 Dinge | alle Gegenstände der Tasche ägyptisch, die sieht man in jeder Minute | sofort |
| 3 | 4 Boden und Wand | Risse, Scherben, Reliefs: gegen die leeren Flächen, auch in Akt 1 | nach Code |
| 4 | 5 Erzählung | Ladebilder und Titel; Hüter 9 bis 12 erst für Akt 3 nötig | teils sofort |
| 5 | 3 Welt | Oberflächen der Stunden 6 bis 12: erst mit Etappe D | nach Code |

Befehle und Erklärung: `NACHTSCHICHTEN.md`. Bilder, die Code brauchen, baut Claude ein, bevor die nächste Nacht dieser Art läuft; sonst stauen sich ungenutzte Bilder.

## 6. Danach

### Etappe C: Fremde spielen (2 Wochen, Auftraggeber etwa 6 Stunden)

Drei bis fünf Leute bekommen den Link zur Webfassung und einen Fragezettel mit fünf Fragen. Die drei häufigsten Stolpersteine werden behoben, dann urteilt ein unabhängiger Kritiker über Akt 1.

### Etappe D: Akt 2, schlank (4 bis 6 Monate, Auftraggeber etwa 60 Stunden)

| Was | Fertig, wenn |
|---|---|
| Stunden 5 bis 8 mit eigenem Landschaftsmerkmal und eigenen Oberflächen (Nacht 3) | Stunde 6 fühlt sich nicht wie Stunde 2 an |
| Ein eigener Kampf: Apophis (Stunde 7) nach dem Muster des Türhüters | drei Phasen, eigene Arena |
| Zwei neue Gegnerarten aus der Gegnerfabrik (Bild-zu-3D auf dem PC proben) | |
| Nebet als sichtbarer Ba auf der Schulter (`models/chars/Ba.glb`) | sie fliegt mit, spricht, wird ab Stunde 6 durchscheinend |
| Offene Fäden schließen (Ba ohne Namen, wer die Leute sind, Buchseiten 13 bis 24); vorläufiges Ende nach Stunde 8 | |

### Ohne Termin

Eigener Kampf für den Sammler, Akt 3, mehrere Speicherplätze, Klassensätze an der Waage.

## 7. Proben mit Tor

Jede Probe ist ein kleiner Versuch. Besteht sie ihr Tor nicht, wird der Weg verworfen und vermerkt.

| Probe | Wann | Umfang | Tor |
|---|---|---|---|
| **Forward+ für den PC** (Volumennebel, Umgebungsverdeckung, weichere Schatten) | nach Etappe B | ein Tag: Stunde 1 mit umgeschaltetem Renderer und einem einzigen Helligkeitsfaktor | sieht ohne Abstimmung je Stunde klar besser aus und läuft neben ComfyUI flüssig |
| **Bild-zu-3D auf der AMD-Karte** (`GEGNERFABRIK.md`) | in Etappe B, ein Abend | eine Vorlage aus Nacht 1 | ein Gegner läuft im Spiel ohne Handarbeit |
| **Musik lokal** (ACE-Step auf der AMD-Karte) | nach Etappe C | ein Abend, dann Nachtläufe | ein Stück klingt nicht schlechter als die jetzige Musik und läuft als Schleife |
| **Figurenhaut** | in Etappe D | eine Figur | im Spiel bei 60 bis 90 Pixel Höhe sichtbar besser |
| **Bildzeit halbieren** (512 Pixel plus Hochskalieren) | vor der nächsten großen Bildnacht | ein Abend | mindestens ein Drittel schneller bei gleicher Güte |

## 8. Wie gearbeitet wird, und was wir nicht tun

- **Claude** arbeitet in Cloud-Sitzungen, startet das Spiel dort selbst und prüft mit dem Spieltest. Jede Änderung ist ein Pull Request; `main` veröffentlicht sofort.
- **Der Auftraggeber** spielt je Woche 30 Minuten, bestätigt die Vorauswahl bei Bildern und führt Pull Requests zusammen.
- **Der PC** rechnet nachts, solange Bildstufen offen sind. Claude trifft die Vorauswahl auf den Tafeln.
- **Möglicher Hebel:** eine geplante wöchentliche Sitzung, die den nächsten offenen Posten aus Abschnitt 3 bearbeitet und einen Pull Request öffnet. Noch nicht eingerichtet; der Auftraggeber entscheidet.

| Nicht | Grund |
|---|---|
| Alle zwölf Stunden zugleich ausbauen | Akt für Akt, jeder abgeschlossen |
| Weitere Klassen, Mehrspieler, offene Welt | sprengt den Rahmen |
| Englisch, Steam, Rechtliches | kein Verkauf geplant (Lernprojekt) |
| Bezahlte Dienste | nur mit ausdrücklichem Auftrag und fester Obergrenze (4.7: ElevenCreative für sieben Bausteine der Oberfläche, `ELEVENLABS_BUDGET.md`); sonst offen und lokal |
| WebGPU, gebackene Lightmaps | kein offizieller Weg, Karten entstehen im Code |
| Sprachaufnahmen für alle Figuren | erst wenn die Texte stehen |
| Neue Bildnächte, bevor die Bilder der letzten eingebaut sind | sonst stauen sich Bilder, die niemand sieht |

## 9. Ungeprüfte Annahmen

- Die Wochen- und Stundenangaben sind Schätzungen, keine Messung. Fassung 2 schätzte 6 bis 8 Wochen für Etappe B; tatsächlich ging die Zeit seither in die Grundlagen (4.2) und die Geschichte (4.3); Einführung und Schluss von Akt 1 fehlen noch.
- Ob die Entscheidungsbilder tragen, zeigt erst Nacht 6. Figuren von hinten und Gegenstände tragen bisher gut; Gesichter, Hände und seltene Wesen (Sternenmensch, Skorpiongöttin) sind die Schwachstellen.
- Die Korrektur der Namen (4.3.3) ist mit dem Spieltest geprüft, aber nicht im Bild: Schilder stehen jetzt auch vor der eigenen Figur und scheinen durch Mauern. Ob das stört, zeigt dein nächster Durchgang.
- Kein offenes Tonmodell und kein Bild-zu-3D ist auf der RX 6800 XT ausprobiert.
