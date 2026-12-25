class_name Beuteplan
# Was fällt wo (4.4, Befund B2): die Beuteregeln für Gegner, Champions, Hüter und Truhen an einer Stelle, dazu eine
# Rechnung, wie viel davon eine Stunde im Mittel hergibt. main.gd lässt fallen, was hier steht; der Spieltest und
# „-- --neu --beutemessung“ rechnen mit denselben Zahlen nach (Erwartungswerte, wenn man alles besiegt, jede Truhe
# öffnet und die Hälfte der Seelenkrüge plündert; Normal, Seed 1 bis 3).
#
# Vorher (4.3):  je Stunde 28 bis 42 Ausrüstungsteile (Gegner 7 bis 13, Champions 2 bis 13, Truhen 9 bis 12, Hüter 4),
#                nach Akt 1 also 130 bis 140. Die Tasche (32 Plätze) war nach einer Stunde voll.
# Jetzt (4.4):   siehe ZIEL; gemessen stehen die Zahlen im Bericht und in --beutemessung. Ohne Verkauf liegen nach
#                Akt 1 höchstens gut die Hälfte der Plätze voll, auch wenn man alles mitnimmt.
# Was wegfällt, kommt als Scherben und Material wieder, und die Scherben haben beim Händler jetzt einen Sinn (haendler.gd).
#
# Grundsätze: lieber seltener, dafür brauchbar. Gewöhnliches fällt kaum noch; was fällt, ist öfter für den Platz, an
# dem die Figur am schwächsten ist (KLUG); der Hüter gibt zwei gute Teile statt vier mittelmäßiger.

# 4.8.2, vom Auftraggeber gefunden: vier Minuten gespielt, kein Teil. Rund 90 Gegner der ersten Stunde ließen zusammen im
# Mittel ein halbes fallen. Darum endet jede Durststrecke: Nach so vielen besiegten Gegnern ohne neues Teil (gleich woher)
# kommt eines sicher, magisch und für den schwächsten Platz. Wer noch wenig trägt, wartet kürzer.
const DURST_ERSTES := 3      # noch gar nichts an und nichts in der Tasche
const DURST_WENIG := 8       # weniger als DURST_PLAETZE Teile angelegt
const DURST_SONST := 18
const DURST_PLAETZE := 4

static func durst_grenze() -> int:
	if Spiel.eq.is_empty() and Spiel.bag.is_empty():
		return DURST_ERSTES
	return DURST_WENIG if Spiel.eq.size() < DURST_PLAETZE else DURST_SONST

const ZIEL := 12.0           # (bis 4.8.1: 9) höchstens so viele Teile in einer Stunde, auch wenn viele Champions darin sind (Spieltest)

# gewöhnliche Gegner: Anteil an der Fundchance ihrer Art (Daten.ET.drop); vorher das Ganze
const GEGNER_TEIL := 0.06
const GEGNER_MAGISCH := 0.7  # fällt etwas, ist es so oft mindestens magisch (vorher nie)
# Champions: so oft ein Teil (mindestens magisch), dazu selten Legendäres; vorher eins sicher und oft ein zweites
const CHAMP_TEIL := 0.22
const CHAMP_LEGENDE := 0.05
# Scherben der Gegner (vorher 45 % von 1 bis 3, Champions vierfach)
const GEGNER_SCHERBEN := 0.55
const GEGNER_SCHERBEN_MENGE := [2, 4]
const CHAMP_SCHERBEN_MAL := 4
# Material: Fayencestaub öfter als vorher (12 %), die Art des Gegners ebenso
const GEGNER_STAUB := 0.2
# Truhen je Stufe: Chance auf ein Teil, kleinste Seltenheit, Chance auf ein zweites; Scherben von bis
# (vorher 1–2, 2–3 und 3 Teile; 6–14, 15–30, 40–60 Scherben)
const TRUHE := [
	{"p": 0.15, "rar": 1, "zwei": 0.0, "sh": [14, 24]},
	{"p": 0.5, "rar": 1, "zwei": 0.0, "sh": [30, 46]},
	{"p": 1.0, "rar": 2, "zwei": 0.15, "sh": [60, 90]},
]
const HUETER_SCHERBEN := 45
const HUETER_ZWEITES := 0.5
# Krüge und Kisten, die nur als Hindernis stehen (welt.gd › KRUG_HINDERNIS): zerbrechen, geben aber nur so oft
# ein, zwei Scherben und nie ein Teil, damit Zerschlagen nicht zur Beutequelle wird
const KARG_SCHERBEN := 0.1
# ein geplünderter Seelenkrug gibt so oft ein Teil (orte.gd)
const KRUG_TEIL := 0.35
# so oft gilt ein Teil dem schwächsten (oder einem leeren) Platz der Figur: Diablos „kluge Beute“
const KLUG := 0.35

