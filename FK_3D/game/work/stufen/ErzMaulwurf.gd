extends Fassung
## Eisen ab Stufe 4: Der Dampfmaulwurf. Er gräbt dorthin, wohin du zeigst. Alles Erz einsammeln und um die Wasseradern herumfahren.

const W: int = 11
const H: int = 7
const Z: float = 0.17
const ERZ: int = 11
const NASS: int = 11
var zellen: Dictionary = {}                      # Vector2i -> {"n": Knoten, "art": 0 Erde, 1 Erz, 2 Wasser}
var ort: Vector2 = Vector2.ZERO
var _wand: int = 0
var _offen: int = 0
var _nass: float = 0.0
var _laut: float = 0.0
var _maus: Node3D = null
var _dampf: CPUParticles3D = null
var _krume: CPUParticles3D = null
var _spritz: CPUParticles3D = null

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.0, 0.0); feld_kamera = Vector3(0.0, 0.10, 1.95); feld_hoehe = 0.70

func titel() -> String: return "Der Dampfmaulwurf"
func hilfe() -> String: return "Maus oder Pfeiltasten: Maulwurf lenken. Er gräbt sich zum Zeiger. Erz einsammeln, blaue Wasseradern meiden"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": false, "t": 14.0, "s": [
	["m", "Neu: Der Dampfmaulwurf klopft und gräbt für dich, immer dorthin, wohin du zeigst."],
	["s", "Orange leuchtet das Erz. Fahr hinein, dann ist es eingesammelt."],
	["m", "Blau ist Wasser. Drum herum graben, sonst geht der Maulwurf kurz aus."]]}

func aufbauen() -> void:
	dauer = 37.0; anzahl = menge(ERZ * 2, 5); _wort = "Volldampf!"; blick(Vector3(0.0, 0.06, 2.0), Vector3.ZERO)
	quader(Vector3(W * Z + 0.10, H * Z + 0.10, 0.04), Color("3b2b26"), Vector3(0, 0, 0.0))
	_maus = teil("Dampfmaulwurf"); _maus.scale = Vector3.ONE * 1.15
	_dampf = funken(Color("eef2f4"), Vector3.ZERO, 14, 0.028); _dampf.gravity = Vector3(0, 0.5, 0); _dampf.emitting = true
	_krume = splitter(Color("8a5f42"), Vector3.ZERO, 12, 0.024); _spritz = splitter(Color("6fc3ea"), Vector3.ZERO, 26, 0.026)
	_neue_wand()

static func mitte(p: Vector2i) -> Vector2: return Vector2((p.x - (W - 1) * 0.5) * Z, ((H - 1) * 0.5 - p.y) * Z)
static func zelle(o: Vector2) -> Vector2i: return Vector2i(clampi(roundi(o.x / Z + (W - 1) * 0.5), 0, W - 1), clampi(roundi((H - 1) * 0.5 - o.y / Z), 0, H - 1))

func _neue_wand() -> void:
	_wand += 1; var start: Vector2i = zelle(ort); var arten: Dictionary = {}
	for v in 60:
		arten = {}; var frei: Array = []
		for x in W:
			for y in H:
				if maxi(absi(x - start.x), absi(y - start.y)) > 1: frei.append(Vector2i(x, y))
		for i in frei.size(): var j: int = zufall.randi_range(0, i); var t: Vector2i = frei[i]; frei[i] = frei[j]; frei[j] = t
		for i in ERZ: arten[frei[i]] = 1
		for i in NASS: arten[frei[ERZ + i]] = 2
		if _erreichbar(start, arten): break
	for x in W:
		for y in H:
			var p := Vector2i(x, y)
			if p == start: continue
			var a: int = int(arten.get(p, 0)); var n := Node3D.new(); add_child(n); n.position = Vector3(mitte(p).x, mitte(p).y, 0)
			var b: Node3D = teil("Erdblock_%d" % [1 + (x * 3 + y * 5) % 3, 1, 4][a], n); b.rotation.z = PI * 0.5 * ((x + y * 3) % 4)
			if a == 1: teil("Erzknolle", n).rotation.z = x * 1.7 + y
			zellen[p] = {"n": n, "art": a}; _verkleiden(p)
			if a == 1: _offen += 1

## Hier hängt die Kristallhöhle (5) ihr Dunkel vor die Felder
func _verkleiden(_p: Vector2i) -> void: pass

