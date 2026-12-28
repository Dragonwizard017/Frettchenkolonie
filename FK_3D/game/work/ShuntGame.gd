extends WorkGame
## Bahnhof und Depot: Rangieren. Die Wagen rollen vom Ablaufberg, die Weiche bringt jeden in den Schuppen seiner Farbe.

const GLEIS: Array = [-0.30, 0.0, 0.30]         # wie gleisplatte() in tools/gen_innen_abschluss.py: rot, blau, gelb
const WEICHE: float = -0.27
const ZIEL: float = 0.72
const START: float = -1.02
const Y: float = 0.023
var anzahl: int = 18
var richtig: int = 0
var gezaehlt: int = 0
var geschickt: int = 0
var wahl: int = 1
var wagen: Array = []                           # {"x", "f": Farbe, "g": Gleis oder -1, "n", "v"}
var _bis: float = 0.4
var _letzte: int = -1
var _hebel: Node3D = null
var _zunge: Array = []
var _licht: MeshInstance3D = null
var _rauch: CPUParticles3D = null
var _wort: String = "Rot, Blau, Gelb: jeder in seinen Schuppen"

func _init() -> void: blickpunkt = Vector3(0.05, 0.02, 0.0)

func felder() -> Vector2i: return Vector2i(0, 3)
func hilfe() -> String: return "Maus auf und ab oder Pfeiltasten: Weiche stellen, bevor der Wagen sie erreicht. Die Farbe zeigt den Schuppen"
func meldung() -> String: return "%s   %d richtig" % [_wort, richtig]
func verlauf() -> float: return maxf(zeit / dauer, float(gezaehlt) / anzahl)
func guete() -> float: return clampf((float(richtig) / anzahl - 0.30) / 0.64, 0.0, 1.0)
## Farbe des Wagens, der als Nächster über die Weiche rollt, -1 = keiner
func naechster() -> int:
	for w in wagen:
		if int(w["g"]) < 0: return int(w["f"])
	return -1

func aufbauen() -> void:
	dauer = 36.0; anzahl = maxi(7, roundi(18.0 * kurz)); teil("Gleisplatte")
	_hebel = teil("Weichenhebel"); _hebel.position = Vector3(-0.27, 0.0, 0.40)
	var k := BoxMesh.new(); k.size = Vector3(0.20, 0.008, 0.026)
	for i in 5: _zunge.append(form(k, stoff(Color("ffd76a"), 0.8), Vector3.ZERO))
	var l := SphereMesh.new(); l.radius = 0.035; l.height = 0.07; _licht = form(l, stoff(Color("ffd76a"), 1.4), Vector3.ZERO)
	_rauch = funken(Color("f4efe6"), Vector3.ZERO, 14, 0.025); _rauch.one_shot = true; _rauch.explosiveness = 0.9; _rauch.gravity = Vector3(0, 0.3, 0)

## Mitte des Gleises g an der Stelle x
static func gleis_z(g: int, x: float) -> float:
	var z: float = GLEIS[g]; var p: Array = [Vector2(-0.25, 0.0), Vector2(-0.05, z * 0.35), Vector2(0.15, z * 0.80), Vector2(0.32, z)]
	if x <= p[0].x: return 0.0
	for i in 3:
		if x < p[i + 1].x: return lerpf(p[i].y, p[i + 1].y, (x - p[i].x) / (p[i + 1].x - p[i].x))
	return z

func schritt(dt: float) -> void:
	wahl = clampi(roundi((1.0 - zeiger.y) * 1.0), 0, 2)
	_hebel.rotation.x = lerpf(_hebel.rotation.x, (wahl - 1) * 0.6, minf(1.0, dt * 16.0)); _licht.position = Vector3(0.86, 0.36, GLEIS[wahl])
	for i in 5:                                                          # leuchtende Spur auf dem gestellten Gleis
		var x0: float = -0.25 + 0.19 * i; var a := Vector3(x0, 0.026, gleis_z(wahl, x0)); var b := Vector3(x0 + 0.19, 0.026, gleis_z(wahl, x0 + 0.19)); var z: MeshInstance3D = _zunge[i]
		z.position = (a + b) * 0.5; z.rotation.y = -atan2(b.z - a.z, b.x - a.x); z.scale.x = a.distance_to(b) / 0.20
	_bis -= dt
	if _bis <= 0.0 and geschickt < anzahl: _neuer()
	for w in wagen.duplicate():
		w["x"] = float(w["x"]) + float(w["v"]) * dt; var x: float = w["x"]
		if int(w["g"]) < 0 and x >= WEICHE: w["g"] = wahl; klang.emit("pick", 1.5)
		var g: int = maxi(0, int(w["g"])); var n: Node3D = w["n"]; var z: float = gleis_z(g, x) if int(w["g"]) >= 0 else 0.0
		n.position = Vector3(x, Y, z); n.rotation.y = -atan2(gleis_z(g, x + 0.04) - gleis_z(g, x - 0.04), 0.08) if int(w["g"]) >= 0 else 0.0
		if x >= ZIEL: _angekommen(w)
	if gezaehlt >= anzahl: fertig = true

func _neuer() -> void:
	var f: int = zufall.randi_range(0, 2)
	if f == _letzte and zufall.randf() < 0.6: f = (f + zufall.randi_range(1, 2)) % 3
	_letzte = f; var q: float = float(geschickt) / anzahl; geschickt += 1
	var v: float = lerpf(0.42, 0.66, q); _bis = lerpf(2.0, 1.25, q) * lerpf(1.0, leicht, 0.4)
	var n: Node3D = teil("Waggon_%d" % f); n.position = Vector3(START, Y, 0); wagen.append({"x": START, "f": f, "g": -1, "n": n, "v": v}); klang.emit("rustle", 1.0)

func _angekommen(w: Dictionary) -> void:
	wagen.erase(w); gezaehlt += 1; var n: Node3D = w["n"]
	if int(w["g"]) == int(w["f"]):
		richtig += 1; _wort = "Gut rangiert"; klang.emit("anvil", 1.3 + 0.15 * int(w["f"]))
		create_tween().tween_property(n, "position:x", 0.95, 0.35); create_tween().tween_callback(n.queue_free).set_delay(0.36); return
	_wort = "Falscher Schuppen"; klang.emit("pick", 0.5); _rauch.position = n.position + Vector3(0, 0.1, 0); _rauch.restart()
	werfen(n, n.position + Vector3(-0.10, 0.0, 0.75), 0.25, 0.5, n.queue_free)