# Seltenheit, wie Daten.make_item sie würfelt: Anteile [gewöhnlich, magisch, selten, legendär] bei kleinster Seltenheit m
static func rar_anteile(m: int, leg_mul: float) -> Array:
	var l := minf(1.0, 0.045 * leg_mul)
	var r := minf(1.0, 0.16 * leg_mul) - l
	var g := minf(1.0, 0.5 * leg_mul) - l - r
	var a := [maxf(0.0, 1.0 - l - r - g), g, r, l]
	for i in m:
		a[i + 1] += a[i]
		a[i] = 0.0
	return a

# der Platz, an dem die Figur am schwächsten ist (ein leerer zuerst)
static func schwacher_platz() -> String:
	var best := ""
	var bs := INF
	for s in Daten.SLOTS:
		var sc := Daten.item_score(Spiel.eq.get(s))
		if sc < bs:
			bs = sc
			best = s
	return best

# ein neues Teil; mit der Chance KLUG für den schwächsten Platz
static func teil(ilvl: int, min_rar: int) -> Dictionary:
	if randf() < KLUG:
		return Spiel.new_item(ilvl, min_rar, {"slot": schwacher_platz()})
	return Spiel.new_item(ilvl, min_rar)

# ---------------------------------------------------------------- Regeln (main.gd ruft sie auf)
static func gegner(game: Node, f: Foe) -> void:
	var at := f.global_position
	var n := Spiel.fall
	var T: Dictionary = Daten.ET[f.K.typ]
	var el := f.elite != ""
	if f.summoned:
		# Diener des Hüters: selten ein Teil und Isisblut
		if randf() < T.drop * GEGNER_TEIL * Spiel.S.find:
			game.drop_item(at, teil(n, 1))
		if randf() < 0.07:
			game.drop("blood", at)
		return
	Spiel.durst += 1   # drop_item und truhe setzen ihn auf null
	if el:
		if randf() < CHAMP_LEGENDE * Spiel.S.find:
			game.drop_item(at, Spiel.new_item(n, 3))
		elif randf() < CHAMP_TEIL * Spiel.S.find:
			game.drop_item(at, teil(n, 1))
	elif randf() < T.drop * GEGNER_TEIL * Spiel.S.find:
		game.drop_item(at, teil(n, 1 if randf() < GEGNER_MAGISCH else 0))
	if Spiel.durst >= durst_grenze():
		game.drop_item(at, Spiel.new_item(n, 1, {"slot": schwacher_platz()}))
	if randf() < GEGNER_SCHERBEN:
		game.drop("shard", at, randi_range(GEGNER_SCHERBEN_MENGE[0], GEGNER_SCHERBEN_MENGE[1]) * (CHAMP_SCHERBEN_MAL if el else 1) * game._shard_mul())
	if el and randf() < 0.4:
		game._drop_page(at)
	if el:
		game.drop("mat", at, randi_range(2, 3), "staub")
	elif randf() < GEGNER_STAUB:
		game.drop("mat", at, 1, "staub")
	var m: String = f.K.mat
	if m != "" and randf() < (0.6 if el else (0.06 if m == "stern" else 0.14)):
		game.drop("mat", at, 1, m)
	if randf() < (0.5 if el else 0.07):
		game.drop("blood", at)

# trägt oder besitzt die Figur ein Teil mit dieser legendären Kraft?
static func hat_legende(id: String) -> bool:
	for it in Spiel.eq.values() + Spiel.bag:
		if it is Dictionary and str(it.get("leg", "")) == id:
			return true
	return false

# Stellen für die Beute des Hüters (4.8.1): Dort, wo er steht, steigt gleich die Pforte auf und verdeckte alles. Darum
# springt sie vor ihre Stufen, der Figur entgegen, in zwei Bögen: vorn die Teile mit ihren Schildern, dahinter der Rest.
const HUETER_WEIT := [6.4, 4.6]   # Abstand von der Mitte der Pforte: Teile, übrige Beute
const HUETER_BREIT := 1.7

