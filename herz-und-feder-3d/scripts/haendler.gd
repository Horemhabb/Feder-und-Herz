class_name Haendler extends VBoxContainer
# Händler (4.4, Befund B1): Am Eingang jeder Stunde steht ein Händler mit Stand. Bei ihm kauft man Rotbier, Material,
# eine kleine Auswahl Ausrüstung, das besondere Stück der Stunde (gibt es nur dort) und Dienste, die es sonst nicht
# gibt: eine größere Tasche, die Karte der Feuerschalen, den Duftkegel der Hathor, die Fundkiste. Verkaufen kann man
# alles aus der Tasche, doppelte Fundstücke und auf einen Griff alles Gewöhnliche; das zuletzt Verkaufte kauft man
# zum selben Preis zurück. Das Sortiment ist fest je Spielstand und Stunde (Spiel.saat), Gekauftes bleibt weg
# (Spiel.handel), auch nach dem Schließen und Neuladen.
#
# Rechnung (Normal, gemessen mit „-- --neu --beutemessung“, siehe beuteplan.gd):
#   Einnahmen  Wer alles besiegt, jede Truhe öffnet und die Hälfte der Krüge plündert, findet je Stunde 450 bis 600
#              Scherben, im ersten Akt (Stunden 1–4) gut 2000. Wer zügig spielt (etwa zwei Drittel davon), hat
#              nach Akt 1 rund 1400, dazu 300 bis 450 aus dem Verkauf von gut zwanzig Teilen und doppelten Funden.
#   Ausgaben   Werkstatt (Aufwerten auf +2 bis +3, ein paar Mal neu fassen): 150 bis 250 im Akt.
#              Händler: größere Tasche 180 / 360 / 600, besonderes Stück der Stunde 290 bis 420, ein seltenes Teil
#              aus dem Sortiment 160 bis 300, Karte der Feuerschalen 40, Duftkegel 60, Rotbier 8 bis 12,
#              Material 24 bis 140, Fundkiste 60.
#   Ergebnis   Alles, was lockt, kostet im ersten Akt über 3000. Man kann auf zwei, drei große Dinge sparen
#              (etwa: erste Erweiterung der Tasche und zwei besondere Stücke), aber nicht alles haben.

const TASCHE_PLUS := 4
const TASCHE_STUFEN := 3
const TASCHE_PREIS := [180, 360, 600]

# Vier Händler, reihum je Stunde (Stunde 1: Scheri, 2: Ipuit, 3: Pai, 4: Neferu, 5: wieder Scheri …)
const LEUTE := [
	{"id": "scheri", "name": "Scheri", "titel": "fahrender Händler mit Esel", "model": "Mann", "dinge": ["stock", "tuch_ocker"],
		"farbe": Color(0.62, 0.36, 0.16), "waren": ["rotbier", "staub", "karte", "tasche"], "kram": ["korb", "kisten"], "esel": true,
		"satz": "Er zieht mit demselben Esel durch die Duat, seit die Barke neu war. Der Esel trägt alles, Scheri verkauft alles, nur den Esel nicht.",
		"gruss": ["„Alles, was ein Lebender hier unten braucht. Und ein paar Dinge, die nur Tote brauchen.“",
			"„Der Esel sagt, du siehst müde aus. Der Esel hat meistens recht.“",
			"„Ich nehme auch, was du nicht brauchst. Ich finde immer jemanden, der es braucht.“"],
		"tasche": "Satteltasche"},
	{"id": "ipuit", "name": "Ipuit", "titel": "Salbenhändlerin", "model": "Frau", "dinge": ["krug_kopf", "kette"],
		"farbe": Color(0.2, 0.44, 0.48), "waren": ["rotbier", "staub", "duft", "tasche"], "kram": ["kruege", "lampen"], "rotbier": 8,
		"satz": "Sie hat einst die Toten gesalbt, bevor man sie wickelte. Jetzt salbt sie die, die noch laufen, und rechnet genau.",
		"gruss": ["„Myrrhe für die Toten, Rotbier für die Lebenden. Du siehst aus, als bräuchtest du beides.“",
			"„Riech daran. So roch Sandtor, bevor es still wurde.“",
			"„Bei mir ist das Rotbier billiger. Frag nicht, woher ich es habe.“"],
		"tasche": "Salbenkorb mit Deckel"},
	{"id": "pai", "name": "Pai", "titel": "Grabräuber und Hehler", "model": "Mann", "dinge": ["kappe"],
		"farbe": Color(0.3, 0.26, 0.22), "waren": ["rotbier", "leder", "eisen", "karte", "kiste", "tasche"], "kram": ["schatz", "kisten"], "hehler": true,
		"satz": "Er kennt jedes Grab von innen und keines von vorn. Für Fundstücke zahlt er das Doppelte; wofür, sagt er nicht.",
		"gruss": ["„Ich frage nicht, woher. Du fragst nicht, wohin. So bleiben wir Freunde.“",
			"„Hast du einen Uschebti dabei? Ich sammle sie. Für einen Freund.“",
			"„Die Kiste da? Aus einem Grab ohne Namen. Was drin ist, weiß nur der Tote.“"],
		"tasche": "Grabräuberbeutel"},
	{"id": "neferu", "name": "Neferu", "titel": "Sternleserin aus Rosetau", "model": "Frau", "dinge": ["tuch_blau", "kette"],
		"farbe": Color(0.16, 0.2, 0.42), "waren": ["rotbier", "staub", "stern", "karte", "tasche"], "kram": ["kruege", "lampen"],
		"satz": "Sie liest die Wege aus den Sternen, die noch nicht erloschen sind. Es werden weniger, darum wird es teurer.",
		"gruss": ["„Die Sterne sagen, du kommst wieder. Die Sterne sagen das jedem.“",
			"„Himmelseisen fällt selten, und wenn, dann nicht in deine Hand. In meine schon.“",
			"„Ich verkaufe dir den Weg, nicht das Ziel.“"],
		"tasche": "Beutel aus Sternenleinen"},
]

