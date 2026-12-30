extends Fassung
## Ratsstube ab Stufe 3: Posteingang. Jeder Brief gehört in ein Fach: Die Farbe sagt die Reihe, die Marke die Spalte. Zur Halbzeit wird umgeräumt.

const W: int = 4
const H: int = 3
const X: float = 0.30
const Y: float = 0.23
const Z: float = -0.16
const UNTEN: float = 0.16
const MARKEN: Array = ["🍓", "💧", "🔨", "⭐"]
const TINTE := Color("4a2f22")
const FARBEN: Array = [Color("b03a2a"), Color("2c62a0"), Color("c48a10")]
var spalten: Array = [0, 1, 2, 3]
var reihen: Array = [0, 1, 2]
var marke: int = 0
var farbe_: int = 0
var wahl: Vector2i = Vector2i.ZERO
var _da: float = -0.4                            # < 0: der nächste Brief ist unterwegs
var _brief: Node3D = null
var _koepfe: Array = []
var _baender: Array = []
var _rahmen: MeshInstance3D = null
var _uhr: MeshInstance3D = null
var _glanz: CPUParticles3D = null
var _um: float = 0.0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.36, 0.0); feld_kamera = Vector3(0.0, 0.75, 1.45)

func felder() -> Vector2i: return Vector2i(W, H)
func titel() -> String: return "Posteingang"
func hilfe() -> String: return "Maus oder Pfeiltasten: Fach wählen, [E]: Brief einwerfen. Farbe = Reihe, Marke = Spalte"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 3, "t": 14.0, "s": [
	["m", "Schau auf den Brief: Die Farbe zeigt die Reihe, die Marke die Spalte."],
	["e", "[E] wirft ihn in das gewählte Fach."],
	["s", "Zur Halbzeit wird umgeräumt. Dann wohnen alle woanders!"]]}

static func _ort(p: Vector2i) -> Vector3: return Vector3((p.x - (W - 1) * 0.5) * X + 0.07, UNTEN + (H - 1 - p.y + 0.5) * Y, Z)

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(22, 6); _wort = "Post ist da!"; blick(Vector3(0.0, 0.62, 1.42), Vector3(0.0, 0.38, 0.0))
	var b: float = W * X + 0.05; var h: float = H * Y; var m: Vector3 = Vector3(0.07, UNTEN + h * 0.5, Z)
	quader(Vector3(b, h + 0.05, 0.02), Color("5a3d2a"), m + Vector3(0, 0, -0.13))
	for y in H + 1: quader(Vector3(b, 0.022, 0.26), Color("a87444"), Vector3(m.x, UNTEN + y * Y, Z))
	for x in W + 1: quader(Vector3(0.022, h, 0.26), Color("a87444"), Vector3(m.x + (x - W * 0.5) * X, m.y, Z))
	quader(Vector3(b, UNTEN, 0.22), Color("7a5236"), Vector3(m.x, UNTEN * 0.5, Z))
	for x in W:
		quader(Vector3(0.15, 0.13, 0.02), Color("cdb688"), Vector3(_ort(Vector2i(x, 0)).x, UNTEN + h + 0.09, Z + 0.10)); _koepfe.append(schrift(MARKEN[x], 0.10, TINTE, Vector3(_ort(Vector2i(x, 0)).x, UNTEN + h + 0.09, Z + 0.116)))
	for y in H: _baender.append(quader(Vector3(0.10, Y * 0.72, 0.03), FARBEN[y], Vector3(m.x - b * 0.5 - 0.08, _ort(Vector2i(0, y)).y, Z + 0.10)))
	_rahmen = quader(Vector3(X * 0.92, 0.016, 0.02), Color("ffc15e"), Vector3.ZERO, null, 0.5)
	for q in [[Vector3(0, Y * 0.88, 0), Vector3(X * 0.92, 0.016, 0.02)], [Vector3(-X * 0.45, Y * 0.44, 0), Vector3(0.016, Y * 0.88, 0.02)], [Vector3(X * 0.45, Y * 0.44, 0), Vector3(0.016, Y * 0.88, 0.02)]]: quader(q[1], Color("ffc15e"), q[0], _rahmen, 0.5)
	_uhr = quader(Vector3(0.42, 0.014, 0.022), Color("58b26a"), Vector3(0, 0.012, 0.47), null, 0.5)
	_glanz = splitter(Color("ffe08a"), Vector3.ZERO, 16, 0.018)

