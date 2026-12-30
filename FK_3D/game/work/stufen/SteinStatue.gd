extends Fassung
## Stein auf Stufe 5: Die Statue. Der Dampfbohrer hängt jetzt an einem Arm und meißelt in alle Richtungen. Im Marmorblock steckt schon ein Frettchen. Schlag die lockeren Stücke ab, bevor sie wieder festsitzen.

const SP: int = 4
const RE: int = 3
const VORLAUF: float = 1.05
var stuecke: Array = []                         # {n, ort, weg}
var dran: int = -1
var bis: float = 0.0
var _reihe: Array = []
var _ring: MeshInstance3D = null
var _marke: MeshInstance3D = null
var _meissel: Node3D = null
var _balken: MeshInstance3D = null
var _rohr: Array = []
var _dampf: CPUParticles3D = null
var _hieb: float = 0.0
var _figur: Node3D = null
var _krone: Node3D = null
var _staub: CPUParticles3D = null
var _gold: CPUParticles3D = null
var _dreh: Node3D = null

func titel() -> String: return "Eine Statue mit dem Dampfbohrer"
func felder() -> Vector2i: return Vector2i(SP, RE)
func hilfe() -> String: return "Maus oder Pfeiltasten: das leuchtende Stück wählen. [E]: abschlagen, wenn der Ring sich schließt"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 4, "t": 16.0, "v": 9.0, "s": [
	["s", "Ein Stück Marmor leuchtet auf: Dort ist der Stein locker. Der Ring darum zieht sich zusammen."],
	["m", "In alle Richtungen bewegen: Der Dampfbohrer hängt jetzt an einem Arm. Setz ihn auf dieses Stück."],
	["e", "[E] drücken, wenn der Ring grün wird: Das Stück springt ab, und das Frettchen darunter kommt zum Vorschein."]]}

func aufbauen() -> void:
	dauer = 60.0; blick(Vector3(0.0, 1.12, 1.75), Vector3(0.0, 0.62, 0.0))
	walze(0.52, 0.10, Color("d9a441"), Vector3(0, 0.05, 0)); walze(0.46, 0.10, Color("f3eee2"), Vector3(0, 0.14, 0))
	_dreh = Node3D.new(); _dreh.position.y = 0.19; add_child(_dreh)
	_figur = teil("Marmorfrettchen", _dreh); _krone = teil("Goldkrone", _dreh); _krone.visible = false
	for y in RE:
		for x in SP:
			var n: Node3D = teil("Marmorbrocken"); n.position = Vector3(_px(x), _py(y), 0.02); n.scale = Vector3(1.0, 1.0, 1.0) * zufall.randf_range(0.97, 1.05); n.rotation = Vector3(0, 0, (PI * 0.5) * zufall.randi_range(0, 3))
			stuecke.append({"n": n, "ort": n.position, "weg": false}); _reihe.append(y * SP + x)
	for i in range(_reihe.size() - 1, 0, -1):
		var j: int = zufall.randi_range(0, i); var t = _reihe[i]; _reihe[i] = _reihe[j]; _reihe[j] = t
	anzahl = menge(SP * RE, 5); bis = 1.4
	_ring = ring(0.12, 0.015, Color("ffc15e"), Vector3.ZERO); _ring.rotation.x = PI * 0.5; _ring.visible = false
	_marke = ring(0.10, 0.008, Color("fffdf2"), Vector3.ZERO); _marke.rotation.x = PI * 0.5
	_maschine(); _staub = splitter(Color("fbf7ec"), Vector3.ZERO, 26, 0.03); _gold = splitter(Color("ffc15e"), Vector3(0, 1.0, 0), 60, 0.028)
	_wort = "Welches Stück ist locker?"

## Kessel links, Schienen oben und der Bohrer an einem Schlitten
func _maschine() -> void:
	walze(0.20, 0.62, Color("b8794a"), Vector3(-1.05, 0.40, -0.10)); walze(0.21, 0.04, Color("d9b25a"), Vector3(-1.05, 0.72, -0.10)); walze(0.05, 0.40, Color("4b4f57"), Vector3(-1.05, 0.92, -0.10)); walze(0.24, 0.10, Color("4b4f57"), Vector3(-1.05, 0.05, -0.10))
	for x in [-0.72, 0.72]: quader(Vector3(0.05, 1.50, 0.05), Color("6a7480"), Vector3(x, 0.75, 0.10))
	_balken = quader(Vector3(1.50, 0.05, 0.06), Color("6a7480"), Vector3(0, 1.0, 0.10)); _meissel = Node3D.new(); add_child(_meissel)
	var k := Node3D.new(); k.rotation = Vector3(1.05, 0.0, 0.0); _meissel.add_child(k)
	walze(0.012, 0.16, Color("dfe6ea"), Vector3(0, 0.08, 0), k, 0.0, 0.022); walze(0.045, 0.15, Color("b8794a"), Vector3(0, 0.235, 0), k); walze(0.050, 0.03, Color("d9b25a"), Vector3(0, 0.32, 0), k)
	for i in 10: _rohr.append(walze(0.020, 1.0, Color("4b4f57") if i % 2 else Color("5b6068"), Vector3.ZERO))
	_dampf = splitter(Color(0.97, 0.97, 0.95), Vector3(-1.05, 1.14, -0.10), 12, 0.06); _dampf.gravity = Vector3(0, 0.7, 0)

