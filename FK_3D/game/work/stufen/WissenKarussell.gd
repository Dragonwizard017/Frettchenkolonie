extends "res://game/work/stufen/WissenErhitzen.gd"
## Wissen ab Stufe 4: Dampf im Labor. Die Kolben fahren auf einem Karussell und stehen nach jedem Kristall woanders.
## Der Dampfbrenner heizt in Wellen: Die Säule steigt und fällt, und man wartet auf den richtigen Moment.

var _t_koch: float = 0.0
var _fahrt: float = 1.0                          # 0..1: das Karussell dreht gerade
var _alt: Array = [0, 1, 2, 3]
var _kessel_dampf: CPUParticles3D = null

func titel() -> String: return "Das Dampflabor"
func hilfe() -> String: return "Kolben wählen, [E]: gießen. Das Karussell stellt sie immer wieder um. Dann [E], wenn die Säule durchs grüne Feld steigt"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 5, "t": 18.0, "s": [
	["m", "Mischen und kochen wie bisher. Neu: Das Dampfkarussell fährt die Kolben immer wieder an einen anderen Platz."],
	["s", "Neu: Der Dampfbrenner heizt in Wellen. Die Säule steigt und fällt."],
	["e", "[E] drücken, wenn sie im grünen Feld steht. Verpasst? Die nächste Welle kommt."]]}

func aufbauen() -> void:
	super.aufbauen(); breit = 0.095
	var bahn := PackedVector3Array()
	for i in 29: bahn.append(Vector3(cos(i * TAU / 28.0) * 0.62, 0.004, 0.26 + sin(i * TAU / 28.0) * 0.085))
	schlauch(bahn, 0.012, Color("8f9aa3"))
	walze(0.075, 0.34, Color("c98a3f"), Vector3(-0.30, 0.17, -0.30)); walze(0.030, 0.16, Color("5b6670"), Vector3(-0.30, 0.42, -0.30)); schlauch(PackedVector3Array([Vector3(-0.23, 0.10, -0.28), Vector3(-0.17, 0.06, -0.22), Vector3(-0.10, 0.05, -0.17)]), 0.018, Color("8f9aa3"))
	_kessel_dampf = funken(Color("f2f4f5"), Vector3(-0.30, 0.52, -0.30), 14, 0.03); _kessel_dampf.gravity = Vector3(0, 0.5, 0); _kessel_dampf.emitting = true

func _gemischt(gut: bool) -> void: super._gemischt(gut); _t_koch = 0.0
func _welle(t: float) -> float: return 0.50 - 0.48 * cos(t * 2.1)
func _hitze(dt: float) -> float:
	_t_koch += dt
	return _welle(_t_koch) if _t_koch < 5.4 else 1.0

func _neu() -> void:
	super._neu(); _alt = platz.duplicate(); _fahrt = 0.0; var um: int = zufall.randi_range(1, 3); klang.emit("rustle", 1.8)
	for i in 4: platz[i] = (int(platz[i]) + um) % 4
	if zufall.randf() < 0.5: var a: int = zufall.randi_range(0, 3); var b: int = (a + 1) % 4; var h: int = platz[a]; platz[a] = platz[b]; platz[b] = h

func _stand(i: int) -> Vector3:
	var a: Vector3 = _ort(_alt[i]); var b: Vector3 = _ort(platz[i])
	return a.lerp(b, smoothstep(0.0, 1.0, _fahrt)) + Vector3(0, 0, sin(_fahrt * PI) * (0.10 if int(platz[i]) > int(_alt[i]) else -0.07))

func schritt(dt: float) -> void: _fahrt = minf(1.0, _fahrt + dt * 2.6); super.schritt(dt)
func zug() -> Array: var z: Array = super.zug(); return [z[0], z[1] and _fahrt >= 1.0]
