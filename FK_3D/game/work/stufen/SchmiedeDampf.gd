extends Fassung
## Werkzeuge ab Stufe 4: Statt Helfer und Faust schlägt der Dampfhammer. Wieder muss flach werden, was zu dick ist. Er schlägt von allein, immer weiter. Schieb das Eisen so, dass jeder Schlag eine Beule trifft.

const N: int = 6
const FELD: float = 0.15
var beulen: Array = []
var bis: float = 1.2                            # bis zum nächsten Schlag
var runde: float = 1.02
var schlaege: int = 0
var _x: float = 0.0
var _stange: Node3D = null
var _teile: Array = []
var _kopf: Node3D = null
var _fall: float = 0.0
var _funken: CPUParticles3D = null
var _dampf: CPUParticles3D = null
var _licht: MeshInstance3D = null
var _fertige: int = 0

func titel() -> String: return "Am Dampfhammer"
func hilfe() -> String: return "Maus oder Pfeiltasten: Eisen schieben. Unter dem Hammer soll bei jedem Schlag eine Beule liegen, nie eine glatte Stelle"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": false, "t": 10.0, "v": 9.0, "s": [
	["s", "Neu: Der Dampfhammer nimmt euch das Schlagen ab. Er schlägt von selbst, immer im gleichen Takt. Die Lampe zeigt, wann."],
	["m", "Nach links und rechts: Schieb das Eisen so, dass eine Beule genau unter dem Hammer liegt."],
	["s", "Hohe Beulen brauchen zwei Schläge. Glatte Stellen darf er nicht treffen."]]}

func aufbauen() -> void:
	dauer = 60.0; anzahl = menge(28, 8); blick(Vector3(0.0, 0.86, 1.35), Vector3(0.0, 0.24, 0.0)); _wort = "Eine Beule unter den Hammer"
	teil("Hammergestell"); _kopf = teil("Hammerkopf"); _funken = splitter(Color("ffc24a"), Vector3(0, 0.09, 0.05), 30, 0.015); _funken.initial_velocity_max = 2.6
	_dampf = splitter(Color(0.97, 0.97, 0.95), Vector3(0.0, 1.22, 0.1), 12, 0.06); _dampf.gravity = Vector3(0, 0.7, 0)
	_licht = kugel(0.035, Color("cf4a3e"), Vector3(0.47, 0.62, 0.12), null, 0.2)
	helfer(Vector3(-1.05, -0.50, -0.30), 0.8, "Shovel", 3310); _neue()

func _neue() -> void:
	_stange = Node3D.new(); add_child(_stange); beulen = []; _teile = []; var summe: int = 0
	for i in N:
		var b: int = zufall.randi_range(0, 2); beulen.append(b); summe += b
	while summe < 6:
		var i: int = zufall.randi_range(0, N - 1)
		if int(beulen[i]) < 2: beulen[i] += 1; summe += 1
	quader(Vector3(N * FELD + 0.1, 0.035, 0.13), Color("e0562c"), Vector3(0, 0.02, 0), _stange, 0.5)
	for i in N:
		var k: MeshInstance3D = kugel(0.066, Color("ffb347"), Vector3(_fx(i), 0.035, 0), _stange, 0.9); k.scale = Vector3(1.0, 0.02 + 0.62 * int(beulen[i]), 0.95); _teile.append(k)
	aufploppen(_stange, 0.25)

func _fx(i: int) -> float: return (i - (N - 1) * 0.5) * FELD
func unter() -> int:                                                      # Feld unter dem Hammer
	for i in N:
		if absf(_fx(i) + _x) < 0.055 * leicht: return i
	return -1

func schritt(dt: float) -> void:
	_x = lerpf(_x, -zeiger.x * N * FELD * 0.5, minf(1.0, dt * 8.0))
	if _stange != null: _stange.position.x = _x
	_fall = move_toward(_fall, 0.0, dt * 4.5); bis -= dt
	var h: float = 0.40 * minf(1.0, bis / (runde * 0.30)) if bis < runde * 0.30 else 0.40
	_kopf.position.y = minf(h, 0.40 * (1.0 - _fall)); farbe(_licht, Color("7ddc7a") if bis < runde * 0.35 else Color("cf4a3e"), 1.6 if bis < runde * 0.35 else 0.2)
	for i in _teile.size(): _teile[i].scale.y = lerpf(_teile[i].scale.y, 0.02 + 0.62 * int(beulen[i]), minf(1.0, dt * 25.0))
	if bis > 0.0: return
	bis += runde; runde = maxf(0.74, runde - 0.011); _fall = 1.0; schlaege += 1; nr += 1; var u: int = unter(); klang.emit("anvil", 0.6); _dampf.restart()
	if u < 0: _wort = "Zwischen zwei Beulen"
	elif int(beulen[u]) > 0: beulen[u] -= 1; _punkte += 1.0; platzen(_funken, Vector3(0, 0.09, 0.05)); _wort = "Platt!" if int(beulen[u]) == 0 else "Noch ein Schlag"
	else: strafe(0.7); _wort = "Dort war es schon glatt!"; klang.emit("anvil", 1.7)
	if nr >= anzahl: fertig = true; return
	if beulen.all(func(b): return int(b) == 0):
		var alt: Node3D = _stange; _fertige += 1; _wort = "Glatt wie ein Spiegel!"; wegwerfen(alt, Vector3(0.95, 0.0, -0.4), 0.35, 0.5); _neue()

func zug() -> Array:
	var b: int = -1
	for i in N:
		if int(beulen[i]) > 0 and (b < 0 or absf(_fx(i) + _x) < absf(_fx(b) + _x)): b = i
	return [Vector2(clampf(_fx(b) / (N * FELD * 0.5), -1, 1), 0) if b >= 0 else zeiger, false]