# Waren und Dienste: Name, was es tut, Bild (Daten.icon), Preis; „einmal“: höchstens einmal je Stunde
const WAREN := {
	"rotbier": {"name": "Krug Rotbier", "txt": "Füllt einen Krug Rotbier auf (höchstens vier).", "icon": 29, "preis": 12},
	"staub": {"name": "Fayencestaub × 3", "txt": "Grundstoff fürs Aufwerten in der Werkstatt des Ptah.", "icon": 30, "preis": 24},
	"leder": {"name": "Schlangenhaut", "txt": "Für Rüstung ab Stufe +3.", "icon": 31, "preis": 35},
	"eisen": {"name": "Sethknochen", "txt": "Für Waffen und Schmuck ab Stufe +3.", "icon": 32, "preis": 35},
	"stern": {"name": "Himmelseisen", "txt": "Für die letzte Stufe +5. Sonst nur von Erloschenen und Hütern.", "icon": 33, "preis": 140},
	"karte": {"name": "Karte der Feuerschalen", "txt": "Zeigt auf deiner Karte, wo in dieser Stunde jede Feuerschale steht.", "icon": 35, "preis": 40, "einmal": true},
	"duft": {"name": "Duftkegel der Hathor", "txt": "Fett und Myrrhe auf dem Kopf: drei Minuten lang 60 % mehr Beuteglück.", "icon": 22, "preis": 60, "einmal": true},
	"kiste": {"name": "Fundkiste des Grabräubers", "txt": "Ein unbekanntes Teil, mindestens magisch. Kein Umtausch.", "icon": 27, "preis": Daten.GAMBLE},
	"tasche": {"name": "", "txt": "Vier Plätze mehr in der Tasche, für immer.", "icon": 31, "preis": 0},
}

# Das besondere Stück jeder Stunde: selten, mit drei festen, guten Eigenschaften und einer Geschichte
const BESONDERS := [
	{"slot": "stiefel", "name": "Sandalen des Boten", "aff": ["speed", "hp", "find"], "txt": "Ein Bote lief darin von Sandtor bis an die Pforte. Angekommen ist er nie, die Sandalen schon."},
	{"slot": "ring", "name": "Sichelring der Schnitter", "aff": ["dmgPct", "as", "loh"], "txt": "Aus dem Erz einer Erntesichel der Seligen. Wer ihn trägt, schneidet schneller."},
	{"slot": "helm", "name": "Maske aus Grabgold", "aff": ["armor", "hp", "xp"], "txt": "Aus einem Grab, dessen Name ausgekratzt ist. Pai schwört, es war schon leer."},
	{"slot": "ruestung", "name": "Sternentuch von Rosetau", "aff": ["hp", "armor", "critDmg"], "txt": "In das Leinen sind Sterne gestickt, die nicht mehr am Himmel stehen."},
	{"slot": "waffe", "name": "Krugbrecher", "aff": ["dmgPct", "crit", "critDmg"], "txt": "Ein Hammer, der nur eines kann. Er kann es gut."},
	{"slot": "amulett", "name": "Djed der Beständigkeit", "aff": ["hp", "regen", "armor"], "txt": "Das Rückgrat des Osiris, aus Fayence. Was steht, bleibt stehen."},
	{"slot": "handschuhe", "name": "Fesselhandschuhe der Selket", "aff": ["as", "thorns", "loh"], "txt": "Damit hält Selket die Schlange. Für eine Hand wie deine sind sie zu groß und passen trotzdem."},
	{"slot": "nebenhand", "name": "Sistrum der Stimmen", "aff": ["dmgPct", "regen", "xp"], "txt": "Es klingt wie ein Schwarm Bienen. In den Grüften antwortet etwas."},
	{"slot": "handschuhe", "name": "Ruderbinden", "aff": ["as", "speed", "crit"], "txt": "Gewickelt für zwölf Ruderer. Elf haben sie zurückgegeben."},
	{"slot": "stiefel", "name": "Schuhe aus dem Nun", "aff": ["speed", "armor", "hp"], "txt": "Noch nass. Sie trocknen nicht, und sie gehen trotzdem."},
	{"slot": "ring", "name": "Ring der Entronnenen", "aff": ["crit", "critDmg", "dmgPct"], "txt": "Rußgeschwärzt. Sie hat ihn am Rand der Grube abgestreift."},
	{"slot": "ruestung", "name": "Pektoral des Morgens", "aff": ["hp", "regen", "xp"], "txt": "Ein Käfer schiebt eine Sonne aus Gold. Er ist fast am Horizont."},
]

