extends Fassung
## Holz auf Stufe 5: Der Riesenstamm auf dem Drehteller. Der Dampfhammer schlägt jetzt von selbst im Takt, du drehst ihm den leuchtenden Goldkeil unter. Innen wartet etwas.

const N: int = 8
const R: float = 0.40
const OBEN: float = 0.62
var dran: int = 0
var bis: float = 2.2                            # bis zum nächsten Schlag
var _dreh: float = 0.0
var _teller: Node3D = null
var _keile: Array = []
var _haelften: Array = []
var _hammer: Node3D = null
var _ring: MeshInstance3D = null
var _figur: Node3D = null
var _fall: float = 0.0
var _spalt: float = 0.0
var _spaene: CPUParticles3D = null
var _dampf: CPUParticles3D = null
var _konfetti: CPUParticles3D = null

func titel() -> String: return "Der Riesenstamm im Dampfspalter"
func rund() -> bool: return true
func hilfe() -> String: return "Maus oder Pfeiltasten: Teller drehen, bis der leuchtende Goldkeil vorn unter dem Dampfhammer steht. Er schlägt von selbst"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": false, "t": 12.0, "v": 1.6, "s": [
	["s", "Der Dampfhammer schlägt jetzt von selbst, immer im Takt. Der Ring zeigt, wann."],
	["m", "Dreh den Teller, bis der leuchtende Goldkeil genau vorn unter dem Hammer steht. Du kannst endlos weiterdrehen."],
	["s", "Jeder Treffer öffnet den Stamm ein Stück. Was steckt wohl darin?"]]}

func aufbauen() -> void:
	dauer = 60.0; anzahl = menge(20, 6); _wort = "Dreh den leuchtenden Keil nach vorn"; blick(Vector3(0.0, 1.72, 1.92), Vector3(0.0, 0.42, 0.0))
	_teller = Node3D.new(); add_child(_teller); teil("Drehscheibe", _teller)
	for s in 2:
		var h := Node3D.new(); _teller.add_child(h); _haelften.append(h)
		for q in [[R + 0.02, 0.07, OBEN - 0.02, "7a4a2c"], [R - 0.01, OBEN - 0.02, OBEN, "e3b67c"], [R * 0.66, OBEN - 0.02, OBEN + 0.003, "c9945c"], [R * 0.60, OBEN - 0.02, OBEN + 0.005, "e3b67c"], [R * 0.30, OBEN - 0.02, OBEN + 0.007, "c9945c"], [R * 0.24, OBEN - 0.02, OBEN + 0.009, "e3b67c"]]: _halbrund(h, q[0], q[1], q[2], Color(str(q[3])), s * PI)
	for i in N:
		var a: float = TAU * i / N; var k: Node3D = teil("Goldkeil", _teller); k.position = Vector3(sin(a) * R * 0.78, OBEN + 0.08, cos(a) * R * 0.78); k.rotation.y = a; _keile.append(k)
	for s in [-1.0, 1.0]: quader(Vector3(0.10, 1.40, 0.12), Color("4b4f57"), Vector3(0.62 * s, 0.42, R * 0.78))
	quader(Vector3(1.36, 0.12, 0.20), Color("6a7480"), Vector3(0, 1.16, R * 0.78)); walze(0.14, 0.30, Color("b8794a"), Vector3(0, 1.30, R * 0.78)); walze(0.15, 0.04, Color("d9b25a"), Vector3(0, 1.44, R * 0.78))
	_hammer = Node3D.new(); add_child(_hammer); walze(0.035, 0.50, Color("aab4bd"), Vector3(0, 0.30, 0), _hammer); walze(0.095, 0.14, Color("6a7480"), Vector3(0, 0.07, 0), _hammer)
	_ring = ring(0.12, 0.014, Color("ffc15e"), Vector3(0, OBEN + 0.10, R * 0.78)); _figur = teil("Holzfigur"); _figur.visible = false
	_spaene = splitter(Color("ddb27c"), Vector3(0, OBEN + 0.1, R * 0.78), 22, 0.028); _konfetti = splitter(Color("ffc15e"), Vector3(0, OBEN + 0.3, 0), 60, 0.03)
	_dampf = splitter(Color(0.97, 0.97, 0.95), Vector3(0.2, 1.42, R * 0.78), 14, 0.06); _dampf.gravity = Vector3(0, 0.7, 0)
	helfer(Vector3(-1.28, -0.28, -0.45), 0.9, "Shovel", 77); dran = 2; _leuchten()