static func hueter_ort(game: Node, reihe: int, belegt: Array) -> Vector3:
	var mitte: Vector3 = Welt.cell_pos(game.karte.lair)
	var vorn: Vector3 = game.pforte_vorn(mitte)
	var zu: Vector3 = game.hero.global_position - mitte
	zu.y = 0.0
	if zu.length() > 0.5 and zu.angle_to(vorn) < PI / 4:
		vorn = zu.normalized()   # die Figur steht vor der Pforte: ihr entgegen
	var quer := vorn.cross(Vector3.UP)
	var weit: float = HUETER_WEIT[reihe] * (1.2 if game.boss.ist_aktende() else 1.0)
	# 0, 1, −1, 2, −2 … neben der Mitte; steht dort etwas, weiter außen oder näher suchen
	for k in 7:
		var seite := ceilf(k / 2.0) * (1.0 if k % 2 == 1 else -1.0)
		for z in [0.0, 0.7]:
			var p: Vector3 = mitte + vorn * (weit + z) + quer * seite * HUETER_BREIT
			if game.walkable(mitte, p) and not game.astar.is_point_solid(game._sub(p)) and not belegt.any(func(q): return q.distance_to(p) < 1.3):
				belegt.append(p)
				return p
	return game._spot(mitte + vorn * 3.4)

static func hueter(game: Node, at: Vector3) -> void:
	var belegt: Array = []
	var rest := func() -> Vector3: return hueter_ort(game, 1, belegt)
	game.drop("mat", at, randi_range(4, 6), "staub", rest.call())
	var m: String = game.boss.K.mat
	if m == "":
		game.drop("mat", at, 3, "stern", rest.call())
	else:
		game.drop("mat", at, 2 if m == "stern" else 3, m, rest.call())
		if m != "stern":
			game.drop("mat", at, 1, "stern", rest.call())
	game.drop("shard", at, HUETER_SCHERBEN * game._shard_mul(), "", rest.call())
	game._drop_page(at, rest.call())
	# ein Teil sicher selten (zur Hälfte legendär), zur Hälfte ein zweites: oft eine Legende der Stunde
	var n1 := Spiel.fall + 1
	var its := [teil(n1, 3 if randf() < 0.5 else 2)]
	# Der König ohne Namen hält den Sonnenrichter (Text der Stunde): Wer ihn noch nicht hat, bekommt ihn sicher.
	# Bis 4.6.4 fiel er nirgends: als „quest“ aus jeder Zufallsbeute ausgenommen, aber nie eigens vergeben.
	# Einmal je Figur: gemerkt in Spiel.wissen, damit er nach Verkauf oder Zerlegen nicht wieder fällt. Gemerkt wird erst
	# beim Aufheben (Spiel.take_item, 4.7.2): Bleibt er liegen, fällt er beim nächsten Mal wieder.
	if str(game.hdef.boss.get("look", "")) == "koenig" and not hat_legende("sun") and not Spiel.gesehen("legende_sun"):
		its.push_front(Spiel.new_item(n1, 3, {"slot": "waffe", "leg": "sun"}))
	if randf() < HUETER_ZWEITES:
		if randf() < 0.6:
			var lid: String = game.hdef.legs.pick_random()
			its.append(Spiel.new_item(n1, 3, {"slot": Daten.leg(lid).slot, "leg": lid}))
		else:
			its.append(teil(n1, 2))
	for i in its.size():
		game.drop_item(at, its[i], hueter_ort(game, 0, belegt), true)

# Inhalt einer Truhe der Stufe T: {"its", "sh"}
static func truhe(T: int, mul: int) -> Dictionary:
	var n := Spiel.fall + (1 if T == 2 else 0)
	var R: Dictionary = TRUHE[T]
	var its := []
	if randf() < R.p:
		its.append(teil(n, 3 if T == 2 and randf() < 0.3 else R.rar))
		if randf() < R.zwei:
			its.append(teil(n, R.rar))
		Spiel.durst = 0
	return {"its": its, "sh": randi_range(R.sh[0], R.sh[1]) * mul}

