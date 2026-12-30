extends Fassung
## Observatorium auf Stufe 5: Kometenjagd. Kometen ziehen durch das Fernrohr. Den Sucher daraufhalten und im richtigen Moment ein Foto machen.

const R: float = 0.60
const MX: float = -0.22
var weg_: Array = []                             # [Anfang, Mitte, Ende]
var t: float = -0.5
var sucher: Vector2 = Vector2.ZERO
var _komet: Node3D = null
var _schweif: Array = []
var _rahmen: Node3D = null
var _blitz: MeshInstance3D = null
var _album: int = 0
var _dauer_: float = 3.0
var _glitzer: CPUParticles3D = null

func _init() -> void: blickpunkt = Vector3(0.0, 0.0, 0.0)

func titel() -> String: return "Kometenjagd"
func hilfe() -> String: return "Maus oder Pfeiltasten: Sucher bewegen. [E]: Foto machen, wenn der Komet mitten im Sucher ist. Für jeden Kometen gibt es ein Bild"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 2, "t": 14.0, "s": [
	["s", "Gleich zieht ein Komet durch das Fernrohr. Schau, wohin er fliegt."],
	["m", "Mit dem Sucher mitgehen, ein kleines Stück voraus."],
	["e", "Ist er genau in der Mitte: [E], Foto!"]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(10, 2); _wort = "Da kommt einer!"; teil("Himmelsrohr").position = Vector3(MX, 0, 0)
	for i in 34: var o: Vector2 = Vector2.from_angle(zufall.randf() * TAU) * R * 0.95 * sqrt(zufall.randf()); kugel(zufall.randf_range(0.004, 0.009), Color("fff6d8"), _im(o, 0.0), null, 0.8)
	quader(Vector3(0.44, 0.72, 0.02), Color("8a5a38"), Vector3(0.86, 0.02, 0.03)); quader(Vector3(0.40, 0.68, 0.024), Color("f1e6cb"), Vector3(0.86, 0.02, 0.032))
	_komet = Node3D.new(); add_child(_komet); kugel(0.034, Color("fff2b0"), Vector3.ZERO, _komet, 1.6)
	for i in 14: _schweif.append(kugel(0.028 - 0.0016 * i, Color("8fd8ff").lerp(Color("4c6fd0"), i / 14.0), Vector3.ZERO, null, 1.0))
	_rahmen = Node3D.new(); add_child(_rahmen); var r: MeshInstance3D = ring(0.105, 0.008, Color("ffc15e"), Vector3.ZERO); r.reparent(_rahmen); r.rotation.x = PI * 0.5
	for q in 4: var s: MeshInstance3D = quader(Vector3(0.045, 0.007, 0.006), Color("ffc15e"), Vector3(cos(q * PI * 0.5), sin(q * PI * 0.5), 0) * 0.125, _rahmen, 0.6); s.rotation.z = q * PI * 0.5
	_blitz = walze(R, 0.004, Color(1, 1, 1, 0.0), Vector3(MX, 0, 0.09)); _blitz.rotation.x = PI * 0.5; _blitz.material_override = stoff(Color(1, 1, 1, 0.0), 0.0, true); _glitzer = splitter(Color("fff2a8"), Vector3.ZERO, 22, 0.016); _glitzer.gravity = Vector3.ZERO; _neu()

static func _im(o: Vector2, z: float) -> Vector3: return Vector3(MX + o.x, o.y, 0.055 + z)

func _neu() -> void:
	var a: float = zufall.randf() * TAU; var b: float = a + PI + zufall.randf_range(-0.8, 0.8); weg_ = [Vector2.from_angle(a) * R * 0.93, Vector2(zufall.randf_range(-0.30, 0.30), zufall.randf_range(-0.30, 0.30)), Vector2.from_angle(b) * R * 0.93]; t = -0.35; _dauer_ = lerpf(3.1, 2.2, float(nr) / anzahl) * leicht

func ort(q: float) -> Vector2: q = clampf(q, 0.0, 1.0); return (weg_[0] as Vector2) * (1.0 - q) * (1.0 - q) + (weg_[1] as Vector2) * 2.0 * q * (1.0 - q) + (weg_[2] as Vector2) * q * q

func schritt(dt: float) -> void:
	_pause -= dt; t += dt; sucher = (zeiger * 0.62).limit_length(R * 0.92); _rahmen.position = _im(sucher, 0.03); var m: StandardMaterial3D = _blitz.material_override; m.albedo_color.a = maxf(0.0, m.albedo_color.a - dt * 2.5); var q: float = t / _dauer_; var da: bool = q >= 0.0 and q <= 1.0 and _schluss < 0.0
	_komet.visible = da; _komet.position = _im(ort(q), 0.01)
	for i in _schweif.size(): (_schweif[i] as Node3D).visible = da and q > (i + 1) * 0.018; (_schweif[i] as Node3D).position = _im(ort(q - (i + 1) * 0.018), 0.004)
	if abschluss(dt, 0.9): return
	if q > 1.0: nr += 1; _wort = "Schon weg!"; _weiter(); return
	if gedrueckt and _pause <= 0.0 and da:
		var e: float = (ort(q) - sucher).length(); var g: float = clampf(1.0 - (e - 0.060 * leicht) / 0.10, 0.0, 1.0); nr += 1; _punkte += g; _pause = 0.2; m.albedo_color.a = 0.55; klang.emit("pick", 2.0); _wort = "Gestochen scharf!" if g > 0.8 else ("Ein bisschen verwackelt" if g > 0.1 else "Nur dunkler Himmel"); _foto(g, ort(q) - sucher)
		if g > 0.6: platzen(_glitzer, _komet.position); klang.emit("anvil", 1.6)
		_weiter()

func _weiter() -> void:
	if nr >= anzahl: _schluss = 0.0; _wort = "Das Album ist voll!"
	else: _neu()

func _foto(g: float, d: Vector2) -> void:
	var n := Node3D.new(); add_child(n); n.position = Vector3(0.77 + 0.18 * (_album % 2), 0.29 - 0.135 * (_album / 2), 0.05); _album += 1; quader(Vector3(0.155, 0.115, 0.006), Color("fffaf0"), Vector3.ZERO, n); quader(Vector3(0.135, 0.095, 0.007), Color("1c2340"), Vector3(0, 0, 0.001), n)
	if g > 0.1: var o: Vector2 = (d * 0.35).limit_length(0.03); kugel(0.011, Color("fff2b0"), Vector3(o.x, o.y, 0.006), n, 1.0); var s: MeshInstance3D = quader(Vector3(0.045, 0.007, 0.003), Color("8fd8ff"), Vector3(o.x + 0.026, o.y + 0.010, 0.005), n, 0.6); s.rotation.z = 0.4
	aufploppen(n, 0.3)

func zug() -> Array:
	var q: float = t / _dauer_; var o: Vector2 = ort(q + 0.02) if q > 0.0 else ort(0.1); return [o / 0.62, q > 0.28 and _pause <= 0.0 and (ort(q) - sucher).length() < 0.04]
