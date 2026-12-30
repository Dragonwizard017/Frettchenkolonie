extends Fassung
## Wohnhaus ab Stufe 3: Sockensalat. Welche Socke auf der Leine ist die Zwillingssocke? Farbe, Streifen und Anzahl müssen stimmen.

const N: int = 5
const GRUND: Array = ["d8574a", "4c8fd0", "58a45c", "e0a93a", "9a6cc0"]
const STREIF: Array = ["fff4dc", "3a2e33", "f5cf4a"]
var leine: Array = []                            # Muster [Farbe, Streifenfarbe, Anzahl]
var ziel: int = 0
var wahl: int = 2
var _teile: Array = []
var _muster: Node3D = null
var _marke: MeshInstance3D = null
var _glanz: CPUParticles3D = null

func _init() -> void: blickpunkt = Vector3(0.0, 0.32, 0.0)

func felder() -> Vector2i: return Vector2i(N, 0)
func titel() -> String: return "Sockensalat"
func hilfe() -> String: return "Maus oder Pfeiltasten: Socke auf der Leine wählen, [E]: nehmen. Sie muss genau so aussehen wie die auf dem Tisch"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 12.0, "s": [
	["s", "Auf dem Tisch liegt eine einzelne Socke. Merk dir Farbe und Streifen."],
	["m", "Links und rechts: die Zwillingssocke auf der Leine suchen."],
	["e", "[E] nimmt sie ab."]]}

func aufbauen() -> void:
	dauer = 38.0; anzahl = menge(12, 4); _wort = "Wo ist der Zwilling?"; blick(Vector3(0.0, 0.78, 1.62), Vector3(0.0, 0.36, 0.0))
	for q in [-1.0, 1.0]: walze(0.022, 0.86, Color("9c6a42"), Vector3(q * 0.80, 0.43, -0.12))
	var p := PackedVector3Array()
	for i in 21: var x: float = -0.80 + i * 0.08; p.append(Vector3(x, 0.80 - 0.05 * cos(x * PI * 0.62), -0.12))
	schlauch(p, 0.006, Color("e9dcc0")); _marke = ring(0.155, 0.012, Color("ffc15e"), Vector3.ZERO); _marke.rotation.x = PI * 0.5; _glanz = splitter(Color("ffe08a"), Vector3.ZERO, 18, 0.02); walze(0.21, 0.02, Color("f4ead6"), Vector3(0, 0.012, 0.26)); _neu()

func _socke(m: Array, ort: Vector3) -> Node3D:
	var n: Node3D = teil("Strumpf"); n.position = ort; var g: StandardMaterial3D = stoff(Color(GRUND[m[0]]))
	for k in n.find_children("*", "MeshInstance3D", true, false): (k as MeshInstance3D).material_override = g
	if n is MeshInstance3D: (n as MeshInstance3D).material_override = g
	for i in int(m[2]): quader(Vector3(0.118, 0.022, 0.066), Color(STREIF[m[1]]), Vector3(0, -0.055 - i * 0.045, 0), n)
	return n

func _neu() -> void:
	for n in _teile: (n as Node).queue_free()
	if _muster != null: _muster.queue_free()
	_teile = []; leine = []; ziel = zufall.randi_range(0, N - 1); var z: Array = [zufall.randi_range(0, 4), zufall.randi_range(0, 2), zufall.randi_range(1, 3)]
	while leine.size() < N:
		if leine.size() == ziel: leine.append(z); continue
		var m: Array = z.duplicate(); var art: int = zufall.randi_range(0, 2)
		if art == 0: m[0] = (int(z[0]) + zufall.randi_range(1, 4)) % 5
		elif art == 1: m[1] = (int(z[1]) + zufall.randi_range(1, 2)) % 3
		else: m[2] = int(z[2]) % 3 + 1
		if nr < 3 and art != 0: m[0] = (int(z[0]) + zufall.randi_range(1, 4)) % 5
		if not m in leine and m != z: leine.append(m)
	for i in N: var n: Node3D = _socke(leine[i], _ort(i)); n.rotation.z = 0.06 * (i % 3 - 1); _teile.append(n)
	_muster = _socke(z, Vector3(0.0, 0.06, 0.16)); _muster.rotation.x = -PI * 0.38; aufploppen(_muster, 0.2)

static func _ort(i: int) -> Vector3: var x: float = (i - 2) * 0.31; return Vector3(x, 0.79 - 0.05 * cos(x * PI * 0.62), -0.115)

func schritt(dt: float) -> void:
	_pause -= dt; wahl = feld(N); _marke.position = _ort(wahl) + Vector3(0.02, -0.12, 0.05)
	for i in _teile.size(): (_teile[i] as Node3D).rotation.x = 0.07 * sin(zeit * 2.0 + i)
	if abschluss(dt, 0.8): return
	if leine.is_empty():
		if _pause <= 0.0: _neu()
		return
	if gedrueckt and _pause <= 0.0:
		nr += 1; _pause = 0.42; klang.emit("rustle", 1.6)
		if wahl == ziel: _punkte += 1.0; _wort = "Zwillinge!"; klang.emit("anvil", 1.4); platzen(_glanz, _ort(wahl) + Vector3(0, -0.1, 0.1)); bewegung().tween_property(_teile[wahl], "position", Vector3(0.12, 0.08, 0.2), 0.3)
		else: strafe(0.15); _wort = "Fast, aber nicht gleich"; klang.emit("dook", 0.9); huepfer(_teile[ziel], 1.3, 0.35)
		leine = []
		if nr >= anzahl: _schluss = 0.0; _wort = "Alle Socken sind wieder zu zweit!"

func zug() -> Array: return [Vector2(feld_x(ziel, N), 0), not leine.is_empty() and wahl == ziel and _pause <= 0.0]
