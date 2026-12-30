extends Fassung
## Eisenbarren ab Stufe 4: Das Kugellabyrinth. Frisch gegossene Eisenkugeln rollen über die Kipptafel ins Wasserbad. Vorsicht, Löcher!

const B: float = 0.52                            # halbe Breite und Tiefe der Tafel
const T: float = 0.34
const WAND: Array = [-0.26, 0.0, 0.26]
const LUECKE: float = 0.21
const R: float = 0.034
const LOCH: float = 0.046
const TAFEL_Y: float = 0.16
var ort: Vector2 = Vector2.ZERO                  # x nach rechts, y nach vorn
var v: Vector2 = Vector2.ZERO
var loecher: Array = []
var _tafel: Node3D = null
var _kugel: Node3D = null
var _lochteile: Array = []
var _roll: float = 0.0
var _laut: float = 0.0
var _zisch: CPUParticles3D = null
var _versuch: int = 0

func _init() -> void: blickpunkt = Vector3(0.0, 0.16, 0.0)

func titel() -> String: return "Das Kugellabyrinth"
func hilfe() -> String: return "Maus oder Pfeiltasten: Tafel kippen. Die glühende Kugel durch die Gänge ins Wasserbad rollen, nicht in die Löcher"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": false, "t": 14.0, "s": [
	["m", "Die Tafel kippt dorthin, wohin du zeigst, und die glühende Kugel rollt los."],
	["s", "Durch alle Gänge bis zum blauen Wasserbad. In die Löcher darf sie nicht fallen."],
	["m", "Zum Bremsen kurz in die andere Richtung kippen."]]}

static func start() -> Vector2: return Vector2(-0.39, -T + 0.08)
static func ziel() -> Vector2: return Vector2(0.39, -T + 0.09)

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(4, 1); _wort = "Vorsichtig kippen"; blick(Vector3(0.0, 1.22, 0.92), Vector3(0.0, 0.14, 0.02))
	for q in [-1.0, 1.0]: quader(Vector3(0.06, 0.20, 0.10), Color("5b6670"), Vector3(q * (B + 0.10), 0.10, 0)); walze(0.03, 0.08, Color("d9b25a"), Vector3(q * (B + 0.07), TAFEL_Y, 0)).rotation.z = PI * 0.5
	_tafel = Node3D.new(); _tafel.position.y = TAFEL_Y; add_child(_tafel); quader(Vector3(B * 2, 0.03, T * 2), Color("c49a62"), Vector3(0, -0.015, 0), _tafel)
	for q in [-1.0, 1.0]: quader(Vector3(B * 2 + 0.06, 0.08, 0.03), Color("7a5236"), Vector3(0, 0.02, q * (T + 0.015)), _tafel); quader(Vector3(0.03, 0.08, T * 2), Color("7a5236"), Vector3(q * (B + 0.015), 0.02, 0), _tafel)
	for i in 3: var l: float = T * 2 - LUECKE; quader(Vector3(0.024, 0.06, l), Color("8a5a38"), Vector3(WAND[i], 0.03, -T + l * 0.5 if i != 1 else T - l * 0.5), _tafel)
	walze(0.088, 0.012, Color("d9b25a"), Vector3(ziel().x, 0.003, ziel().y), _tafel); walze(0.076, 0.014, Color("4aa8d8"), Vector3(ziel().x, 0.004, ziel().y), _tafel, 0.2)
	_kugel = kugel(R, Color("ff7a26"), Vector3.ZERO, _tafel, 0.8); _zisch = funken(Color("eef6fa"), Vector3.ZERO, 26, 0.026); _zisch.one_shot = true; _zisch.gravity = Vector3(0, 0.5, 0); _neu()

func _neu() -> void:
	for n in _lochteile: (n as Node).queue_free()
	_lochteile = []; loecher = []
	for i in 4:
		var c: float = -0.39 + i * 0.26; var s: float = -1.0 if zufall.randf() < 0.5 else 1.0; loecher.append(Vector2(c + s * 0.062, zufall.randf_range(-0.06, 0.08)))
	for l in loecher: _lochteile.append(walze(LOCH, 0.006, Color("1d1614"), Vector3(l.x, 0.001, l.y), _tafel))
	_zurueck()