func _px(x: int) -> float: return (x - (SP - 1) * 0.5) * 0.225
func _py(y: int) -> float: return 0.33 + 0.26 * (RE - 1 - y)
func wahl() -> int: return clampi(roundi((1.0 - zeiger.y) * 0.5 * (RE - 1)), 0, RE - 1) * SP + feld(SP)

func schritt(dt: float) -> void:
	_pause -= dt; _hieb = move_toward(_hieb, 0.0, dt * 4.5); var w: Vector3 = Vector3(_px(wahl() % SP), _py(wahl() / SP), 0.30)
	_marke.position = w; _meissel.position = _meissel.position.lerp(w + Vector3(0.0, 0.03, 0.10 - 0.13 * sin(_hieb * PI)), minf(1.0, dt * 14.0))
	_balken.position.y = _meissel.position.y + 0.34; var vor := Vector3(-1.05, 0.74, 0.0); var bis_: Vector3 = _meissel.position + Vector3(0, 0.17, 0.29)
	for i in 10:
		var p: Vector3 = Vector3(-1.05, 0.74, 0.0).bezier_interpolate(Vector3(-1.0, 1.25, 0.3), bis_ + Vector3(-0.35, 0.25, 0.25), bis_, (i + 1) / 10.0); var r: Node3D = _rohr[i]; r.position = (vor + p) * 0.5; r.basis = Basis(Quaternion(Vector3.UP, (p - vor).normalized())).scaled_local(Vector3(1, vor.distance_to(p) * 1.08, 1)); vor = p
	if _schluss >= 0.0:
		_marke.visible = false; _meissel.visible = false; _balken.position.y = lerpf(_balken.position.y, 1.5, minf(1.0, dt * 4.0))
		for r in _rohr: (r as Node3D).visible = false
		_dreh.rotation.y += dt * 2.0; _krone.position.y = lerpf(_krone.position.y, 0.80, minf(1.0, dt * 4.0)); abschluss(dt, 2.8); return
	bis -= dt
	if dran < 0:
		if bis <= VORLAUF: dran = _reihe[nr]; klang.emit("rustle", 1.6)
		else: return
	var s: Dictionary = stuecke[dran]; (s["n"] as Node3D).position = (s["ort"] as Vector3) + Vector3(zufall.randf_range(-1, 1), zufall.randf_range(-1, 1), 0) * 0.006
	_ring.position = (s["ort"] as Vector3) + Vector3(0, 0, 0.27); zeitring(_ring, bis, VORLAUF, 0.13 * leicht)
	if gedrueckt and _pause <= 0.0: _schlagen()
	elif bis < -0.30 * leicht: _wort = "Wieder festgesetzt"; _weiter(false)

func _schlagen() -> void:
	_hieb = 1.0; _pause = 0.2; _dampf.restart(); klang.emit("dig", 1.5)
	if wahl() != dran or bis > 0.45: strafe(0.35); _wort = "Da sitzt der Stein noch fest"; klang.emit("pick", 1.4); return
	_punkte += clampf(1.0 - (absf(bis) - 0.13 * leicht) / 0.30, 0.2, 1.0); klang.emit("pick", 0.85 + 0.06 * nr); _wort = "Sauber abgeschlagen!" if absf(bis) < 0.14 * leicht else "Abgeschlagen"; _weiter(true)

func _weiter(ab: bool) -> void:
	var s: Dictionary = stuecke[dran]; platzen(_staub, s["ort"] + Vector3(0, 0, 0.2)); _ring.visible = false
	if ab: _abfallen(s)
	nr += 1; dran = -1; bis = lerpf(1.75, 1.40, float(nr) / anzahl)
	if nr < anzahl: return
	for k in stuecke:
		if not k["weg"]: _abfallen(k)
	_schluss = 0.0; _krone.visible = true; _krone.position = Vector3(0, 1.5, 0); _gold.restart(); klang.emit("anvil", 1.6); klang.emit("chop", 0.6)
	_wort = "Ein Meisterwerk! Es bekommt einen Platz im Raum" if guete() >= 0.85 else "Die Statue ist fertig!"

func _abfallen(s: Dictionary) -> void:
	s["weg"] = true; var o: Vector3 = s["ort"]; wegwerfen(s["n"], Vector3(o.x * 2.6, 0.0, 0.75), 0.12, 0.45)

func zug() -> Array:
	if dran < 0: return [zeiger, false]
	return [Vector2(feld_x(dran % SP, SP), 1.0 - (dran / SP) * 2.0 / (RE - 1)), wahl() == dran and absf(bis) < 0.05]
