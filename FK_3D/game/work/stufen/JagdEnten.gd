extends Fassung
## Fleisch ab Stufe 4: Die Blechentenbude. Zielen mit dem Bogen wie bisher. Enten fahren auf zwei Schienen vorbei. Ein bisschen vor sie zielen, der Pfeil braucht seine Zeit.

const WEIT: float = 1.15
const REIHEN: Array = [0.70, 1.28]
const FLUG: float = 0.24
const B: float = 1.75
var enten: Array = []                           # {n, x, r, v, um}
var geschossen: int = 0
var _pfeil: Dictionary = {}
var _laden: float = 0.4
var _bogen: Node3D = null
var _im_bogen: Node3D = null
var _punkt: MeshInstance3D = null
var _funk: CPUParticles3D = null
var _getroffen_: Dictionary = {}               # die zuletzt umgeklappte Ente

func _init() -> void:
	blickpunkt = Vector3(0.0, 1.05, 0.0); feld_kamera = Vector3(0.0, 1.15, 3.1)

func titel() -> String: return "Blechentenbude"
func hilfe() -> String: return "Maus oder Pfeiltasten: zielen, etwas vor die Ente. [E]: schießen"
func meldung() -> String: return "%s   Noch %d Pfeile" % [_wort, anzahl - geschossen]
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 3, "t": 14.0, "v": 4.0, "s": [
	["s", "Neu: Blechenten fahren auf zwei Schienen vorbei. Eine Dampfmaschine zieht sie."],
	["m", "In alle Richtungen: Ziel ein kleines Stück vor eine Ente."],
	["e", "[E] drücken: Der Pfeil fliegt, die Ente klappt um."]]}

func aufbauen() -> void:
	dauer = 34.0; anzahl = menge(15, 4); _wort = "Enten ahoi!"
	for r in 2:
		quader(Vector3(3.5, 0.10, 0.05), Color("4f8a8b"), Vector3(0, float(REIHEN[r]) - 0.05, 0.10)); quader(Vector3(3.5, 0.02, 0.06), Color("d9b25a"), Vector3(0, float(REIHEN[r]) + 0.01, 0.10))
		for i in 5: enten.append(_ente(r, -B + i * 0.72 + zufall.randf_range(0.0, 0.15)))
	for x in [-1.72, 1.72]: quader(Vector3(0.12, 1.75, 0.12), Color("8a5a38"), Vector3(x, 0.87, 0.05)); quader(Vector3(0.18, 0.05, 0.18), Color("d9b25a"), Vector3(x, 1.76, 0.05))
	_bogen = teil("Bogen"); _im_bogen = teil("Pfeil", _bogen); _punkt = kugel(0.018, Color("cf4a3e"), Vector3.ZERO, null, 1.0); _funk = splitter(Color("ffe08a"), Vector3.ZERO, 18, 0.026)

func _ente(r: int, x: float) -> Dictionary:
	var n: Node3D = teil("Blechente"); n.scale = Vector3(1.0 if r == 0 else -1.0, 1, 1) * 1.4; return {"n": n, "x": x, "r": r, "v": 0.42 if r == 0 else -0.55, "um": 0.0}

func ziel() -> Vector2: return Vector2(zeiger.x * WEIT, lerpf(0.65, 1.55, zeiger.y * 0.5 + 0.5))
func mitte(e: Dictionary, t: float) -> Vector2: return Vector2(float(e["x"]) + float(e["v"]) * t, float(REIHEN[e["r"]]) + 0.15)

func schritt(dt: float) -> void:
	_laden -= dt
	for e in enten:
		e["x"] = float(e["x"]) + float(e["v"]) * dt; e["um"] = maxf(0.0, float(e["um"]) - dt)
		if absf(float(e["x"])) > B and signf(float(e["x"])) == signf(float(e["v"])): e["x"] = -signf(float(e["v"])) * B; e["um"] = 0.0
		var n: Node3D = e["n"]; n.position = Vector3(e["x"], float(REIHEN[e["r"]]) + 0.012 * sin(zeit * 6.0 + float(e["x"]) * 4.0), 0.0); n.rotation.x = lerpf(n.rotation.x, -1.5 if float(e["um"]) > 0.0 else 0.0, minf(1.0, dt * 14.0))
	var z: Vector2 = ziel(); _punkt.position = Vector3(z.x, z.y, 0.16); _bogen.position = kamera.origin + Vector3(0.10 + z.x * 0.10, -0.30 + (z.y - 1.08) * 0.10, -0.62); _bogen.basis = Basis.looking_at(Vector3(z.x, z.y, 0.0) - _bogen.position, Vector3.UP); _bogen.rotate_object_local(Vector3.BACK, -0.30); _im_bogen.visible = _laden <= 0.0; _im_bogen.position.z = 0.10
	if gedrueckt and _laden <= 0.0 and _pfeil.is_empty() and geschossen < anzahl:
		geschossen += 1; var n: Node3D = teil("Pfeil"); n.position = _bogen.position; n.basis = Basis.looking_at(Vector3(z.x, z.y, 0.05) - n.position, Vector3.UP); _pfeil = {"n": n, "t": 0.0, "von": _bogen.position, "nach": Vector3(z.x, z.y, 0.05)}; klang.emit("rustle", 2.0)
	if not _pfeil.is_empty():
		_pfeil["t"] = float(_pfeil["t"]) + dt / FLUG; (_pfeil["n"] as Node3D).position = (_pfeil["von"] as Vector3).lerp(_pfeil["nach"], minf(1.0, _pfeil["t"]))
		if float(_pfeil["t"]) >= 1.0: _treffer()
	elif geschossen >= anzahl and _laden <= 0.0: fertig = true

## Steht etwas im Weg? (ab Stufe 5: pendelnde Schilde)
func verdeckt(_p: Vector2, _t: float) -> bool: return false

func _treffer() -> void:
	var p: Vector3 = _pfeil["nach"]; var n: Node3D = _pfeil["n"]; _pfeil = {}; _laden = 0.85; nr += 1
	for e in enten:
		var d: float = mitte(e, 0.0).distance_to(Vector2(p.x, p.y))
		if d > 0.21 * lerpf(1.0, leicht, 0.5) or float(e["um"]) > 0.0: continue
		_punkte += clampf(1.2 - 2.2 * d, 0.75, 1.0); e["um"] = 1.4; _getroffen_ = e; _wort = "Pling!"; klang.emit("anvil", 1.7); platzen(_funk, p); n.queue_free(); return
	_wort = "Daneben, ziel weiter vor sie"; klang.emit("pick", 0.7); wegwerfen(n, p + Vector3(0, -0.8, -0.3), 0.05, 0.6)

func zug() -> Array:
	var best: Dictionary = {}
	for e in enten:
		var x: float = mitte(e, FLUG).x
		if float(e["um"]) > 0.0 or absf(x) > 0.95 or verdeckt(mitte(e, FLUG), FLUG * 0.8 + 0.1): continue
		if best.is_empty() or absf(x - zeiger.x * WEIT) < absf(mitte(best, FLUG).x - zeiger.x * WEIT): best = e
	if best.is_empty(): return [zeiger, false]
	var m: Vector2 = mitte(best, FLUG); return [Vector2(m.x / WEIT, (m.y - 0.65) / 0.90 * 2.0 - 1.0), _laden <= 0.0 and _pfeil.is_empty() and m.distance_to(ziel()) < 0.06]
