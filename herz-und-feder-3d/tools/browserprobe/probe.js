// Browserprobe: lädt die exportierte Webfassung in Chromium (WebGL ohne Grafikkarte über SwiftShader),
// drückt sich wie ein Spieler bis in die erste Stunde und prüft, was ein Mensch sofort sähe:
// lädt die Seite, startet das Spiel, wird die Welt gebaut, bleibt die Konsole frei von Fehlern, ist das Bild nicht schwarz.
//
//   node tools/browserprobe/probe.js <Ordner build/web> <Ausgabeordner> [rechner|handy] [Sekunden]
//
// Ergebnis: Fotos web_<art>_<sek>s.png, die Konsole als web_<art>_konsole.log und eine Zeile
//   BROWSERPROBE <art>: <n> ok, <m> Fehler      (Rückgabewert 1 bei Fehlern)
// Die Probe ersetzt kein echtes Gerät: Safari auf dem iPhone verhält sich anders als Chromium in Handygröße.
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path'), zlib = require('zlib');

const ROOT = path.resolve(process.argv[2] || 'build/web');
const AUS = path.resolve(process.argv[3] || 'test_out/browser');
const ART = process.argv[4] === 'handy' ? 'handy' : 'rechner';
const DAUER = +(process.argv[5] || 75);
const [W, H] = ART === 'handy' ? [844, 390] : [1280, 720];
const TYP = { '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream',
  '.png': 'image/png', '.webp': 'image/webp', '.svg': 'image/svg+xml', '.ico': 'image/x-icon', '.css': 'text/css',
  '.json': 'application/json', '.webmanifest': 'application/manifest+json', '.webm': 'video/webm', '.mp4': 'video/mp4', '.ogv': 'video/ogg' };