var game: Node
var hud: Hud
var H: Dictionary
var sel := {}            # {"o": Kennung im Angebot} oder {"bag": Index}
var meldung := ""
var meldung_gut := true
var gruss := 0

static func fuer(fall: int) -> Dictionary:
	return LEUTE[(Stunden.hour_of(fall) - 1) % LEUTE.size()]

# ---------------------------------------------------------------- Preise
# Wert beim Verkauf; gekauft wird zum Vierfachen
static func wert(it: Dictionary) -> int:
	var m: float = [1.0, 2.2, 5.0, 12.0][int(it.rar)]
	return int(round((5.0 + 3.0 * int(it.ilvl)) * m * (1.0 + 0.3 * int(it.get("up", 0))) * (1.2 if it.has("eigen") else 1.0)))

static func preis(it: Dictionary) -> int:
	return wert(it) * 4

static func ware_preis(id: String, h: Dictionary) -> int:
	if id == "tasche":
		return TASCHE_PREIS[mini(Spiel.taschen, TASCHE_STUFEN - 1)]
	if id == "rotbier":
		return int(h.get("rotbier", WAREN.rotbier.preis))
	return int(WAREN[id].preis)

static func _weg(fall: int) -> Array:
	return Spiel.handel.get(str(fall), [])

static func _merke_weg(fall: int, id: String) -> void:
	var w: Array = _weg(fall).duplicate()
	if not w.has(id):
		w.append(id)
	Spiel.handel[str(fall)] = w

# ---------------------------------------------------------------- Sortiment
# Das Angebot der Stunde: [{id, art ("teil"/"ware"), it?, preis}]. Die Teile entstehen aus einem festen Würfel
# (Spielstand und Stunde): Schließen und Wiederkommen zeigt dasselbe, Gekauftes bleibt fort.
static func angebot(fall: int, drinnen := true) -> Array:
	var h := fuer(fall)
	var weg := _weg(fall)
	var out := []
	var weiter := randi()   # der Würfel der Welt läuft danach weiter, als wäre nichts gewesen
	seed(hash([Spiel.saat, fall, h.id]))
	var B: Dictionary = BESONDERS[(Stunden.hour_of(fall) - 1) % BESONDERS.size()]
	var bes := Daten.make_item(0, fall + 1, 2, 1.0, {"slot": B.slot})
	while bes.rar == 3:
		bes = Daten.make_item(0, fall + 1, 2, 1.0, {"slot": B.slot})   # nie legendär: das nähme dem Stück beim Laden seinen Namen
	bes.name = B.name
	bes.aff = {}
	for k in B.aff:
		bes.aff[k] = maxi(Daten.aff_wert(k, fall + 1), maxi(Daten.aff_wert(k, fall + 1), Daten.aff_wert(k, fall + 1)))
	bes["txt"] = B.txt
	bes["eigen"] = "h%d" % Stunden.hour_of(fall)
	var teile := [bes]
	for r in [1, 1, 2, 1]:
		var it := Daten.make_item(0, fall, r, 1.0)
		while it.rar == 3:
			it = Daten.make_item(0, fall, 2, 0.01)   # Legendäres gibt es nicht zu kaufen
		teile.append(it)
	seed(weiter)
	for i in teile.size():
		var id := "besonders" if i == 0 else "teil%d" % i
		if not weg.has(id):
			out.append({"id": id, "art": "teil", "it": teile[i], "preis": preis(teile[i])})
	for w in h.waren:
		if w == "karte" and not drinnen:
			continue   # unter freiem Himmel sieht man die Feuerschalen ohnehin
		if WAREN[w].get("einmal", false) and weg.has(w):
			continue
		if w == "tasche" and Spiel.taschen >= TASCHE_STUFEN:
			continue
		out.append({"id": w, "art": "ware", "preis": ware_preis(w, h)})
	return out

static func ware_name(id: String, h: Dictionary) -> String:
	if id == "tasche":
		return "%s (+%d Plätze)" % [h.tasche, TASCHE_PLUS]
	if id == "karte" and h.id == "neferu":
		return "Sternkarte der Feuerschalen"
	return WAREN[id].name

# ---------------------------------------------------------------- Handel
# Kaufen: „ok“, „scherben“ (zu wenig), „voll“ (Tasche), „rotbier“ (schon voll) oder „weg“
static func kaufen(g: Node, o: Dictionary) -> String:
	var fall := Spiel.fall
	if Spiel.shards < int(o.preis):
		return "scherben"
	if o.art == "teil":
		if _weg(fall).has(o.id):
			return "weg"
		if Spiel.bag.size() >= Spiel.platz():
			return "voll"
		var it: Dictionary = o.it.duplicate(true)
		it.id = Spiel.item_id
		Spiel.item_id += 1
		Spiel.bag.append(it)
		_merke_weg(fall, o.id)
	else:
		match String(o.id):
			"rotbier":
				if Spiel.pots >= Daten.POTS:
					return "rotbier"
				Spiel.pots += 1
			"staub":
				Spiel.mats.staub += 3
			"leder", "eisen", "stern":
				Spiel.mats[o.id] += 1
			"karte":
				_merke_weg(fall, "karte")
				karte_zeigen(g)
			"duft":
				_merke_weg(fall, "duft")
				if g and g.orte:
					g.orte.buffs["hathor"] = 180.0
					g.orte.dirty = true
				Spiel.segen["hathor"] = true
				Spiel.calc()
			"tasche":
				if Spiel.taschen >= TASCHE_STUFEN:
					return "weg"
				Spiel.taschen += 1
			"kiste":
				if Spiel.bag.size() >= Spiel.platz():
					return "voll"
				Spiel.bag.append(Spiel.new_item(fall, 1))
	Spiel.shards -= int(o.preis)
	if g and g.hero:
		g.hero.apply_stats()
	Spiel.speichern()
	return "ok"