## Halber Zylinder, damit der Stamm am Ende aufklappen kann
func _halbrund(eltern: Node3D, r: float, unten: float, oben: float, c: Color, dreh: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var k: int = 18; var p: Array = []
	for i in k + 1: var a: float = dreh + PI * i / k; p.append(Vector3(cos(a) * r, 0, sin(a) * r))
	for i in k:
		var a: Vector3 = p[i]; var b: Vector3 = p[i + 1]; var u := Vector3.UP * unten; var o := Vector3.UP * oben
		st.set_normal(Vector3.UP)
		for v in [o, a + o, b + o]: st.add_vertex(v)
		st.set_normal((a + b).normalized())
		for v in [a + u, b + u, b + o, a + u, b + o, a + o]: st.add_vertex(v)
	st.set_normal(-(p[k / 2] as Vector3).normalized())
	for v in [p[0] + Vector3.UP * unten, p[k] + Vector3.UP * oben, p[k] + Vector3.UP * unten, p[0] + Vector3.UP * unten, p[0] + Vector3.UP * oben, p[k] + Vector3.UP * oben]: st.add_vertex(v)
	var m: StandardMaterial3D = stoff(c); m.cull_mode = BaseMaterial3D.CULL_DISABLED; form(st.commit(), m, Vector3.ZERO, eltern)

func takt() -> float: return lerpf(1.55, 1.12, float(nr) / anzahl)
func rest() -> float: return wrapf(-TAU * dran / N - _dreh, -PI, PI)

func _leuchten() -> void:
	for i in N: (_keile[i] as Node3D).scale = Vector3.ONE * (1.5 if i == dran else 0.9)

func schritt(dt: float) -> void:
	_dreh = lerpf(_dreh, drehsumme, minf(1.0, dt * 8.0)); _teller.rotation.y = _dreh
	_spalt = lerpf(_spalt, 0.42 if _schluss >= 0.0 else 0.07 * nr / anzahl, minf(1.0, dt * 4.0)); _fall = move_toward(_fall, 0.0, dt * 3.4)
	for i in 2: (_haelften[i] as Node3D).position.z = _spalt * (1.0 if i == 0 else -1.0)
	_hammer.position = Vector3(0, OBEN + 0.38 - 0.26 * sin(minf(1.0, _fall) * PI * 0.5), R * 0.78)
	if _schluss >= 0.0: _ring.visible = false; _figur.rotation.y += dt * 2.2; _figur.position.y = lerpf(_figur.position.y, OBEN + 0.10, minf(1.0, dt * 2.5)); abschluss(dt, 2.6); return
	bis -= dt; var e: float = absf(rest()); (_keile[dran] as Node3D).scale = Vector3.ONE * (1.45 + 0.12 * sin(zeit * 9.0))
	_ring.scale = Vector3.ONE * (0.9 + 1.5 * clampf(bis / takt(), 0.0, 1.0)); farbe(_ring, Color("7ddc7a") if e < 0.12 * leicht else Color("ffc15e"))
	if bis > 0.0: return
	bis += takt(); _fall = 1.0; nr += 1; _dampf.restart(); var q: float = clampf(1.0 - (e - 0.12 * leicht) / 0.22, 0.0, 1.0); _punkte += q
	if q > 0.0: _spaene.restart(); klang.emit("anvil", 0.9 + 0.03 * nr); klang.emit("chop", 0.8); _wort = "Volltreffer!" if q > 0.85 else "Getroffen"; (_keile[dran] as Node3D).position.y = maxf(OBEN + 0.02, (_keile[dran] as Node3D).position.y - 0.02)
	else: klang.emit("hammer", 0.7); _wort = "Der Keil war noch nicht da"
	dran = (dran + zufall.randi_range(1, 3) * (1 if zufall.randf() < 0.5 else -1) + N) % N; _leuchten()
	if nr >= anzahl: _oeffnen()

func _oeffnen() -> void:
	_schluss = 0.0; _figur.visible = true; _figur.position = Vector3(0, 0.15, 0); _konfetti.restart(); klang.emit("chop", 0.6); klang.emit("anvil", 1.6)
	_wort = "Ein Holzfrettchen steckte darin! Es kommt auf den Sockel" if guete() >= 0.85 else "Der Stamm ist offen!"
	for k in _keile: (k as Node3D).visible = false

func zug() -> Array: return [dreh_ziel(rest() + _dreh - drehsumme), false]