func _neu() -> void:
	var a: Array = [marke, farbe_]
	while [marke, farbe_] == a: marke = zufall.randi_range(0, W - 1); farbe_ = zufall.randi_range(0, H - 1)
	_brief = Node3D.new(); add_child(_brief); _brief.position = Vector3(-0.8, 0.10, 0.42); _brief.rotation.x = -0.75
	quader(Vector3(0.34, 0.21, 0.010), Color("d2bf98"), Vector3.ZERO, _brief)
	quader(Vector3(0.34, 0.05, 0.012), FARBEN[farbe_], Vector3(0, -0.08, 0.001), _brief); quader(Vector3(0.115, 0.115, 0.012), Color("e6d6ae"), Vector3(0.095, 0.03, 0.002), _brief)
	schrift(MARKEN[marke], 0.10, TINTE, Vector3(0.095, 0.03, 0.010), _brief)
	for i in 2: quader(Vector3(0.12, 0.010, 0.011), Color("a08c70"), Vector3(-0.08, 0.04 - 0.035 * i, 0.001), _brief)
	_da = 0.0; klang.emit("rustle", 1.4)

func passend() -> Vector2i: return Vector2i(spalten.find(marke), reihen.find(farbe_))
func geduld() -> float: return lerpf(4.6, 2.7, float(nr) / anzahl) * leicht

func schritt(dt: float) -> void:
	wahl = Vector2i(feld(W), clampi(roundi((1.0 - zeiger.y) * 0.5 * (H - 1)), 0, H - 1))
	_rahmen.position = _rahmen.position.lerp(_ort(wahl) + Vector3(0, -Y * 0.44, 0.135), minf(1.0, dt * 20.0))
	if _um > 0.0: _um -= dt
	for x in W: (_koepfe[x] as Node3D).scale = Vector3.ONE * (1.0 + 0.35 * maxf(0.0, sin(_um * 6.0)))
	if abschluss(dt, 0.7): return
	if _da < 0.0:
		_da += dt; _uhr.visible = false
		if _da >= 0.0:
			if nr >= anzahl: _schluss = 0.0; _wort = "Alles verteilt!"; return
			_neu()
		return
	_da += dt; _brief.position = _brief.position.lerp(Vector3(0.0, 0.10, 0.42), minf(1.0, dt * 11.0))
	var rest: float = 1.0 - _da / geduld(); _uhr.visible = true; _uhr.scale.x = maxf(0.02, rest); farbe(_uhr, Color("d8382f").lerp(Color("58b26a"), clampf(rest * 1.6, 0.0, 1.0)))
	if gedrueckt and _da > 0.15: _einwerfen()
	elif rest <= 0.0: _wort = "Zu langsam, der nächste Sack kommt"; klang.emit("rustle", 0.6); wegwerfen(_brief, Vector3(-0.9, 0.0, 0.5)); _naechster(0.25)

func _einwerfen() -> void:
	var o: Vector3 = _ort(wahl); var p: Vector2i = passend()
	if wahl == p: _punkte += 1.0; _wort = "Zugestellt!"; klang.emit("chop", 1.5); platzen(_glanz, o + Vector3(0, 0, 0.14)); werfen(_brief, o + Vector3(0, -0.03, 0.0), 0.12, 0.22, _brief.queue_free)
	else: _wort = "Falsche Reihe" if wahl.y != p.y else "Falsche Spalte"; klang.emit("dook", 0.8); wegwerfen(_brief, Vector3(0.9, 0.0, 0.5))
	_naechster(0.22)

func _naechster(pause: float) -> void:
	_brief = null; nr += 1; _da = -pause
	if nr == anzahl / 2:
		_da = -1.3; _um = 1.05; _wort = "Umgeräumt! Alle wohnen woanders"; klang.emit("hammer", 1.0); var s: Array = spalten.duplicate(); var r: Array = reihen.duplicate()
		while spalten == s: _mischen(spalten)
		while reihen == r: _mischen(reihen)
		for x in W: (_koepfe[x] as Label3D).text = MARKEN[spalten[x]]
		for y in H: farbe(_baender[y], FARBEN[reihen[y]])

func _mischen(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1): var j: int = zufall.randi_range(0, i); var h: int = a[i]; a[i] = a[j]; a[j] = h

func zug() -> Array:
	if _da < 0.0 or _brief == null: return [zeiger, false]
	var p: Vector2i = passend(); return [Vector2(feld_x(p.x, W), -feld_x(p.y, H)), wahl == p and _da > 0.55]
