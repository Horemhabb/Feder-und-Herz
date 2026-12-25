# Lizenzen und Herkunft

Stand 25.12.2026, Fassung 4.7.2. Was im Spiel steckt, woher es kommt und was es verlangt. Im Spiel steht das Nötige
unter Menü › „Mitwirkende und Lizenzen“ (`scripts/menue.gd › MITWIRKENDE`). Kommt ein neuer Bestandteil dazu, wird er
hier **und** dort eingetragen. Das ist eine sorgfältige Übersicht, keine Rechtsberatung.

| Bestandteil | Quelle | Lizenz | Pflicht | Verkauf erlaubt? |
|---|---|---|---|---|
| Godot Engine 4.7.2 und ihre Bausteine | godotengine.org | MIT, Bausteine siehe Menü | Lizenztext beilegen (steht im Menü) | ja |
| Skelette und Bewegungen | KayKit (Kay Lousberg), Quaternius | CC0 1.0 | keine, wir danken trotzdem | ja |
| Figuren, Bauten, Gelände | eigene Fabrik (`tools/figurenfabrik/`, Skripte GPL-3.0) | eigene | – | ja |
| Schriften Alegreya, Alegreya Sans SC, Almendra | Google Fonts | SIL OFL 1.1 (`ui/fonts/OFL-*.txt`) | Lizenztext beim Weitergeben der Schrift | ja |
| Ein Teil der Geräusche (Fassung 2.7: `truhe`, `segen`, `katze`, `ziege`, `esel` …) | Gomo Sounds, Gratistarif | gomosounds.com/terms, gelesen am 25.12.2026 | **Nennung von Gomo Sounds** | ja, mit Nennung |
| Stimmen, übrige Geräusche und die Instrumenttöne, aus denen `tools/ton/musik.py` die Musik baut | ElevenLabs | elevenlabs.io/creative-terms, gelesen am 25.12.2026 | nicht als einzelne Dateien bereitstellen | nur, wenn beim Erzeugen ein Bezahltarif lief: **für November unbelegt** |
| 7 Bausteine der Oberfläche (4.7) | ElevenLabs, Tarif Starter (`ELEVENLABS_BUDGET.md`) | wie oben | – | wohl ja; Bedingungen des Modellanbieters ungeprüft |
| Szenen, Porträts, Zeichen aus ComfyUI | Z-Image Turbo, auf dem eigenen PC | Apache 2.0 | – | ja |
| Stein- und Bodentexturen, einige Porträts, Titelbild | Higgsfield | AGB von Higgsfield | – | **unklar**: Tarif beim Erzeugen unbekannt |
| Videos `titel`, `sz_auftakt_4` | MAGI-2 (sand.ai) | sand.ai: ohne passenden Tarif nur nicht gewerblich | – | **nein, bis geklärt** |

## Offen, nur der Auftraggeber kann es klären

1. Welcher Tarif lief bei ElevenLabs im November 2026, welcher bei Higgsfield?
2. Wo und in welchem Tarif wurden die beiden Videos mit MAGI-2 gerechnet?
3. `tools/ton/roh/` (228 Rohtöne, 23 MB) liegt einzeln im öffentlichen Repository. ElevenLabs erlaubt Geräusche nur
   zusammen mit anderem Material, nicht als einzelne Dateien. Dasselbe gilt streng gelesen für `audio/`. Entweder den
   Ordner sichern und löschen, oder das Repository privat stellen (vorher prüfen, ob GitHub Pages dann weiterläuft).

Solange das Spiel nichts kostet, hindern Punkt 1 und 2 nicht am Zeigen. Vor einem Verkauf müssen alle drei erledigt sein.