# Verkaufen aus der Tasche: gibt den Erlös zurück; das Teil kann man danach zum selben Preis zurückkaufen
static func verkaufen(i: int) -> int:
	if i < 0 or i >= Spiel.bag.size():
		return 0
	var it: Dictionary = Spiel.bag[i]
	var w := wert(it)
	Spiel.bag.remove_at(i)
	Spiel.shards += w
	Spiel.rueck = {"it": it, "preis": w}
	Spiel.speichern()
	return w

static func rueckkauf() -> bool:
	if Spiel.rueck.is_empty() or Spiel.shards < int(Spiel.rueck.preis) or Spiel.bag.size() >= Spiel.platz():
		return false
	Spiel.bag.append(Spiel.rueck.it)
	Spiel.shards -= int(Spiel.rueck.preis)
	Spiel.rueck = {}
	Spiel.speichern()
	return true

# alles Gewöhnliche (grau) auf einmal: [Zahl, Erlös]
static func gewoehnliches_verkaufen() -> Array:
	var n := 0
	var sum := 0
	for i in range(Spiel.bag.size() - 1, -1, -1):
		if int(Spiel.bag[i].rar) == 0:
			sum += verkaufen(i)
			n += 1
	return [n, sum]

static func karte_zeigen(g: Node) -> void:
	if g == null or g.karte_ui == null:
		return
	for s in g.orte.sites:
		if s.kind == "feuer":
			g.karte_ui.reveal_around(s.pos, 3)

# ---------------------------------------------------------------- In der Welt
# Stand am Eingang (orte.gd › add, Ort „haendler“, gesetzt in karte.gd › _place_sites)
static func aufstellen(g: Node, orte: Orte, s: Dictionary, pos: Vector3) -> void:
	var h := fuer(Spiel.fall)
	s["haendler"] = h
	var zu: Vector3 = g.start_pos - pos
	var rot := atan2(zu.x, zu.z)
	var stand := _stand(g, pos, rot, h)
	var npc: Dictionary = orte._build_npc(pos + Vector3(0, 0, -0.45).rotated(Vector3.UP, rot), h.model, Color.WHITE, false, 1.0)
	npc.mark.visible = false
	Leute.ausstatten(npc.n, h.dinge)
	s["vis"] = {"n": stand, "npc": npc}
	if h.get("esel", false):
		# der Esel steht neben dem Stand und grast (tier.gd); er gehört zur lebendigen Welt und wird dort bewegt
		var e := Tier.neu(g, "esel", pos + Vector3(2.3, 0, -0.2).rotated(Vector3.UP, rot))
		e.fest = true
		e.n.rotation.y = rot + PI / 2
		g.get_tree().process_frame.connect(func():
			if is_instance_valid(e.n) and g.leben:
				g.leben.tiere.append(e), CONNECT_ONE_SHOT)
	g.stimmung.append(Stimmung.runenkreis(g, pos + Vector3(0, 0, 0.9).rotated(Vector3.UP, rot), 1.1, Color(1.0, 0.82, 0.4), 0.32))
	if _weg(Spiel.fall).has("karte"):
		g.get_tree().process_frame.connect(func(): karte_zeigen(g), CONNECT_ONE_SHOT)   # schon gekauft, Stunde neu betreten

static func schild(g: Node) -> String:
	return "Händler · antippen" if g.touch else "Händler · Taste E"

