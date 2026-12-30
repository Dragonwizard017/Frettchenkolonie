extends Fassung
## Kohle ab Stufe 5: Die wilde Lorenfahrt. Drei Gleise, ein mutiger Fahrer. Kohle einsammeln, Felsen ausweichen, unter Balken ducken.

const GLEIS: float = 0.40
const HINTEN: float = -1.10
const VORN: float = 0.52
const BODEN: float = 0.52
var reihen: Array = []                           # {"z", "art": 0 Gleise / 1 Balken, "gut", "fels", "teile", "weg"}
var spur: float = 0.0
var geduckt: float = 0.0
var _kommt: int = 0
var _strecke: float = 0.0
var _wackel: float = 0.0
var _laut: float = 0.0
var _wagen: Node3D = null
var _fahrer: Node3D = null
var _schwellen: Array = []
var _glanz: CPUParticles3D = null
var _krach: CPUParticles3D = null

func _init() -> void: blickpunkt = Vector3(0.0, 0.62, 0.0)

func felder() -> Vector2i: return Vector2i(3, 0)
func titel() -> String: return "Die wilde Lorenfahrt"
func hilfe() -> String: return "Maus oder Pfeiltasten: Gleis wechseln. Kohle einsammeln, Felsen ausweichen. [E]: ducken, wenn ein Balken kommt"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 1, "t": 14.0, "s": [
	["m", "Links und rechts wechselt die Lore das Gleis."],
	["s", "Kohle und Diamanten einsammeln, um die Felsen herumfahren."],
	["e", "Kommt ein niedriger Balken, mit [E] schnell ducken!"]]}

func tempo_jetzt() -> float: return lerpf(0.85, 1.25, clampf(float(nr) / anzahl, 0.0, 1.0)) / leicht

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(26, 6); _wort = "Festhalten!"; blick(Vector3(0.0, 1.34, 1.72), Vector3(0.0, 0.64, 0.02)); zeiger = Vector2.ZERO
	quader(Vector3(1.42, 0.10, 1.95), Color("5b4a42"), Vector3(0, BODEN - 0.05, -0.18)); quader(Vector3(1.42, 0.42, 0.06), Color("8a5a38"), Vector3(0, BODEN - 0.31, 0.76))
	quader(Vector3(1.42, 0.78, 0.03), Color("171213"), Vector3(0, BODEN + 0.39, HINTEN - 0.02))
	for q in [-1.0, 1.0]: quader(Vector3(0.10, 0.80, 0.12), Color("9c6a42"), Vector3(q * 0.74, BODEN + 0.40, HINTEN + 0.02))
	quader(Vector3(1.62, 0.11, 0.13), Color("9c6a42"), Vector3(0, BODEN + 0.82, HINTEN + 0.02))
	for g in 3:
		for q in [-0.075, 0.075]: quader(Vector3(0.014, 0.022, 1.92), Color("aab2b8"), Vector3((g - 1) * GLEIS + q, BODEN + 0.022, -0.17))
		for i in 12: var s: MeshInstance3D = quader(Vector3(0.24, 0.014, 0.045), Color("8a5a38"), Vector3((g - 1) * GLEIS, BODEN + 0.006, 0)); _schwellen.append([s, i / 12.0])
	_wagen = Node3D.new(); add_child(_wagen); var l: Node3D = teil("Lore3", _wagen); l.scale = Vector3.ONE * 0.36; l.rotation.y = PI * 0.5
	_fahrer = teil("Lorenfahrer", _wagen); _fahrer.position = Vector3(0, 0.10, 0.0); _fahrer.rotation.y = PI
	_glanz = splitter(Color("ffe08a"), Vector3.ZERO, 14, 0.020); _krach = splitter(Color("8d857c"), Vector3.ZERO, 26, 0.030); _strecke = 0.55