func _erreichbar(start: Vector2i, arten: Dictionary) -> bool:
	var da: Dictionary = {start: true}; var rand: Array = [start]
	while not rand.is_empty():
		var p: Vector2i = rand.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = p + d
			if q.x < 0 or q.y < 0 or q.x >= W or q.y >= H or da.has(q) or int(arten.get(q, 0)) == 2: continue
			da[q] = true; rand.append(q)
	for p in arten:
		if int(arten[p]) == 1 and not da.has(p): return false
	return true

func schritt(dt: float) -> void:
	if abschluss(dt, 0.8): return
	_nass = maxf(0.0, _nass - dt); _laut -= dt
	var hin: Vector2 = Vector2(zeiger.x * mitte(Vector2i(W - 1, 0)).x, zeiger.y * mitte(Vector2i(0, 0)).y); var weg: Vector2 = hin - ort
	var p: Vector2i = zelle(ort + weg.limit_length(Z * 0.42)); var gegraben: bool = not zellen.has(p)
	_dampf.emitting = _nass <= 0.0; _dampf.position = Vector3(ort.x, ort.y + 0.08, 0.08)
	if _nass <= 0.0 and weg.length() > 0.012:
		ort += weg.limit_length((0.85 if gegraben else 0.55) * dt); var w: float = atan2(weg.y, weg.x); _maus.rotation.z = lerp_angle(_maus.rotation.z, w, minf(1.0, dt * 14.0))
		if _laut <= 0.0: _laut = 0.24; klang.emit("dig" if not gegraben else "rustle", 1.5)
	_maus.position = Vector3(ort.x, ort.y, 0.055 + 0.006 * sin(zeit * 60.0) * float(_nass <= 0.0))
	var bohrer: Node3D = _maus.get_node_or_null("Bohrer") as Node3D
	if bohrer != null and _nass <= 0.0: bohrer.rotation.x += dt * 16.0
	for q in zellen.keys():
		if (mitte(q) - ort).length() < Z * 0.66: _graben(q)
	if nr >= anzahl: _schluss = 0.0; _wort = "Die ganze Ader ist geborgen!"; klang.emit("anvil", 1.6); return
	if _offen <= 0:
		for q in zellen: (zellen[q]["n"] as Node).queue_free()
		zellen = {}; _wort = "Nächste Wand!"; klang.emit("pick", 0.8); _neue_wand()

func _graben(q: Vector2i) -> void:
	var c: Dictionary = zellen[q]; zellen.erase(q); var o := Vector3(mitte(q).x, mitte(q).y, 0.08); var n: Node3D = c["n"]
	match int(c["art"]):
		0: platzen(_krume, o); n.queue_free()
		1: nr += 1; _punkte += 1.0; _offen -= 1; _wort = "Erz!"; klang.emit("anvil", 1.2 + 0.04 * (nr % 8)); (n.get_child(0) as Node).queue_free(); wegwerfen(n, Vector3(o.x * 0.5, -0.95, 0.6), 0.25, 0.5)
		2: strafe(0.8); _nass = 1.1 / leicht; _wort = "Platsch! Wasserader"; klang.emit("splash", 1.0); platzen(_spritz, o); n.queue_free()

## Kürzester trockener Weg zum nächsten Erz
func zug() -> Array:
	var start: Vector2i = zelle(ort); var her: Dictionary = {start: start}; var reihe: Array = [start]; var ziel := Vector2i(-1, -1)
	while not reihe.is_empty():
		var p: Vector2i = reihe.pop_front()
		if zellen.has(p) and int(zellen[p]["art"]) == 1: ziel = p; break
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = p + d
			if q.x < 0 or q.y < 0 or q.x >= W or q.y >= H or her.has(q) or (zellen.has(q) and int(zellen[q]["art"]) == 2): continue
			her[q] = p; reihe.append(q)
	if ziel.x < 0: return [zeiger, false]
	while her[ziel] != start and ziel != start: ziel = her[ziel]
	var m: Vector2 = mitte(ziel); var s: Vector2 = mitte(start)
	if absf(m.x - s.x) > 0.01 and absf(ort.y - s.y) > 0.025: m = Vector2(ort.x, s.y)
	elif absf(m.y - s.y) > 0.01 and absf(ort.x - s.x) > 0.025: m = Vector2(s.x, ort.y)
	return [Vector2(m.x / mitte(Vector2i(W - 1, 0)).x, m.y / mitte(Vector2i.ZERO).y), false]
