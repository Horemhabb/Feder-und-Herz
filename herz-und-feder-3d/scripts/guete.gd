class_name Guete extends RefCounted
# Grafik-Automatik (4.3.5, Befund A6): misst die Bildrate und stellt die Grafikstufe herunter, wenn es ruckelt,
# und wieder herauf, wenn es eine Weile flüssig läuft. Damit sie nicht pendelt, wartet sie nach jedem Senken
# eine Ruhezeit ab; ging ein Heraufstellen schief (bald danach wieder gesenkt), wird die Ruhezeit doppelt so lang.
#
# Von Hand gewählt (Menü › Einstellungen › Grafik, Taste G) bleibt die Stufe, wie sie ist, und wird gespeichert
# (user://grafik.cfg, gilt für alle Figuren). Von selbst Gesenktes wird nie gespeichert: beim nächsten Start
# beginnt das Spiel wieder mit der gewählten Stufe. Hier steht nur die Rechnung; main.gd stellt die Stufe um.

const DATEI := "user://grafik.cfg"
const LANGSAM := 30.0        # darunter ruckelt es
const SEHR_LANGSAM := 14.0   # darunter gleich zwei Stufen
const FLUESSIG := 50.0       # darüber läuft es gut
const SENKEN_NACH := 2.5     # so lange muss es ruckeln
const RUHE_START := 25.0     # so lange muss es nach einem Senken flüssig laufen, bevor es wieder hinaufgeht
const RUHE_MAX := 300.0
const PENDEL := 60.0         # wird innerhalb so vieler Sekunden nach dem Heraufstellen wieder gesenkt, war es zu früh

var basis := 0               # die gewählte Stufe: weiter herauf stellt die Automatik nie
var stufe := 0
var schlecht_t := 0.0
var gut_t := 0.0
var warte := 3.0             # nach dem Laden und nach jedem Schritt erst kurz abwarten
var ruhe := RUHE_START
var seit_hoch := 1e9         # Sekunden seit dem letzten Heraufstellen
# Ruckeln trotz ordentlicher Bildrate (4.6.2): Liegt in einer Sekunde mehr als ein Viertel der Bilder über 40 ms,
# zählt das wie eine zu niedrige Bildrate. Im Browser zeigte die Rate im Mittel noch über 30, und es ruckelte doch.
const ZACKIG_MS := 0.040
var _fenster_t := 0.0
var _fenster_n := 0
var _fenster_lang := 0
var zackig := false

# ein Takt der Messung; Rückgabe: die neue Stufe (gleich der alten, wenn nichts zu tun ist)
# bild: Dauer dieses einen Bildes in Sekunden (−1: unbekannt, dann zählt nur die Bildrate)
func schritt(fps: float, delta: float, bild := -1.0) -> int:
	seit_hoch += delta
	warte -= delta
	if bild >= 0.0:
		_fenster_t += bild
		_fenster_n += 1
		if bild > ZACKIG_MS:
			_fenster_lang += 1
	if _fenster_t >= 1.0:
		zackig = _fenster_lang * 4 > _fenster_n
		_fenster_t = 0.0
		_fenster_n = 0
		_fenster_lang = 0
	if warte > 0.0:
		return stufe
	schlecht_t = schlecht_t + delta if (fps < LANGSAM or zackig) else maxf(0.0, schlecht_t - delta)
	gut_t = gut_t + delta if fps >= FLUESSIG and not zackig else 0.0
	if schlecht_t > SENKEN_NACH and stufe < 3:
		if seit_hoch < PENDEL:
			ruhe = minf(RUHE_MAX, ruhe * 2.0)   # zu früh heraufgestellt: das nächste Mal länger warten
		return _neu(stufe + (2 if fps < SEHR_LANGSAM else 1))
	if gut_t > ruhe and stufe > basis:
		seit_hoch = 0.0
		return _neu(stufe - 1)
	return stufe

func _neu(n: int) -> int:
	stufe = clampi(n, 0, 3)
	zackig = false
	_fenster_t = 0.0
	_fenster_n = 0
	_fenster_lang = 0
	schlecht_t = 0.0
	gut_t = 0.0
	warte = 3.0
	return stufe

# von außen gesetzt (Laden, von Hand): die Messung beginnt von vorn
func setze(n: int) -> void:
	_neu(n)

# ---------------------------------------------------------------- Wahl von Hand
# Rückgabe: −1 Automatik, sonst die gewählte Stufe 0 bis 3
static func hand_laden() -> int:
	var cf := ConfigFile.new()
	if cf.load(DATEI) != OK:
		return -1
	return clampi(int(cf.get_value("grafik", "hand", -1)), -1, 3)

static func hand_speichern(n: int) -> void:
	var cf := ConfigFile.new()
	cf.set_value("grafik", "hand", clampi(n, -1, 3))
	cf.save(DATEI)