func schritt(dt: float) -> void:
	var t: float = tempo_jetzt(); var g: int = feld(3); spur = lerpf(spur, (g - 1) * GLEIS, minf(1.0, dt * 13.0)); _wackel = maxf(0.0, _wackel - dt * 2.5); geduckt = maxf(0.0, geduckt - dt); _laut -= dt; _pause -= dt
	_wagen.position = Vector3(spur, BODEN + 0.03 + 0.005 * absf(sin(zeit * 22.0)), VORN); _wagen.rotation = Vector3(0, 0, ((g - 1) * GLEIS - spur) * -0.7 + 0.25 * _wackel * sin(zeit * 40.0))
	_fahrer.scale = _fahrer.scale.lerp(Vector3(1.1, 0.42, 1.1) if geduckt > 0.0 else Vector3.ONE, minf(1.0, dt * 18.0))
	for s in _schwellen:
		s[1] = fposmod(float(s[1]) + t * dt / 1.86, 1.0); (s[0] as Node3D).position.z = HINTEN + 0.02 + float(s[1]) * 1.86
	if _laut <= 0.0: _laut = 0.26; klang.emit("rustle", 1.6)
	if abschluss(dt, 0.9): return
	if gedrueckt and _pause <= 0.0: geduckt = 0.50 * leicht; _pause = 0.62; klang.emit("dook", 1.5)
	_strecke -= t * dt
	if _kommt < anzahl and _strecke <= 0.0: _strecke = 0.90; _neu()
	for r in reihen.duplicate():
		r["z"] = float(r["z"]) + t * dt
		for n in r["teile"]: (n as Node3D).position.z = float(r["z"])
		if not r["weg"] and float(r["z"]) >= VORN - 0.05: r["weg"] = true; _begegnen(r, g)
		if float(r["z"]) > 0.92: reihen.erase(r); _wegraeumen(r)
	if nr >= anzahl and _schluss < 0.0: _schluss = 0.0; _wort = "Heil angekommen, was für eine Fahrt!"; klang.emit("anvil", 1.4)

func _wegraeumen(r: Dictionary) -> void:
	for n in r["teile"]: (n as Node).queue_free()

func _neu() -> void:
	_kommt += 1; var r: Dictionary = {"z": HINTEN, "art": 1 if _kommt % 5 == 4 else 0, "gut": zufall.randi_range(0, 2), "fels": -1, "teile": [], "weg": false}
	if int(r["art"]) == 1:
		var b := Node3D.new(); add_child(b); quader(Vector3(1.40, 0.09, 0.09), Color("d9a441"), Vector3(0, 0.34, 0), b)
		for i in 5: quader(Vector3(0.10, 0.092, 0.094), Color("3a3230"), Vector3((i - 2) * 0.28, 0.34, 0), b)
		for q in [-1.0, 1.0]: quader(Vector3(0.06, 0.38, 0.06), Color("8a5a38"), Vector3(q * 0.67, 0.19, 0), b)
		b.position = Vector3(0, BODEN, HINTEN); r["teile"].append(b)
	else:
		var gut: Node3D = teil("Rohdiamant" if _kommt % 7 == 0 or _kommt == anzahl else "Kohlebrocken"); gut.scale = Vector3.ONE * 1.05; gut.position = Vector3((int(r["gut"]) - 1) * GLEIS, BODEN + 0.13, HINTEN); r["teile"].append(gut)
		r["fels"] = (int(r["gut"]) + zufall.randi_range(1, 2)) % 3; var f: Node3D = teil("Fels_%d" % zufall.randi_range(1, 3)); f.scale = Vector3.ONE * 0.85; f.position = Vector3((int(r["fels"]) - 1) * GLEIS, BODEN + 0.10, HINTEN); r["teile"].append(f)
	reihen.append(r)

func _begegnen(r: Dictionary, g: int) -> void:
	nr += 1; var o := Vector3((g - 1) * GLEIS, BODEN + 0.16, VORN)
	if int(r["art"]) == 1:
		if geduckt > 0.0: _punkte += 1.0; _wort = "Drunter durch!"; klang.emit("wind", 1.7)
		else: strafe(0.4); _wackel = 1.0; _wort = "Autsch, der Balken!"; klang.emit("hammer", 0.8); platzen(_krach, o + Vector3(0, 0.15, 0))
	elif g == int(r["gut"]):
		_punkte += 1.0; _wort = "Eingesammelt!"; klang.emit("anvil", 1.5 + 0.03 * (nr % 6)); platzen(_glanz, o); var n: Node3D = r["teile"].pop_front(); wegwerfen(n, o + Vector3(0, -0.05, 0), 0.12, 0.18)
	elif g == int(r["fels"]): strafe(0.6); _wackel = 1.0; _wort = "Rumms, ein Felsen!"; klang.emit("hammer", 0.7); platzen(_krach, o); (r["teile"][1] as Node3D).visible = false
	else: _wort = "Vorbeigefahren"

func zug() -> Array:
	for r in reihen:
		if r["weg"]: continue
		var bis: float = (VORN - 0.05 - float(r["z"])) / tempo_jetzt()
		if int(r["art"]) == 1: return [zeiger, bis < 0.22 and geduckt <= 0.0]
		return [Vector2(feld_x(int(r["gut"]), 3), 0), false]
	return [zeiger, false]
