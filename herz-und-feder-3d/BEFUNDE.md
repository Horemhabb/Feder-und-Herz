# Befunde aus dem Spieltest vom 29.11.2026

Der Auftraggeber hat Akt 1 gründlich durchgespielt (etwa 20 Minuten, Webfassung 4.3.4, Wüstenjägerin und Eidträger). Seine Hinweise, nach Themen geordnet. Jede Gruppe hat einen Helfer; der Stand wird hier nachgetragen.

Schwere: **F** Fehler (etwas ist kaputt) · **V** Verständnis (man weiß nicht, was es bedeutet) · **A** Aussehen · **S** Spielgefühl und Balance · **N** Neues (Wunsch)

## A. Oberfläche und Rückmeldung

| Nr. | Befund | Art | Stand |
|---|---|---|---|
| A1 | Das Pergament oben links mit den Aufgaben ist zu prominent: Schrift einen Tick kleiner, insgesamt um die Hälfte schrumpfen, teilweise durchsichtig und nur deckend, wenn sich etwas ändert | A | offen |
| A2 | Beim Stufenaufstieg steht das Fenster zu lange und deckend im Bild: nur eine Schrift, dazu ein bleibender kleiner Hinweis in der Oberfläche, dass Fähigkeitenpunkte frei sind | A | offen |
| A3 | Ein Erfahrungsbalken ist nicht erkennbar | V | offen |
| A4 | Was die Waage ausdrückt, ist bis heute nicht klar | V | offen |
| A5 | Alle Feuerschalen entzündet: keine erkennbare Belohnung (der Hüter wird schwächer, aber man merkt es nicht) | V | offen |
| A6 | Das Spiel hat die Grafik von selbst auf „niedrig“ gestellt (vermutlich, weil ComfyUI die Grafikkarte belegte) und blieb dabei; bei niedriger Grafik liefen auch keine Videos | F | offen |

## B. Wirtschaft und Beute

| Nr. | Befund | Art | Stand |
|---|---|---|---|
| B1 | Die Scherben haben keinen wirklichen Sinn: Händler einführen, die bestimmte Dinge verkaufen und bei denen man Gegenstände verkaufen kann | N | offen |
| B2 | Zu viel Beute: Die Tasche soll im ersten Akt nicht voll werden | S | offen |
| B3 | Eine versiegelte Papyrusrolle gefunden: Sie erscheint nicht in der Tasche und hat keine Wirkung | F/V | offen |

## C. Kampfbild und Effekte

| Nr. | Befund | Art | Stand |
|---|---|---|---|
| C1 | Der Strahl des Re wirkt zu statisch: ansprechender und dynamischer | A | offen |
| C2 | Die Pfeile der Wüstenjägerin sehen aus wie Strahlen | A | offen |
| C3 | Nach dem Tod von Gegnern schweben komische eckige Blasen | A | offen |
| C4 | Tonkrüge sollen zerspringen, wenn man mit Pfeilen auf sie schießt | N | offen |
| C5 | Fallen gelassene Beute sieht zu groß aus (Idee: erst groß, dann kleiner) | A | offen |
| C6 | Die roten Kugeln mit Lebensenergie sind zu grell: lieber Phiolen mit Lebenstrank | A | offen |

## D. Natur, Tiere, Requisiten

| Nr. | Befund | Art | Stand |
|---|---|---|---|
| D1 | Bäume sehen zu spitz aus, wie Pyramiden, und wirken künstlich | A | offen |
| D2 | Ebenso die Statuen mit dem Hund (Anubis) | A | offen |
| D3 | Eidechsen, Salamander und Schafe fliehen und verschwinden im Sand: Eidechsen sollen mit einer passenden Bewegung in Steinen oder Mauern verschwinden | A | offen |
| D4 | Die Schöpfkelle aus der Bitte soll auch wie eine aussehen | A | offen |

## E. Baukunst

| Nr. | Befund | Art | Stand |
|---|---|---|---|
| E1 | Die Wände sind viel zu dick: filigraner und authentischer | A | offen |
| E2 | Die Eingänge der Häuser sind hakelig: breiter | S | offen |
| E3 | Es gibt ganz geschlossene Häuser, die keinen Sinn ergeben | A | offen |
| E4 | Die Säulen im Raum, in dem das Tor erscheint, stehen deplatziert mitten im Raum | A | offen |

## F. Gelände

| Nr. | Befund | Art | Stand |
|---|---|---|---|
| F1 | Der Sand hat noch Ecken, Kanten und Grenzen | A | offen |
| F2 | Die Oberfläche soll dreidimensionaler werden, zum Beispiel mit Hügeln | N | offen |

## G. Dungeons mit Diablo-Gefühl

| Nr. | Befund | Art | Stand |
|---|---|---|---|
| G1 | Perspektivisch Dungeons, die ein echtes Diablo-Gefühl vermitteln: Wege zeigen und umsetzen | N | zweite Welle |

## H. Bilder und Videos

| Nr. | Befund | Art | Stand |
|---|---|---|---|
| H1 | Im Ladebildschirm am Anfang gibt es noch kein Video | N | offen |
| H2 | Auf dem Titel ist das Video nicht zu sehen (bei niedriger Grafik abgeschaltet, sonst stark abgedunkelt) | F | offen |
| H3 | Das Video mit dem Mann vor dem Tor hat schlechte Auflösung und bleibt stehen, statt als Schleife zu laufen: wirkt abgehackt | A | offen |
| H4 | Im Fieberhaus liegt statt Nebet nur eine Art Laterne (Ersatzbild): Die Sandtor-Bilder sind gerechnet, aber nicht ausgewählt | F | Auswahl offen |

## Was dabei gilt

- Jede Lösung muss auch in der Webfassung und auf dem Handy laufen (Renderer GL Compatibility, Web ohne Threads): wenige Zeichenaufrufe, bei „niedriger Grafik“ eine einfache Fassung.
- Der Spieltest (`--playtest`) bleibt grün; jede Lösung bekommt, wo es geht, eine eigene Prüfung.
- Der Spieltest sieht kein Bild: Was das Aussehen betrifft, wird mit Fotos geprüft (`--fotos`, `tools/godot_lauf.sh --bild …`).