func _zurueck() -> void: ort = start(); v = Vector2.ZERO; _pause = 0.45; _kugel.visible = true; _kugel.scale = Vector3.ONE; _versuch += 1; farbe(_kugel as MeshInstance3D, Color("ff7a26"), 0.8)

func schritt(dt: float) -> void:
	_pause -= dt; _laut -= dt; _tafel.rotation = _tafel.rotation.lerp(Vector3(-zeiger.y * 0.20, 0, -zeiger.x * 0.20), minf(1.0, dt * 12.0))
	if abschluss(dt, 0.8): return
	if _pause <= 0.0:
		if not _kugel.visible: 
			if nr >= anzahl: _schluss = 0.0; _wort = "Alle Kugeln sind kühl!"; return
			_neu(); return
		for i in 3: _rollen(dt / 3.0)
	_kugel.position = Vector3(ort.x, R, ort.y); _roll += v.length() * dt
	if v.length() > 0.12 and _laut <= 0.0: _laut = 0.20; klang.emit("rustle", 1.2 + v.length())
	if _pause > 0.0 or not _kugel.visible: return
	for l in loecher:
		if (ort - l).length() < LOCH * 0.72: strafe(0.18 / leicht); _wort = "Plumps! Noch mal"; klang.emit("chop", 0.7); _zurueck(); return
	if (ort - ziel()).length() < 0.062:
		nr += 1; _punkte += 1.0; _wort = "Zisch!"; klang.emit("splash", 1.4); platzen(_zisch, Vector3(ort.x, TAFEL_Y + 0.05, ort.y)); _kugel.visible = false; _pause = 0.5

func _rollen(dt: float) -> void:
	v += Vector2(zeiger.x, -zeiger.y) * 1.9 * dt; v *= 1.0 - 0.9 * dt; var neu: Vector2 = ort + v * dt
	if absf(neu.x) > B - R: neu.x = signf(neu.x) * (B - R); v.x *= -0.25
	if absf(neu.y) > T - R: neu.y = signf(neu.y) * (T - R); v.y *= -0.25
	for i in 3:
		var a: float = -T if i != 1 else -T + LUECKE; var e: float = T - LUECKE if i != 1 else T
		var nah := Vector2(clampf(neu.x, WAND[i] - 0.012, WAND[i] + 0.012), clampf(neu.y, a, e)); var d: Vector2 = neu - nah
		if d.length() < R and d.length() > 0.0001: var n: Vector2 = d.normalized(); neu = nah + n * R; v -= n * minf(0.0, v.dot(n)) * 1.25
	ort = neu

func zug() -> Array:
	var i: int = clampi(floori((ort.x + B) / 0.26), 0, 3); var runter: bool = i % 2 == 0; var c: float = -0.39 + i * 0.26; var l: Vector2 = loecher[i]; var hin := Vector2(c - signf(l.x - c) * 0.052, ort.y + (0.17 if runter else -0.17)); var ende: float = T - 0.10
	if absf(ort.y - l.y) > 0.10 and ((ort.y > l.y) == runter): hin.x = c
	if i < 3 and ((runter and ort.y > ende - 0.05) or (not runter and ort.y < -ende + 0.05)): hin = Vector2(c + 0.30, ende if runter else -ende)
	elif runter and hin.y > ende: hin.y = ende
	elif not runter and hin.y < -ende: hin.y = -ende
	if i == 3 and ort.y < l.y - 0.10: hin = ziel()
	if absf(ort.x - hin.x) > 0.05 and i == clampi(floori((hin.x + B) / 0.26), 0, 3) and absf(ort.y - l.y) < 0.16: hin.y = ort.y
	var a: Vector2 = ((hin - ort) * 9.0 - v * 4.2) / 1.9
	return [Vector2(a.x, -a.y).clamp(-Vector2.ONE, Vector2.ONE), false]