# Stand: Matte, zwei Pfosten mit einem Tuch in der Farbe des Händlers, ein niedriger Tisch mit Ware, daneben Kram
static func _stand(g: Node, pos: Vector3, rot: float, h: Dictionary) -> Node3D:
	var key := "stand_" + String(h.id)
	if not Deko.cache.has(key):
		var holz := Deko.tex_mat("holz", "p02_holz", 1.3)
		var ton := Deko.tex_mat("ton", "p01_ton", 1.6)
		var tuch := Deko.mat("tuch_" + String(h.id), h.farbe, 0.95)
		var saum := Deko.mat("tuch_saum", Color(0.85, 0.68, 0.3), 0.8)
		var matte := Deko.tex_mat("matte", "p05_korb", 2.4, Color(0.6, 0.52, 0.4))
		var hz := Deko._begin()
		var tn := Deko._begin()
		var tu := Deko._begin()
		var sa := Deko._begin()
		var ma := Deko._begin()
		var go := Deko._begin()
		for x in [-1.05, 1.05]:
			Deko.box(hz, Vector3(0.1, 2.2, 0.1), Vector3(x, 0, -0.95))
		Deko.box(hz, Vector3(2.3, 0.09, 0.09), Vector3(0, 2.15, -0.95))
		Deko.box(tu, Vector3(2.0, 1.25, 0.03), Vector3(0, 0.85, -0.97))
		Deko.box(sa, Vector3(2.0, 0.08, 0.05), Vector3(0, 0.8, -0.97))
		Deko.box(sa, Vector3(2.0, 0.06, 0.05), Vector3(0, 2.05, -0.97))
		# ein Vordach aus Tuch, schräg nach vorn: ein Händlerstand, keine Werkstatt
		Deko.box(tu, Vector3(2.2, 0.03, 0.8), Vector3(0, 2.1, -0.55))
		Deko.box(ma, Vector3(2.4, 0.03, 2.0), Vector3(0, 0, 0))
		for z in [-0.9, 0.9]:
			Deko.box(sa, Vector3(2.4, 0.035, 0.06), Vector3(0, 0, z))
		# Tisch vorn mit Ware: Krüglein, Rollen, Goldstücke
		Deko.box(hz, Vector3(1.6, 0.07, 0.5), Vector3(0, 0.55, 0.5))
		for x in [-0.7, 0.7]:
			for z in [0.3, 0.7]:
				Deko.box(hz, Vector3(0.07, 0.55, 0.07), Vector3(x, 0, z))
		for i in 3:
			Deko._dreh(tn, Deko.KRUG, Vector3(-0.55 + i * 0.16, 0.62, 0.45 + (i % 2) * 0.1), 0.28)
		for i in 4:
			Deko._dreh(go, [[0.06, 0.06, 0.02]], Vector3(0.15 + i * 0.05, 0.62 + i * 0.02, 0.55), 1.0, 8)
		Deko.box(sa, Vector3(0.35, 0.07, 0.07), Vector3(0.52, 0.62, 0.42))
		Deko.cache[key] = Deko._commit([[hz, holz], [tn, ton], [tu, tuch], [sa, saum], [ma, matte], [go, Deko.gold()]])
	var n := Deko._put(g, Deko.cache[key], pos, rot)
	var kram: Array = h.kram
	Deko.requisit(g, kram[0], pos + Vector3(-1.55, 0, -0.35).rotated(Vector3.UP, rot), rot + 0.4)
	Deko.requisit(g, kram[1], pos + Vector3(1.4 if not h.get("esel", false) else -1.4, 0, 0.75).rotated(Vector3.UP, rot), rot - 0.3)
	return n

# nah genug zum Handeln? Gibt den Ort zurück (oder {})
static func nah(g: Node, weite := 4.0) -> Dictionary:
	if g.orte == null or g.hero == null:
		return {}
	for s in g.orte.sites:
		if s.kind == "haendler" and (s.pos - g.hero.global_position).length() < weite:
			return s
	return {}

static func oeffnen(g: Node) -> void:
	if g.hero.dead or g.hud.overlay != null or g.get_tree().paused:
		return
	g.get_tree().paused = true
	g.sfx.play("ui")
	var v: VBoxContainer = g.hud._sheet(0.86, 1200, false, "", "dunkel")
	g.hud.bag_open = true   # wie Tasche und Werkstatt: Steuerkreuz wählt, B und Esc schließen
	var t := Haendler.new()
	t.game = g
	t.hud = g.hud
	t.H = fuer(Spiel.fall)
	v.add_child(t)
	g.hud.secondary = func(): g.get_tree().paused = false
	if not Spiel.gesehen("haendler"):
		Spiel.merke("haendler")

# ---------------------------------------------------------------- Fenster
func _ready() -> void:
	add_theme_constant_override("separation", 12)
	gruss = randi() % H.gruss.size()
	render()

func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()

func _sagen(t: String, gut: bool) -> void:
	meldung = t
	meldung_gut = gut
	game.sfx.play("belohnung" if gut else "ui", 0.1, -4.0 if gut else -8.0)

func _angebot() -> Array:
	return angebot(Spiel.fall, game.karte.indoor if game.karte else true)

func _o(id: String) -> Dictionary:
	for o in _angebot():
		if o.id == id:
			return o
	return {}

func render() -> void:
	var fi := hud.fokus_index(self)
	_clear()
	var schmal: bool = game.touch or hud.get_viewport().get_visible_rect().size.x < 1150.0
	hud.fenster_kopf(self, "%s · %s" % [H.name, H.titel], hud._taste("  Schließen  [Esc]  "), func(): hud.close_bag())
	var kopf := HBoxContainer.new()
	kopf.add_theme_constant_override("separation", 18)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(hud._para(H.gruss[gruss], 16, Hud.PARCH))
	tv.add_child(hud._para(H.satz, 13, Hud.DIM))
	kopf.add_child(tv)
	kopf.add_child(_scherben())
	add_child(kopf)
	var ml := hud._para(meldung if meldung != "" else " ", 14, Color("7ad08a") if meldung_gut else Color("e0705f"))
	add_child(ml)
	var haupt: BoxContainer = VBoxContainer.new() if schmal else HBoxContainer.new()
	haupt.add_theme_constant_override("separation", 14)
	haupt.add_child(_spalte_angebot())
	haupt.add_child(_spalte_tasche(schmal))
	add_child(haupt)
	add_child(hud._label("Ein Teil antippen zeigt es an; „Kaufen“ und „Verkaufen“ stehen daneben. Angelegtes verkauft man nicht: erst ablegen (Tasche, I).", 12, Hud.DIM))
	hud._pass_all(self)
	if hud.pad_aktiv and is_inside_tree():
		hud.fokus_setze(self, fi)