// kleiner Dateiserver nur für diesen Lauf (keine Abhängigkeit, kein offener Port nach außen)
const srv = http.createServer((q, a) => {
  let p = decodeURIComponent(q.url.split('?')[0]);
  if (p === '/') p = '/index.html';
  const f = path.join(ROOT, p);
  // nur Dateien im Ordner der Webfassung; ein Ordner oder ein Lesefehler gibt 404/500, statt die Probe abzubrechen
  if (!f.startsWith(ROOT) || !fs.existsSync(f) || !fs.statSync(f).isFile()) { a.writeHead(404); a.end(); return; }
  a.writeHead(200, { 'Content-Type': TYP[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).on('error', () => { a.statusCode = 500; a.end(); }).pipe(a);
});

// Helligkeit eines PNG-Fotos ohne Zusatzpaket: Anteil der Bildpunkte, die nicht fast schwarz sind
function hell(png) {
  let pos = 8, teile = [], breite = 0, hoehe = 0, farbart = 0;
  while (pos < png.length) {
    const len = png.readUInt32BE(pos), typ = png.toString('ascii', pos + 4, pos + 8);
    if (typ === 'IHDR') { breite = png.readUInt32BE(pos + 8); hoehe = png.readUInt32BE(pos + 12); farbart = png[pos + 17]; }
    if (typ === 'IDAT') teile.push(png.subarray(pos + 8, pos + 8 + len));
    pos += 12 + len;
  }
  const roh = zlib.inflateSync(Buffer.concat(teile)), bpp = farbart === 6 ? 4 : 3, zeile = breite * bpp + 1;
  // Filter rückgängig machen (PNG-Vorhersage), dabei jede achte Zeile auswerten
  const vor = Buffer.alloc(breite * bpp); let n = 0, belegt = 0;
  for (let y = 0; y < hoehe; y++) {
    const f = roh[y * zeile], z = roh.subarray(y * zeile + 1, (y + 1) * zeile), aus = Buffer.alloc(breite * bpp);
    for (let i = 0; i < z.length; i++) {
      const a = i >= bpp ? aus[i - bpp] : 0, b = vor[i], c = i >= bpp ? vor[i - bpp] : 0;
      let v = z[i];
      if (f === 1) v += a; else if (f === 2) v += b; else if (f === 3) v += (a + b) >> 1;
      else if (f === 4) { const p = a + b - c, pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c); v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c; }
      aus[i] = v & 255;
    }
    if (y % 8 === 0) for (let x = 0; x < breite; x += 8) { n++; if (aus[x * bpp] + aus[x * bpp + 1] + aus[x * bpp + 2] > 60) belegt++; }
    aus.copy(vor);
  }
  return belegt / Math.max(1, n);
}

(async () => {
  fs.mkdirSync(AUS, { recursive: true });
  if (!fs.existsSync(path.join(ROOT, 'index.html'))) { console.log(`BROWSERPROBE ${ART}: 0 ok, 1 Fehler\n  keine Webfassung unter ${ROOT}`); process.exit(1); }
  await new Promise(r => srv.listen(0, '127.0.0.1', r));
  const port = srv.address().port;
  const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
  const ctx = await browser.newContext({ viewport: { width: W, height: H }, deviceScaleFactor: 1, hasTouch: ART === 'handy', isMobile: ART === 'handy' });
  const page = await ctx.newPage();
  const log = [];
  page.on('console', m => log.push(`[${m.type()}] ${m.text()}`));
  page.on('pageerror', e => log.push(`[pageerror] ${e.message}`));
  page.on('requestfailed', r => log.push(`[requestfailed] ${r.url()}`));
  const t0 = Date.now(), fotos = [];
  await page.goto(`http://127.0.0.1:${port}/index.html`);
  const druecken = async () => {
    // Startknopf der Ladeseite, „Die Nacht betreten“, Auftakt weiter: ein Tipp in die Mitte und die Taste E
    if (ART === 'handy') await page.touchscreen.tap(W / 2, H / 2).catch(() => {});
    else await page.mouse.click(W / 2, H / 2).catch(() => {});
    await page.keyboard.press('e').catch(() => {});
  };
  for (const s of [15, Math.round(DAUER * 0.55), DAUER]) {
    while (Date.now() - t0 < s * 1000) { await page.waitForTimeout(2500); await druecken(); }
    const f = path.join(AUS, `web_${ART}_${String(s).padStart(3, '0')}s.png`);
    await page.screenshot({ path: f });
    fotos.push(f);
  }
  fs.writeFileSync(path.join(AUS, `web_${ART}_konsole.log`), log.join('\n'));
  await browser.close(); srv.close();

  // --- Urteil
  const pruef = [];
  const p = (ok, text) => pruef.push([ok, text]);
  const fehler = log.filter(l => /\[error\]|\[pageerror\]|\[requestfailed\]|SCRIPT ERROR|WebGL: INVALID|GL_INVALID/i.test(l));
  p(log.some(l => /Godot Engine v/.test(l)), 'das Spiel startet (Godot meldet sich in der Konsole)');
  p(log.some(l => /WebGL 2/.test(l)), 'WebGL 2 steht bereit');
  p(log.some(l => /^\[log\] AUFBAU /.test(l)), 'die erste Stunde wird gebaut (Zeile AUFBAU)');
  p(fehler.length === 0, `Konsole ohne Fehler (${fehler.length})`);
  const anteil = hell(fs.readFileSync(fotos[fotos.length - 1]));
  p(anteil > 0.05, `das letzte Bild ist nicht schwarz (${Math.round(anteil * 100)} % belegt)`);
  const schlecht = pruef.filter(x => !x[0]);
  pruef.forEach(x => console.log(`  ${x[0] ? 'ok    ' : 'FEHLER'}  ${x[1]}`));
  fehler.slice(0, 12).forEach(l => console.log('    ' + l.slice(0, 300)));
  console.log(`BROWSERPROBE ${ART}: ${pruef.length - schlecht.length} ok, ${schlecht.length} Fehler`);
  process.exit(schlecht.length ? 1 : 0);
})();
