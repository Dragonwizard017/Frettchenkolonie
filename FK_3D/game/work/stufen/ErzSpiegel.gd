extends Fassung
## Eisen ab Stufe 5: Die Kristallhöhle. Dreh die Spiegelkristalle, bis der Lichtstrahl den schlafenden Kristall weckt. Wer erst schaut, dreht weniger.

const W: int = 5
const H: int = 3
const A: float = 0.36
var spiegel: Dictionary = {}                     # Vector2i -> {"n", "s": gerade "/" ?, "soll", "weg": auf dem Lichtweg}
var wahl: Vector2i = Vector2i(2, 1)
var _start: int = 0
var _ziel: Array = []                            # [letztes Feld, Richtung]
var _noetig: int = 0
var _gedreht: int = 0
var _strahlen: Array = []
var _marke: MeshInstance3D = null
var _lampe: Node3D = null
var _schatz: Node3D = null
var _glanz: CPUParticles3D = null

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.0, 0.0); feld_kamera = Vector3(0.0, 0.10, 1.95); feld_hoehe = 0.80

func felder() -> Vector2i: return Vector2i(W, H)
func titel() -> String: return "Die Kristallhöhle"
func hilfe() -> String: return "Maus oder Pfeiltasten: Kristall wählen, [E]: drehen. Das Licht soll den großen Kristall treffen. Wenig drehen zählt mehr"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 4, "t": 16.0, "s": [
	["s", "Links scheint die Grubenlampe herein. An jedem Spiegelkristall knickt der Strahl ab."],
	["m", "Kristall wählen: mit den Augen dem Licht folgen, wo es hin müsste."],
	["e", "[E] dreht ihn. Trifft das Licht den großen Kristall, leuchtet die Höhle."]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(4, 2); _wort = "Wohin läuft das Licht?"; blick(Vector3(0.0, 0.06, 2.0), Vector3.ZERO)
	quader(Vector3(2.20, 1.62, 0.04), Color("352f4a"), Vector3(0, 0, 0.0))
	for x in W:
		for y in H: quader(Vector3(0.33, 0.33, 0.012), Color("443d5e"), Vector3(_ort(Vector2i(x, y)).x, _ort(Vector2i(x, y)).y, 0.018))
	_lampe = teil("Grubenlampe"); _marke = ring(0.185, 0.013, Color("ffc15e"), Vector3.ZERO); _marke.rotation.x = PI * 0.5
	_glanz = splitter(Color("ffe9a0"), Vector3.ZERO, 40, 0.026); _raetsel()

static func _ort(p: Vector2i) -> Vector3: return Vector3((p.x - 2) * A, (1 - p.y) * A, 0.09)
## Lichtweg: [Felder mit Spiegeln, letztes Feld, Richtung, alle Ecken]
func weg(soll: bool) -> Array:
	var p := Vector2i(0, _start); var d := Vector2i.RIGHT; var ecken: Array = []; var letzte: Vector2i = p
	for i in 40:
		if p.x < 0 or p.y < 0 or p.x >= W or p.y >= H: break
		letzte = p
		if spiegel.has(p):
			ecken.append(p); d = Vector2i(-d.y, -d.x) if bool(spiegel[p]["soll" if soll else "s"]) else Vector2i(d.y, d.x)
		p += d
	return [ecken, letzte, d]

func _raetsel() -> void:
	for p in spiegel: (spiegel[p]["n"] as Node).queue_free()
	if _schatz != null: _schatz.queue_free()
	var schwer: int = mini(3 + nr / 2, 4)
	for v in 600:
		spiegel = {}; _start = zufall.randi_range(0, H - 1)
		while spiegel.size() < 7: var p := Vector2i(zufall.randi_range(0, W - 1), zufall.randi_range(0, H - 1)); spiegel[p] = {"n": null, "soll": zufall.randf() < 0.5, "s": false, "weg": false}
		var a: Array = weg(true); var e: Array = a[0]; var einmal: Dictionary = {}
		for p in e: einmal[p] = true
		if e.size() != schwer or einmal.size() != e.size() or (a[2] == Vector2i.LEFT): continue
		_ziel = [a[1], a[2]]; _noetig = 0
		for p in spiegel: spiegel[p]["s"] = zufall.randf() < 0.5; spiegel[p]["weg"] = einmal.has(p)
		for p in e:
			if spiegel[p]["s"] != spiegel[p]["soll"]: _noetig += 1
		if _noetig >= 2 and not _getroffen(): break
	_gedreht = 0
	for p in spiegel:
		var n: Node3D = teil("Spiegelkristall"); n.position = _ort(p); n.rotation.z = _winkel(p); spiegel[p]["n"] = n; aufploppen(n, 0.25)
	_lampe.position = Vector3(-W * 0.5 * A - 0.08, _ort(Vector2i(0, _start)).y, 0.09)
	_schatz = teil("Kristalldruse"); _schatz.scale = Vector3.ONE * 0.95; _schatz.position = _ort(_ziel[0]) + Vector3(_ziel[1].x, -_ziel[1].y, 0) * 0.31 + Vector3(0, -0.10, 0); _licht()

func _winkel(p: Vector2i) -> float: return PI * 0.25 if bool(spiegel[p]["s"]) else -PI * 0.25
func _getroffen() -> bool: var a: Array = weg(false); return a[1] == _ziel[0] and a[2] == _ziel[1]

func _licht() -> void:
	for s in _strahlen: (s as Node).queue_free()
	_strahlen = []; var a: Array = weg(false); var pts: Array = [_lampe.position]
	for p in a[0]: pts.append(_ort(p))
	pts.append(_ort(a[1]) + Vector3(a[2].x, -a[2].y, 0) * 0.24)
	var gut: bool = _getroffen()
	for i in pts.size() - 1:
		var v: Vector3 = pts[i + 1] - pts[i]
		if v.length() < 0.01: continue
		var s: MeshInstance3D = walze(0.013 if not gut else 0.020, v.length(), Color("ffd45c"), (pts[i] + pts[i + 1]) * 0.5 + Vector3(0, 0, 0.03), null, 1.2); s.rotation.z = atan2(v.y, v.x) - PI * 0.5; _strahlen.append(s)

func schritt(dt: float) -> void:
	_pause -= dt; wahl = Vector2i(feld(W), clampi(roundi((1.0 - zeiger.y) * 0.5 * (H - 1)), 0, H - 1)); _marke.position = _ort(wahl) + Vector3(0, 0, 0.12)
	for p in spiegel:
		var n: Node3D = spiegel[p]["n"]; n.rotation.z = lerp_angle(n.rotation.z, _winkel(p), minf(1.0, dt * 16.0))
	if abschluss(dt, 0.9): return
	if _ziel.is_empty(): 
		if _pause <= 0.0: _raetsel()
		return
	if gedrueckt and _pause <= 0.0:
		if not spiegel.has(wahl): _wort = "Hier ist kein Kristall"; _pause = 0.15; return
		_pause = 0.22; spiegel[wahl]["s"] = not bool(spiegel[wahl]["s"]); _gedreht += 1; klang.emit("pick", 1.7); _wort = "Dem Strahl folgen"; _licht()
		if _getroffen(): _geweckt()

func _geweckt() -> void:
	var q: float = clampf(1.0 - 0.14 * maxf(0.0, _gedreht - _noetig - 1.0 * leicht), 0.1, 1.0); nr += 1; _punkte += q; _pause = 0.95
	_wort = "Wach! Ohne Umweg" if q > 0.95 else "Der Kristall leuchtet!"; klang.emit("anvil", 1.4 + 0.15 * nr); platzen(_glanz, _schatz.position + Vector3(0, 0.08, 0.1)); huepfer(_schatz, 1.35, 0.5); _ziel = []
	if nr >= anzahl: _schluss = 0.0

func zug() -> Array:
	if _ziel.is_empty(): return [zeiger, false]
	for p in spiegel:
		if spiegel[p]["weg"] and spiegel[p]["s"] != spiegel[p]["soll"]: return [Vector2(feld_x(p.x, W), -feld_x(p.y, H)), wahl == p and _pause <= 0.0]
	return [zeiger, false]