func _scherben() -> Control:
	var p := PanelContainer.new()
	Zier.tafel(p, "einlage", "", 10.0)   # flach, ohne Gold: Das Fenster trägt den Rahmen
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var tr := TextureRect.new()
	tr.texture = Daten.icon(Daten.ICON.shard)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.custom_minimum_size = Vector2(40, 40)
	h.add_child(tr)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	var n := hud._label("%d" % Spiel.shards, 24, Zier.GOLD_HELL)
	n.add_theme_font_override("font", hud.f_fett)
	v.add_child(n)
	v.add_child(hud._label("Scherben", 12, Hud.DIM))
	h.add_child(v)
	p.add_child(h)
	return p

func _h3(t: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(hud._label(t.to_upper(), 12, Hud.GOLD))
	var zl := Zier.leiste(0.0, "", 12.0)
	zl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(zl)
	return h

func _knopf(text: String, main: bool, cb: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size = Vector2(0, 42)
	Zier.knopf_stil(b, "haupt" if main else "zweit", 15)
	b.disabled = not enabled
	b.pressed.connect(func():
		cb.call()
		render())
	return b

# ein gefasstes Feld mit Bild; ring: Farbe der Seltenheit (oder durchsichtig)
func _feld(tex: Texture2D, ring: Color, chosen: bool, cb: Callable, groesse := 56.0, tip := "") -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size = Vector2(groesse, groesse)
	b.tooltip_text = tip
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.draw.connect(func():
		var r := Rect2(Vector2.ZERO, b.size)
		Zier.platz_zeichnen(b, r)
		if tex:
			b.draw_texture_rect(tex, r.grow(-4), false, Color(1, 1, 1) if b.is_hovered() or chosen else Color(0.92, 0.9, 0.86))
		Zier.platz_zeichnen(b, r, Color(ring, 0.9) if ring.a > 0.0 else ring, true)
		if chosen:
			var glow := StyleBoxFlat.new()
			glow.draw_center = false
			glow.border_color = Zier.GOLD_HELL
			glow.set_border_width_all(2)
			glow.set_corner_radius_all(8)
			b.draw_style_box(glow, r.grow(1))
		if b.has_focus():
			b.draw_style_box(Zier.fokus_rand(8, 1), r))
	b.focus_entered.connect(b.queue_redraw)
	b.focus_exited.connect(b.queue_redraw)
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	b.pressed.connect(func():
		game.sfx.play("ui", 0.1, -6.0)
		cb.call()
		render())
	return b

func _zeile(feld: Control, titel: String, tcol: Color, unter: String, preis_knopf: Control, hervor := false) -> Control:
	# Zeile ohne Goldrahmen (4.7): Haarlinie unten, unter der Maus heller Basalt; das gewählte Teil liegt auf
	# Lapis mit Goldbalken
	var p := Zier.zeile(PanelContainer.new(), hervor)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	h.add_child(feld)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := hud._label(titel, 16, tcol)
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.clip_text = true
	tv.add_child(t)
	if unter != "":
		var u := hud._para(unter, 12, Color("7ad08a") if unter.contains("▲") else Hud.DIM)
		tv.add_child(u)
	h.add_child(tv)
	preis_knopf.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(preis_knopf)
	return p

# haupt: getriebenes Gold, nur für den Knopf im Detailfeld des gewählten Teils. In den Zeilen der Liste ist der Knopf
# dunkel (4.7): Eine Spalte voller Goldknöpfe nahm dem einen, auf den es ankommt, das Gewicht.
func _kauf_knopf(o: Dictionary, haupt := false) -> Button:
	var kann: bool = Spiel.shards >= int(o.preis)
	var b := _knopf("Kaufen · %d" % int(o.preis), kann and haupt, func(): _kaufen(o), kann)
	b.custom_minimum_size = Vector2(128, 42)
	if not kann:
		# zu wenig Scherben: der Fehlbetrag steht im Knopf, in warmem Rot statt blass (Feinschliff 4.5)
		var fehlt := int(o.preis) - Spiel.shards
		b.text = "Preis %d\nes fehlen %d" % [int(o.preis), fehlt]
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_constant_override("line_spacing", -3)
		b.add_theme_color_override("font_disabled_color", Color(0.93, 0.6, 0.44))
		b.tooltip_text = "Es fehlen %d Scherben." % fehlt
		b.set_meta("fehlt", fehlt)
	return b

func _kaufen(o: Dictionary) -> void:
	var name_ := Daten.item_name(o.it) if o.art == "teil" else ware_name(o.id, H)
	match kaufen(game, o):
		"ok":
			_sagen("Gekauft: %s (−%d Scherben)." % [name_, int(o.preis)], true)
			if o.art == "teil":
				sel = {"bag": Spiel.bag.size() - 1}
			elif o.id == "kiste":
				var it: Dictionary = Spiel.bag[Spiel.bag.size() - 1]
				sel = {"bag": Spiel.bag.size() - 1}
				meldung = "Aus der Kiste: %s (%s)." % [Daten.item_name(it), Daten.RAR[it.rar].name]
			elif o.id == "karte":
				meldung = "Die Feuerschalen dieser Stunde stehen jetzt auf deiner Karte."
			elif o.id == "duft":
				meldung = "Der Duft der Hathor liegt auf dir: 60 % mehr Beuteglück, drei Minuten lang."
			elif o.id == "tasche":
				meldung = "Deine Tasche fasst jetzt %d Teile." % Spiel.platz()
		"scherben":
			_sagen("Dafür fehlen dir %d Scherben." % (int(o.preis) - Spiel.shards), false)
		"voll":
			_sagen("Deine Tasche ist voll. Verkauf erst etwas.", false)
		"rotbier":
			_sagen("Dein Rotbier ist schon voll.", false)
		_:
			_sagen("Das gibt es nicht mehr.", false)

func _spalte_angebot() -> Control:
	var p := PanelContainer.new()
	Zier.tafel(p, "einlage", "", 14.0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = 1.1
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var alle := _angebot()
	v.add_child(_h3("Ausrüstung"))
	var teile := alle.filter(func(o): return o.art == "teil")
	if teile.is_empty():
		v.add_child(hud._label("Ausverkauft. In der nächsten Stunde gibt es Neues.", 13, Hud.DIM))
	for o in teile:
		var it: Dictionary = o.it
		var oid: String = o.id
		var f := _feld(Daten.icon(Daten.icon_of(it)), Daten.RAR[it.rar].col, sel.get("o", "") == oid, func(): sel = {"o": oid}, 52.0,
			"%s\n%s · %s" % [Daten.item_name(it), Daten.RAR[it.rar].name, Daten.SLOT[it.slot].name])
		var unter := "%s · %s · Stufe %d" % [Daten.RAR[it.rar].name, Daten.SLOT[it.slot].name, int(it.ilvl)]
		if oid == "besonders":
			unter = "Nur hier, nur in dieser Stunde · " + unter
		var d := Daten.item_score(it) - Daten.item_score(Spiel.eq.get(it.slot))
		if d > 0.5:
			unter += " · ▲ besser als angelegt"
		v.add_child(_zeile(f, Daten.item_name(it), Daten.RAR[it.rar].col, unter, _kauf_knopf(o), sel.get("o", "") == oid))
	v.add_child(_h3("Vorräte und Dienste"))
	for o in alle.filter(func(o): return o.art == "ware"):
		var w: Dictionary = WAREN[o.id]
		var unter: String = w.txt
		if o.id == "rotbier":
			unter += " Du hast %d." % Spiel.pots
		elif o.id in ["staub", "leder", "eisen", "stern"]:
			unter += " Du hast %d." % int(Spiel.mats[o.id])
		elif o.id == "tasche":
			unter = "Vier Plätze mehr, für immer (jetzt %d, Stufe %d von %d)." % [Spiel.platz(), Spiel.taschen + 1, TASCHE_STUFEN]
		var feld := _feld(Daten.icon(int(w.icon)), Color(0, 0, 0, 0), false, func(): pass, 52.0)
		feld.focus_mode = Control.FOCUS_NONE
		feld.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(_zeile(feld, ware_name(o.id, H), Zier.GOLD_HELL, unter, _kauf_knopf(o)))
	return p

func _spalte_tasche(schmal: bool) -> Control:
	var p := PanelContainer.new()
	Zier.tafel(p, "einlage", "", 14.0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(_h3("Deine Tasche (%d von %d)" % [Spiel.bag.size(), Spiel.platz()]))
	var gr := GridContainer.new()
	gr.columns = 8 if not schmal else 7
	gr.add_theme_constant_override("h_separation", 5)
	gr.add_theme_constant_override("v_separation", 5)
	var g := 52.0
	for i in Spiel.platz():
		if i < Spiel.bag.size():
			var it: Dictionary = Spiel.bag[i]
			var idx := i
			gr.add_child(_feld(Daten.icon(Daten.icon_of(it)), Daten.RAR[it.rar].col, sel.get("bag", -1) == i, func(): sel = {"bag": idx}, g,
				"%s\n%s · %s · %d Scherben" % [Daten.item_name(it), Daten.RAR[it.rar].name, Daten.SLOT[it.slot].name, wert(it)]))
		else:
			var e := Panel.new()
			e.custom_minimum_size = Vector2(g, g)
			e.mouse_filter = Control.MOUSE_FILTER_PASS
			e.add_theme_stylebox_override("panel", Zier.stil("platz", 9.0))
			e.modulate = Color(0.7, 0.66, 0.62, 0.7)
			e.set_meta("dunkel", true)
			gr.add_child(e)
	v.add_child(gr)
	v.add_child(_detail())
	# auf einen Griff, Fundstücke, Rückkauf
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	var grau := Spiel.bag.filter(func(x): return int(x.rar) == 0)
	var grau_w := 0
	for x in grau:
		grau_w += wert(x)
	row.add_child(_knopf("Alles Gewöhnliche verkaufen (%d · +%d)" % [grau.size(), grau_w], false, func():
		var r := gewoehnliches_verkaufen()
		sel = {}
		_sagen("%d gewöhnliche Teile verkauft (+%d Scherben)." % [r[0], r[1]], true), grau.size() > 0))
	if not Spiel.rueck.is_empty():
		var rk: Dictionary = Spiel.rueck
		var kann: bool = Spiel.shards >= int(rk.preis) and Spiel.bag.size() < Spiel.platz()
		row.add_child(_knopf("Zurückkaufen: %s · %d" % [Daten.item_name(rk.it), int(rk.preis)], false, func():
			var nm := Daten.item_name(rk.it)
			if rueckkauf():
				sel = {"bag": Spiel.bag.size() - 1}
				_sagen("%s ist wieder in deiner Tasche." % nm, true), kann))
	v.add_child(row)
	var dop := Sammlung.doppelte()
	if not dop.is_empty():
		v.add_child(_h3("Doppelte Fundstücke"))
		var hehler: bool = H.get("hehler", false)
		for art in dop:
			var fd := Sammlung.def(art)
			var a: String = art
			var bild := Control.new()
			bild.custom_minimum_size = Vector2(44, 44)
			bild.draw.connect(func():
				var r := Rect2(Vector2.ZERO, bild.size)
				Zier.platz_zeichnen(bild, r)
				Sammlung.zeichnen(bild, a, r.grow(-7)))
			var kn := _knopf("Verkaufen · +%d" % Sammlung.wert(hehler), false, func():
				var w := Sammlung.verkaufen(a, hehler)
				_sagen("%s verkauft (+%d Scherben). Eines bleibt in deiner Sammlung." % [fd.name, w], true))
			kn.custom_minimum_size = Vector2(128, 42)
			v.add_child(_zeile(bild, "%s × %d doppelt" % [fd.name, Sammlung.zahl(art) - 1], Zier.GOLD_HELL,
				"Pai zahlt das Doppelte." if not hehler else "Pai zahlt hier das Doppelte.", kn))
	return p

# Karte des gewählten Teils: aus dem Angebot mit „Kaufen“, aus der Tasche mit „Verkaufen“
func _detail() -> Control:
	var p := PanelContainer.new()
	Zier.tafel(p, "einlage", "", 12.0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	var it = null
	var o := {}
	if sel.has("o"):
		o = _o(sel.o)
		if not o.is_empty():
			it = o.it
	elif sel.has("bag") and sel.bag < Spiel.bag.size():
		it = Spiel.bag[sel.bag]
	if it == null:
		v.add_child(hud._para("Tipp ein Teil an: links aus dem Angebot, oben aus deiner Tasche. Hier steht dann, was es kann und was es kostet.", 13, Hud.DIM))
		return p
	var rc: Color = Daten.RAR[it.rar].col
	var nm := hud._label(Daten.item_name(it), 19, rc)
	nm.add_theme_font_override("font", hud.f_fett)
	v.add_child(nm)
	v.add_child(hud._label("%s · %s · Gegenstandsstufe %d" % [Daten.RAR[it.rar].name, Daten.SLOT[it.slot].name, int(it.ilvl)], 12, Hud.DIM))
	var zl := Zier.leiste(0.0, "raute", 10.0)
	zl.modulate = rc.lerp(Color.WHITE, 0.35)
	v.add_child(zl)
	if it.has("dmg"):
		v.add_child(hud._label("Waffenschaden %d" % Daten.it_dmg(it), 15, Zier.GOLD_HELL))
	if it.has("armor"):
		v.add_child(hud._label("Rüstung %d" % Daten.it_arm(it), 15, Zier.GOLD_HELL))
	for k in it.aff.keys():
		v.add_child(hud._label("◆  " + Daten.aff_line(it, k), 14, Hud.PARCH))
	if it.has("leg"):
		v.add_child(hud._para(Daten.leg(it.leg).txt, 13, Color("ff8a3c")))
	if it.has("txt"):
		v.add_child(hud._para(String(it.txt), 13, Hud.PARCH))
	var cur = Spiel.eq.get(it.slot)
	if cur != null:
		var d := Daten.item_score(it) - Daten.item_score(cur)
		v.add_child(hud._label("%s als %s (%+d Wertung)" % ["Besser" if d > 0.0 else "Schwächer", Daten.item_name(cur), int(round(d))], 13, Color("7ad08a") if d > 0.0 else Color("e0705f")))
	else:
		v.add_child(hud._label("Der Platz ist frei.", 13, Color("7ad08a")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	if not o.is_empty():
		row.add_child(_kauf_knopf(o, true))
	else:
		var i: int = sel.bag
		var w := wert(it)
		row.add_child(_knopf("Verkaufen · +%d" % w, true, func():
			var nm2 := Daten.item_name(it)
			verkaufen(i)
			sel = {}
			_sagen("%s verkauft (+%d Scherben). Du kannst es zurückkaufen." % [nm2, w], true)))
	v.add_child(row)
	return p
