extends Fassung
## Fleisch ab Stufe 5: Der Meisterschuss. Drei rote Ringe pendeln verschieden schnell. Nur wenn sie in einer Linie stehen, fliegt der Pfeil hindurch.

const Y: float = 1.12
const TIEFE: Array = [1.05, 0.60, 0.15]
const FLUG: float = 0.20
var w: float = 1.7
var takte: Array = [1.0, 2.0, 3.0]
var _phase: float = 0.6
var _ringe: Array = []
var _seile: Array = []
var _bogen: Node3D = null
var _im_bogen: Node3D = null
var _scheibe: Node3D = null
var _pfeil: Dictionary = {}
var _laden: float = 0.6
var _glanz: CPUParticles3D = null

func _init() -> void:
	blickpunkt = Vector3(0.0, 1.10, 0.0); feld_kamera = Vector3(0.0, 1.20, 3.1)

func titel() -> String: return "Der Meisterschuss"
func hilfe() -> String: return "[E]: schießen, kurz bevor alle drei Ringe genau hintereinander stehen"
func anleitung() -> Dictionary: return {"x": false, "y": false, "e": true, "n": 3, "t": 15.0, "s": [
	["s", "Drei Ringe pendeln vor der goldenen Scheibe, jeder in seinem Takt."],
	["s", "Immer wieder stehen alle drei für einen Moment in einer Linie. Dann leuchten sie grün."],
	["e", "[E] drücken: Der Pfeil fliegt durch alle Ringe ins Gold."]]}

func aufbauen() -> void:
	dauer = 37.0; anzahl = menge(11, 3); _wort = "Ganz ruhig ..."; blick(Vector3(0.0, 1.24, 3.0), Vector3(0.0, 1.10, 0.0))
	_scheibe = teil("Goldscheibe"); _scheibe.scale = Vector3.ONE * 1.9; _scheibe.position = Vector3(0, Y - 0.38, -0.25); quader(Vector3(0.5, Y - 0.38, 0.3), Color("8a5a38"), Vector3(0, (Y - 0.38) * 0.5, -0.30))
	for i in 3:
		var r: MeshInstance3D = ring(0.20, 0.030, Color("e2483a"), Vector3.ZERO); r.rotation.x = PI * 0.5; _ringe.append(r); _seile.append(walze(0.008, 1.0, Color("d8bc86"), Vector3.ZERO)); quader(Vector3(1.9, 0.05, 0.05), Color("8a5a38"), Vector3(0, 2.18, TIEFE[i]))
	_bogen = teil("Bogen"); _im_bogen = teil("Pfeil", _bogen); _glanz = splitter(Color("ffe08a"), Vector3(0, Y, -0.1), 26, 0.026)

func aus(i: int, vor: float = 0.0) -> float: return 0.34 * sin((_phase + w * vor) * float(takte[i]))
## Wie weit der schlechteste Ring in t Sekunden von der Linie weg ist
func schief(t: float) -> float: return maxf(absf(aus(0, t)), maxf(absf(aus(1, t)), absf(aus(2, t))))

func schritt(dt: float) -> void:
	_laden -= dt; _phase += w * dt; var gut: bool = schief(0.0) < 0.09
	for i in 3:
		var x: float = aus(i); var a := Vector3(0.0, 2.16, TIEFE[i]); var b := Vector3(x, Y + 0.10 * (1.0 - cos(x * 1.6)), TIEFE[i]); (_ringe[i] as Node3D).position = b; farbe(_ringe[i], Color("8dff7a") if gut else Color("e2483a")); var s: Node3D = _seile[i]; var o: Vector3 = b + Vector3(0, 0.19, 0); s.position = (a + o) * 0.5; s.scale = Vector3(1, a.distance_to(o), 1); s.rotation.z = atan2(o.x, a.y - o.y)
	_bogen.position = kamera.origin + Vector3(0.10, -0.32, -0.62); _bogen.basis = Basis.looking_at(Vector3(0, Y, 0) - _bogen.position, Vector3.UP); _bogen.rotate_object_local(Vector3.BACK, -0.30); _im_bogen.visible = _laden <= 0.0 and _pfeil.is_empty(); _im_bogen.position.z = 0.10
	if gedrueckt and _laden <= 0.0 and _pfeil.is_empty() and nr < anzahl:
		var n: Node3D = teil("Pfeil"); n.position = _bogen.position; n.basis = Basis.looking_at(Vector3(0, Y, -0.1) - n.position, Vector3.UP); _pfeil = {"n": n, "t": 0.0, "von": _bogen.position, "e": 0.0}; klang.emit("rustle", 2.0)
	if not _pfeil.is_empty():
		var alt: float = _pfeil["t"]; _pfeil["t"] = alt + dt / FLUG; (_pfeil["n"] as Node3D).position = (_pfeil["von"] as Vector3).lerp(Vector3(0, Y, -0.12), minf(1.0, _pfeil["t"]))
		if alt < 0.6 and float(_pfeil["t"]) >= 0.6: _pfeil["e"] = schief(0.0)
		if float(_pfeil["t"]) >= 1.0: _ziel()
	elif nr >= anzahl:
		if _schluss < 0.0: _schluss = 0.0; _wort = "Meisterlich!" if guete() > 0.7 else "Alle Pfeile verschossen"
		abschluss(dt, 0.9)

func _ziel() -> void:
	var e: float = _pfeil["e"]; var n: Node3D = _pfeil["n"]; _pfeil = {}; nr += 1; _laden = 0.75; var q: float = clampf(1.0 - (e - 0.075 * leicht) / 0.10, 0.0, 1.0); _punkte += q
	if q > 0.0: _wort = "Durch alle drei Ringe!" if q > 0.7 else "Er hat einen Ring gestreift"; klang.emit("anvil", 1.4 + 0.3 * q); platzen(_glanz, Vector3(0, Y, -0.05)); n.position = Vector3(zufall.randf_range(-0.12, 0.12), Y + zufall.randf_range(-0.12, 0.12), -0.12); _wackeln()
	else: _wort = "Klirr! Ein Ring war im Weg"; klang.emit("pick", 0.8); wegwerfen(n, Vector3(0.5, 0.0, 0.8), 0.15, 0.5)
	takte = [[1.0, 2.0, 3.0], [2.0, 1.0, 3.0], [3.0, 1.0, 2.0], [1.0, 3.0, 2.0]][zufall.randi_range(0, 3)]; w = zufall.randf_range(1.45, 1.95)

func _wackeln() -> void: _scheibe.rotation.z = 0.06; bewegung().tween_property(_scheibe, "rotation:z", 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func zug() -> Array: return [Vector2.ZERO, _laden <= 0.0 and _pfeil.is_empty() and schief(FLUG * 0.6) < 0.05]
