extends Fassung
## Badehaus ab Stufe 5: Bademeister an der Wasserrutsche. Das nächste Frettchenkind darf erst los, wenn unten keine Ente im Weg schwimmt.

const RUTSCH: float = 1.15                       # Sekunden bis ins Wasser
const PLATZ: float = 0.21
const WASSER: float = 0.34
const Z: float = 0.30
const LANDE_X: float = 0.05
var enten: Array = []                            # {"n", "x", "v"}
var _naechste_ente: float = 0.2
var _kind: Node3D = null
var _faehrt: float = -1.0
var _bereit: float = 0.0
var _becken: Array = []
var _spritz: CPUParticles3D = null
var _ampel: MeshInstance3D = null
var _bahn: PackedVector3Array = PackedVector3Array()
var _marke: MeshInstance3D = null

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.66, 0.0); feld_kamera = Vector3(0.0, 1.30, 2.05)

func titel() -> String: return "Die Wasserrutsche"
func hilfe() -> String: return "[E]: Rutsche frei! Vorher schauen, wo die Enten gleich schwimmen. Im Ring darf keine sein, wenn das Kind landet"
func anleitung() -> Dictionary: return {"x": false, "y": false, "e": true, "n": 3, "t": 16.0, "s": [
	["s", "Oben wartet ein Frettchenkind. Unten schwimmen Enten vorbei."],
	["s", "Eine gute Sekunde dauert die Rutschpartie. Ist der Ring dann frei?"],
	["e", "[E]: Los geht es!"]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(11, 3); _wort = "Noch warten ..."; blick(Vector3(0.0, 1.20, 2.35), Vector3(0.0, 0.72, 0.05))
	quader(Vector3(2.10, 0.36, 0.80), Color("a8896a"), Vector3(0, 0.14, Z)); quader(Vector3(1.98, 0.06, 0.68), Color("4aa8d8"), Vector3(0, 0.31, Z), null, 0.12)
	for i in 23: var q: float = i / 22.0; _bahn.append(Vector3(lerpf(-0.80, LANDE_X - 0.10, q), lerpf(1.24, WASSER + 0.10, smoothstep(0.0, 0.92, q)), lerpf(-0.35, Z, q * q) + 0.06 * sin(q * TAU)))
	schlauch(_bahn, 0.075, Color("e0574a")); var innen := PackedVector3Array()
	for p in _bahn: innen.append(p + Vector3(0, 0.035, 0.01))
	schlauch(innen, 0.055, Color("8fd3f0"), null, 0.1)
	quader(Vector3(0.30, 0.04, 0.30), Color("9c6a42"), Vector3(-0.92, 1.20, -0.38))
	for a in [Vector2(-1.03, -0.50), Vector2(-0.81, -0.50), Vector2(-1.03, -0.26), Vector2(-0.81, -0.26)]: quader(Vector3(0.035, 1.20, 0.035), Color("8a5a38"), Vector3(a.x, 0.60, a.y))
	_ampel = kugel(0.05, Color("e2483a"), Vector3(-0.62, 1.42, -0.30), null, 1.0); _marke = ring(PLATZ, 0.014, Color("ffe08a"), Vector3(LANDE_X, WASSER + 0.012, Z)); _spritz = splitter(Color("cdeefb"), Vector3(LANDE_X, WASSER + 0.05, Z), 46, 0.03); _spritz.initial_velocity_max = 2.2; _bereit = 0.4
	var x: float = 0.5
	while x < 1.0: _ente(x); x += 0.6

func _ente(x: float) -> void:
	var n: Node3D = teil("Blechente"); n.scale = Vector3.ONE * 1.05; n.rotation.y = PI; enten.append({"n": n, "x": x, "v": zufall.randf_range(0.34, 0.50) if enten.is_empty() else clampf(float(enten[-1]["v"]) + zufall.randf_range(-0.05, 0.05), 0.32, 0.52)})

## Ist der Landeplatz in t Sekunden frei?
func frei_in(t: float, rand: float = 0.0) -> bool:
	for e in enten:
		if absf(float(e["x"]) - float(e["v"]) * t - LANDE_X) < PLATZ + rand: return false
	return true

func schritt(dt: float) -> void:
	_pause -= dt; _naechste_ente -= dt
	if _naechste_ente <= 0.0: _ente(1.05); _naechste_ente = [0.90, 1.0, 1.1, 1.25, 2.6][zufall.randi_range(0, 4)]
	for e in enten.duplicate():
		e["x"] -= float(e["v"]) * dt; var n: Node3D = e["n"]; n.position = Vector3(e["x"], WASSER - 0.03 + 0.008 * sin(zeit * 5.0 + float(e["x"]) * 6.0), Z); n.rotation.z = 0.06 * sin(zeit * 4.0 + float(e["v"]) * 30.0)
		if float(e["x"]) < -1.02: enten.erase(e); n.queue_free()
	for b in _becken.duplicate():
		b[1] += dt; (b[0] as Node3D).position.z += 0.22 * dt; (b[0] as Node3D).position.y = WASSER - 0.10 - 0.05 * b[1]
		if b[1] > 0.8: _becken.erase(b); (b[0] as Node).queue_free()
	if abschluss(dt, 1.0): return
	if _kind == null:
		_bereit -= dt
		if _bereit <= 0.0: _kind = teil("Badekind_%d" % (1 + nr % 3)); _kind.position = _bahn[0] + Vector3(-0.02, 0.04, 0); aufploppen(_kind, 0.2); _wort = "Bereit!"
		return
	farbe(_ampel, Color("5fd06a") if _faehrt >= 0.0 else Color("e2483a"))
	if _faehrt < 0.0:
		if gedrueckt and _pause <= 0.0: _faehrt = 0.0; _wort = "Huiii!"; klang.emit("wind", 1.8)
		return
	_faehrt += dt; var q: float = clampf(_faehrt / RUTSCH, 0.0, 1.0); q = lerpf(q * q, q, 0.45); _kind.position = _bahn[clampi(int(q * 22.0), 0, 21)].lerp(_bahn[clampi(int(q * 22.0) + 1, 0, 22)], fmod(q * 22.0, 1.0)) + Vector3(0, 0.035, 0); _kind.rotation.z = -0.5
	if _faehrt >= RUTSCH: _landen()

func _landen() -> void:
	var gut: bool = frei_in(0.0, -0.045 * leicht); nr += 1; _faehrt = -1.0; _bereit = 0.55; _pause = 0.2; klang.emit("splash", 1.2 if gut else 0.8); platzen(_spritz, Vector3(LANDE_X, WASSER + 0.05, Z)); _kind.rotation.z = 0.0; _becken.append([_kind, 0.0]); _kind = null
	if gut: _punkte += 1.0; _wort = "Platsch, genau in die Lücke!"
	else:
		strafe(0.35); _wort = "Quaaak! Eine Ente war im Weg"; klang.emit("dook", 1.6)
		for e in enten:
			if absf(float(e["x"]) - LANDE_X) < PLATZ + 0.1: huepfer(e["n"], 1.35, 0.4)
	if nr >= anzahl: _schluss = 0.0; _wort = "Alle sind heil unten!"

func zug() -> Array: return [Vector2.ZERO, _kind != null and _faehrt < 0.0 and _pause <= 0.0 and frei_in(RUTSCH, 0.03)]
