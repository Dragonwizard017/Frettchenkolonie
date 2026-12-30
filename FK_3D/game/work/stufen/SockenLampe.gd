extends Fassung
## Wohnhaus ab Stufe 5: Mit der Taschenlampe auf dem Dachboden. Im Dunkeln liegt allerlei herum. Finde, was links auf dem Zettel zu sehen ist.

const DINGE: Array = [["Apfel", 1.0, 0.0], ["Karotte", 0.85, 0.0], ["Blechente", 0.55, -0.07], ["Rakete", 0.55, -0.08], ["Glocke", 0.42, 0.07], ["Kohlesack", 0.80, -0.06], ["Holzaxt", 0.42, 0.0], ["Birne", 1.0, 0.0], ["Frosch", 0.95, -0.03], ["Blechdose", 0.95, -0.05], ["Rohdiamant", 0.75, 0.0], ["Eimer", 0.42, 0.0]]
const X: float = 0.62
const Y: float = 0.36
const MX: float = 0.16
const MY: float = 0.50
const LICHT: float = 0.235
var liegt: Array = []                            # {"n", "art", "ort", "da"}
var ziel: int = 0
var folge: Array = []
var ort: Vector2 = Vector2.ZERO
var _schein: MeshInstance3D = null
var _rand: MeshInstance3D = null
var _zettel: Node3D = null
var _glanz: CPUParticles3D = null

func _init() -> void: blickpunkt = Vector3(0.0, 0.45, 0.0)

func titel() -> String: return "Dachboden im Dunkeln"
func hilfe() -> String: return "Maus oder Pfeiltasten: Taschenlampe bewegen. Such, was auf dem Zettel zu sehen ist, und nimm es mit [E]"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 2, "t": 14.0, "s": [
	["s", "Auf dem Zettel links siehst du, was gesucht wird."],
	["m", "Mit der Taschenlampe den dunklen Dachboden absuchen."],
	["e", "Gefunden? Lampe genau darauf halten und [E]."]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(8, 2); _wort = "Hier irgendwo ..."; blick(Vector3(0.0, 0.74, 1.62), Vector3(0.0, 0.48, 0.0))
	quader(Vector3(X * 2 + 0.24, Y * 2 + 0.24, 0.03), Color("7a5236"), Vector3(MX, MY, -0.10)); quader(Vector3(X * 2 + 0.16, Y * 2 + 0.16, 0.03), Color("17141f"), Vector3(MX, MY, -0.09))
	quader(Vector3(0.30, 0.38, 0.02), Color("f1e6cb"), Vector3(-0.78, 0.55, -0.02)); quader(Vector3(0.05, 0.05, 0.03), Color("d8574a"), Vector3(-0.78, 0.73, -0.01))
	_schein = form(QuadMesh.new(), stoff(Color("5a4a3c")), Vector3.ZERO); var c := CylinderMesh.new(); c.top_radius = LICHT; c.bottom_radius = LICHT; c.height = 0.004; c.radial_segments = 40; _schein.mesh = c; _schein.rotation.x = PI * 0.5
	_rand = ring(LICHT, 0.010, Color("ffe9a8"), Vector3.ZERO); _rand.rotation.x = PI * 0.5; _glanz = splitter(Color("ffe08a"), Vector3.ZERO, 20, 0.02); var orte: Array = []
	for x in 5:
		for y in 3: orte.append(Vector2((x - 2) * 0.275 + zufall.randf_range(-0.04, 0.04), (y - 1) * 0.27 + zufall.randf_range(-0.03, 0.03)))
	for i in DINGE.size():
		var o: Vector2 = orte.pop_at(zufall.randi_range(0, orte.size() - 1)); var n: Node3D = _ding(i, Vector3(MX + o.x, MY + o.y, 0.0)); n.rotation.z = zufall.randf_range(-0.5, 0.5); liegt.append({"n": n, "ort": o, "da": true}); folge.append(i)
	for i in range(folge.size() - 1, 0, -1): var j: int = zufall.randi_range(0, i); var h: int = folge[i]; folge[i] = folge[j]; folge[j] = h
	_zeigen()

func _ding(i: int, o: Vector3) -> Node3D: var n := Node3D.new(); add_child(n); n.position = o; var t: Node3D = teil(DINGE[i][0], n); t.scale = Vector3.ONE * float(DINGE[i][1]); t.position.y = float(DINGE[i][2]); return n

func _zeigen() -> void:
	if _zettel != null: _zettel.queue_free()
	ziel = folge[nr]; _zettel = _ding(ziel, Vector3(-0.78, 0.54, 0.06)); _zettel.scale = Vector3.ONE * 1.35; aufploppen(_zettel, 0.2)

func schritt(dt: float) -> void:
	_pause -= dt; ort = ort.lerp(Vector2(zeiger.x * X, zeiger.y * Y), minf(1.0, dt * 14.0)); _schein.position = Vector3(MX + ort.x, MY + ort.y, -0.071); _rand.position = _schein.position + Vector3(0, 0, 0.01)
	for l in liegt: (l["n"] as Node3D).visible = l["da"] and ((l["ort"] as Vector2) - ort).length() < LICHT - 0.02
	if abschluss(dt, 0.9): return
	if gedrueckt and _pause <= 0.0:
		_pause = 0.25; var best: int = -1; var w: float = 0.12 * leicht
		for i in liegt.size():
			var d: float = ((liegt[i]["ort"] as Vector2) - ort).length()
			if liegt[i]["da"] and d < w: w = d; best = i
		if best == ziel: nr += 1; _punkte += 1.0; _wort = "Gefunden!"; klang.emit("anvil", 1.3 + 0.05 * nr); platzen(_glanz, (liegt[best]["n"] as Node3D).position + Vector3(0, 0, 0.1)); liegt[best]["da"] = false; _fertig()
		else: strafe(0.2); _wort = "Das ist es nicht" if best >= 0 else "Da liegt nichts"; klang.emit("rustle", 0.8)

func _fertig() -> void:
	if nr >= anzahl: _schluss = 0.0; _wort = "Und da ist auch die letzte Socke!"
	else: _zeigen()

func zug() -> Array: var o: Vector2 = liegt[ziel]["ort"]; return [Vector2(o.x / X, o.y / Y), _pause <= 0.0 and liegt[ziel]["da"] and (o - ort).length() < 0.05]
