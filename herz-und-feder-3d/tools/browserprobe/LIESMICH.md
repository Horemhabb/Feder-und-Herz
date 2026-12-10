# Browserprobe

Prüft die **fertig exportierte Webfassung** in einem echten Browser (Chromium, WebGL ohne Grafikkarte), einmal in
Rechnergröße (1280 × 720, Maus und Tastatur) und einmal in Handygröße (844 × 390, Berührung).

```
tools/godot_lauf.sh --headless --path . --export-release Web      # legt build/web an
cp web/*.webm web/*.mp4 build/web/ && cp web/dienst.js build/web/index.service.worker.js
node tools/browserprobe/probe.js build/web test_out/browser rechner
node tools/browserprobe/probe.js build/web test_out/browser handy
```

Erwartet je Lauf: `BROWSERPROBE <art>: 5 ok, 0 Fehler`. Fotos und Konsole liegen danach in `test_out/browser/`.
Gebraucht wird Node mit dem Paket `playwright` und dessen Chromium (`npx playwright install chromium`).

Was die Probe **nicht** leistet: Sie ist kein iPhone. Safari hat eigene Regeln für Ton, Vollbild, Speicher und
die Kerbe im Bildschirm; die Handygröße hier zeigt nur, ob die Oberfläche in diese Fläche passt und auf Berührung
umschaltet. Auf GitHub läuft die Probe bei jedem Pull Request als eigener Schritt („browser“), der den Bau nie aufhält.
