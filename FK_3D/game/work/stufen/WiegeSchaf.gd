extends Fassung
## Kinderstube auf Stufe 5: Schäfchen zählen. Im Traum hüpfen Schäfchen über den Zaun. Gib jedem im richtigen Moment das Zeichen zum Sprung.

const ZAUN: float = 0.0
const AB: float = 0.30                           # hier springt es am besten ab
const BODEN: float = 0.62
var schafe: Array = []                           # {"n", "x", "v", "s": Sprung 0..1 oder -1, "q", "aus"}
var _kommt: int = 0
var _takt: float = 0.3
var _marke: MeshInstance3D = null
var _sterne: CPUParticles3D = null
var _zaehler: Label3D = null
var gesprungen: int = 0

func _init() -> void: blickpunkt = Vector3(0.0, 0.70, 0.0)

func titel() -> String: return "Schäfchen zählen"
func hilfe() -> String: return "[E]: Das Schäfchen springt. Drück, wenn es auf dem hellen Fleck vor dem Zaun ist. Manche laufen schneller"
func anleitung() -> Dictionary: return {"x": false, "y": false, "e": true, "n": 3, "t": 14.0, "s": [
	["s", "Ein Schäfchen nach dem anderen läuft auf den Zaun zu."],
	["e", "Auf dem hellen Fleck [E] drücken, dann springt es hinüber."],
	["s", "Nicht zu früh und nicht zu spät. Bald schläft das Baby tief und fest."]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(15, 4); _wort = "Gute Nacht ..."; blick(Vector3(0.0, 0.98, 1.95), Vector3(0.0, 0.82, 0.0))
	quader(Vector3(2.0, 1.02, 0.03), Color("3a4a7a"), Vector3(0, 1.0, -0.20)); kugel(0.12, Color("fff1b8"), Vector3(0.68, 1.30, -0.17), null, 0.7).scale.z = 0.15
	for i in 22: kugel(0.008, Color("fff6d0"), Vector3(zufall.randf_range(-0.95, 0.95), zufall.randf_range(0.95, 1.46), -0.18), null, 0.9)
	quader(Vector3(2.0, 0.12, 0.42), Color("6fae6a"), Vector3(0, BODEN - 0.06, 0.02)); quader(Vector3(2.0, 0.48, 0.36), Color("8a6a52"), Vector3(0, BODEN - 0.36, 0.0))
	for i in 5: var h: MeshInstance3D = kugel(0.30, Color("5a9460"), Vector3(-0.8 + i * 0.4, BODEN - 0.02, -0.15)); h.scale = Vector3(1, 0.4 + 0.1 * (i % 2), 0.12)
	teil("Gatter").position = Vector3(ZAUN, BODEN, 0.03); _marke = walze(0.085, 0.006, Color("ffe08a"), Vector3(AB, BODEN + 0.004, 0.05), null, 0.5); _sterne = splitter(Color("fff2a8"), Vector3.ZERO, 16, 0.02); _sterne.gravity = Vector3(0, -0.6, 0)
	_zaehler = schrift("0", 0.24, Color("fff6d0"), Vector3(-0.78, 1.28, -0.16))

func schritt(dt: float) -> void:
	_pause -= dt; _takt -= dt
	if _kommt < anzahl and _takt <= 0.0: _kommt += 1; _takt = zufall.randf_range(1.5, 2.2); schafe.append({"n": teil("Schaefchen"), "x": 1.02, "v": zufall.randf_range(0.42, 0.78), "s": -1.0, "q": 0.0, "aus": false})
	for a in schafe.duplicate():
		var n: Node3D = a["n"]; var y: float = 0.012 * absf(sin(float(a["x"]) * 24.0))
		if float(a["s"]) >= 0.0:
			a["s"] += dt / 0.62; a["x"] -= dt * (float(a["ab"]) + 0.32) / 0.62; y = 0.36 * sin(clampf(a["s"], 0.0, 1.0) * PI); n.rotation.z = 0.5 - float(a["s"])
			if float(a["s"]) >= 1.0: a["s"] = -1.0; a["aus"] = true; n.rotation.z = 0.0; _gelandet(a)
		elif a["aus"] or not (float(a["x"]) - float(a["v"]) * dt < 0.11 and float(a["x"]) > 0.0): a["x"] -= float(a["v"]) * dt
		else: _rums(a); continue
		n.position = Vector3(a["x"], BODEN + y, 0.05)
		if float(a["x"]) < -1.02: schafe.erase(a); n.queue_free()
	if nr >= anzahl and _schluss < 0.0: _schluss = 0.0; _wort = "Pssst, es schläft"
	if abschluss(dt, 1.0): return
	if gedrueckt and _pause <= 0.0: _springen()

func _springen() -> void:
	_pause = 0.2; var a: Dictionary = {}
	for b in schafe:
		if not b["aus"] and float(b["s"]) < 0.0 and (a.is_empty() or float(b["x"]) < float(a["x"])): a = b
	if a.is_empty() or float(a["x"]) > AB + 0.30: strafe(0.12); _wort = "Es ist noch zu weit weg"; klang.emit("rustle", 0.8); return
	var e: float = absf(float(a["x"]) - AB); a["q"] = clampf(1.0 - (e - 0.05 * leicht) / 0.13, 0.0, 1.0); a["s"] = 0.0; a["ab"] = a["x"]; klang.emit("dook", 1.7)

func _gelandet(a: Dictionary) -> void:
	nr += 1; _punkte += float(a["q"])
	if float(a["q"]) > 0.0: gesprungen += 1; _zaehler.text = str(gesprungen); _wort = "Weich gelandet" if float(a["q"]) > 0.8 else "Hopps, gerade so"; klang.emit("bubble", 1.2); platzen(_sterne, Vector3(a["x"], BODEN + 0.12, 0.08))
	else: _wort = "Zu früh, es stolpert"; klang.emit("chop", 0.7)

func _rums(a: Dictionary) -> void: nr += 1; schafe.erase(a); _wort = "Bumm, gegen den Zaun"; klang.emit("chop", 0.6); wegwerfen(a["n"], Vector3(0.45, 0.2, 0.7), 0.2, 0.7)

func zug() -> Array:
	for a in schafe:
		if not a["aus"] and float(a["s"]) < 0.0 and absf(float(a["x"]) - AB) < 0.03: return [Vector2.ZERO, _pause <= 0.0]
	return [Vector2.ZERO, false]