# ---------------------------------------------------------------- Rechnung
# Erwartungswerte einer gebauten Stunde: {teile, rar[4], scherben, staub, quellen{…}}
static func schaetzen(game: Node) -> Dictionary:
	var lm := float(Spiel.D().leg)
	var out := {"teile": 0.0, "rar": [0.0, 0.0, 0.0, 0.0], "scherben": 0.0, "staub": 0.0, "quellen": {}}
	var dazu := func(quelle: String, n: float, m: int) -> void:
		out.teile += n
		var a := rar_anteile(m, lm)
		for i in 4:
			out.rar[i] += n * a[i]
		out.quellen[quelle] = snappedf(out.quellen.get(quelle, 0.0) + n, 0.01)
	var sh_m: float = (GEGNER_SCHERBEN_MENGE[0] + GEGNER_SCHERBEN_MENGE[1]) / 2.0
	for f in game.foes:
		if f == game.boss or f.summoned:
			continue
		var T: Dictionary = Daten.ET[f.K.typ]
		if f.elite != "":
			dazu.call("Champions", CHAMP_LEGENDE, 3)
			dazu.call("Champions", (1.0 - CHAMP_LEGENDE) * CHAMP_TEIL, 1)
			out.scherben += GEGNER_SCHERBEN * sh_m * CHAMP_SCHERBEN_MAL
			out.staub += 2.5
		else:
			var p: float = T.drop * GEGNER_TEIL
			dazu.call("Gegner", p * GEGNER_MAGISCH, 1)
			dazu.call("Gegner", p * (1.0 - GEGNER_MAGISCH), 0)
			out.scherben += GEGNER_SCHERBEN * sh_m
			out.staub += GEGNER_STAUB
	for c in game.chests:
		var R: Dictionary = TRUHE[c.tier]
		dazu.call("Truhen", R.p, R.rar)
		dazu.call("Truhen", R.p * R.zwei, R.rar)
		out.scherben += (R.sh[0] + R.sh[1]) / 2.0
		out.staub += 2.0 + 2 * int(c.tier)
	if game.boss:
		dazu.call("Hüter", 1.0, 2)
		dazu.call("Hüter", HUETER_ZWEITES, 2)
		out.scherben += HUETER_SCHERBEN
		out.staub += 5.0
	# Orte: der Mensch am Eingang gibt ein seltenes Teil, die Krüge zur Hälfte geplündert, Fundstücke, Kisten, Bitten
	if not game.orte.helfer.is_empty():
		dazu.call("Lohn", 1.0, 2)
		out.scherben += 20 + 10 * Spiel.fall
	var kruege: int = game.orte.count("krug")
	dazu.call("Krüge", kruege * 0.5 * KRUG_TEIL, 1)
	out.scherben += kruege * 0.5 * (12 + 6 * Spiel.fall)
	# Durststrecken (4.8.2): Fällt je Gegner mit Anteil r ohnehin ein Teil, endet nach DURST_SONST leeren Gegnern eine Strecke
	var zahl: int = game.foes.filter(func(f): return f != game.boss and not f.summoned).size()
	if zahl > 0:
		var r: float = clampf(out.teile / zahl, 0.001, 0.9)
		var leer := pow(1.0 - r, DURST_SONST)
		dazu.call("Durst", zahl * r * leer / (1.0 - leer), 1)
	out.scherben += game.breakables.size() * 0.34 * 2.0
	if game.leben:
		out.scherben += game.leben.funde.filter(func(f): return not f.has("fuer")).size() * (4 + 2 * Spiel.fall)
		out.scherben += game.leben.leute.filter(func(p): return not p.auftrag.is_empty()).size() * (12 + 6 * Spiel.fall)
	return out

# „-- --neu --beutemessung“: rechnet die Stunden 1 bis 4 nach (je Stunde neu gebaut) und gibt die Summe aus
static var _summe := {}
static func messen(game: Node) -> void:
	await game.get_tree().create_timer(0.5, true).timeout
	var e := schaetzen(game)
	var stufen := [0, 0, 0]
	for c in game.chests:
		stufen[c.tier] += 1
	print("BEUTE Stunde %d: %.1f Teile (grau %.1f, magisch %.1f, selten %.1f, legendär %.1f) · %.0f Scherben · %.0f Staub · %s · %d Gegner, %d Champions, Truhen %s" % [Spiel.fall,
		e.teile, e.rar[0], e.rar[1], e.rar[2], e.rar[3], e.scherben, e.staub, str(e.quellen), game.foes.size() - 1, game.foes.filter(func(f): return f.elite != "").size(), str(stufen)])
	for k in ["teile", "scherben", "staub"]:
		_summe[k] = _summe.get(k, 0.0) + e[k]
	_summe["grau"] = _summe.get("grau", 0.0) + e.rar[0]
	if Spiel.fall < 4:
		Spiel.fall += 1
		Spiel.max_fall = maxi(Spiel.max_fall, Spiel.fall)
		game.restart(true)
		return
	print("BEUTE Akt 1: %.1f Teile (davon grau %.1f), %.0f Scherben, %.0f Staub" % [_summe.teile, _summe.grau, _summe.scherben, _summe.staub])
	game.get_tree().quit(0)
