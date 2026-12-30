extends Fassung
## Theater auf Stufe 5: Schattenspiel. Dreh die Figur, bis ihr Schatten genau in den hellen Umriss auf der Leinwand passt.

const FIGUREN: Array = [["Blechente", 2.7, -0.40], ["Kuechenlok", 2.0, -0.30], ["Holzaxt", 1.5, 0.0], ["Dampfmaulwurf", 3.6, 0.0], ["Elster", 3.2, 0.0], ["Giesskanne", 2.0, -0.32]]
const MY: float = 1.10
const Z: float = -0.10
var soll: Vector2 = Vector2.ZERO
var _fig: int = -1
var _umriss: Node3D = null
var _schatten: Node3D = null
var _echt: Node3D = null
var _blende: Node3D = null
var _papier: CPUParticles3D = null

func _init() -> void: blickpunkt = Vector3(0.0, 0.85, -0.1)

func titel() -> String: return "Schattenspiel"
func hilfe() -> String: return "Links und rechts: Figur drehen. Hoch und runter: neigen. [E], wenn der Schatten in den hellen Umriss passt"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 2, "t": 14.0, "s": [
	["s", "Auf der Leinwand ist ein heller Umriss. Dort soll der Schatten hinein."],
	["m", "Links und rechts dreht die Figur, hoch und runter neigt sie."],
	["e", "Passt der Schatten genau? Dann [E]!"]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(8, 2); _wort = "Licht an!"; blick(Vector3(0.0, 1.62, 3.45), Vector3(0.0, 0.95, -0.1))
	quader(Vector3(2.60, 1.62, 0.05), Color("7a3a34"), Vector3(0, MY, Z - 0.06)); quader(Vector3(2.44, 1.46, 0.05), Color("d9b27a"), Vector3(0, MY, Z - 0.05))
	for q in [-1.0, 1.0]: quader(Vector3(0.10, 0.4, 0.10), Color("7a3a34"), Vector3(q * 1.0, 0.18, Z - 0.05))
	_papier = splitter(Color("ffd76a"), Vector3.ZERO, 40, 0.035); _neu()

func _riss(c: Color, z: float) -> Node3D:
	var platt := Node3D.new(); add_child(platt); platt.position = Vector3(0, MY, z); platt.scale = Vector3(1, 1, 0.004); var dreh := Node3D.new(); platt.add_child(dreh); var n: Node3D = teil(FIGUREN[_fig][0], dreh); n.scale = Vector3.ONE * float(FIGUREN[_fig][1]); n.position.y = float(FIGUREN[_fig][2]); var m: StandardMaterial3D = stoff(c); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in n.find_children("*", "MeshInstance3D", true, false): (k as MeshInstance3D).material_override = m
	if n is MeshInstance3D: (n as MeshInstance3D).material_override = m
	return platt

static func lage(p: Vector2) -> Basis: return Basis(Vector3.BACK, p.y * 1.1) * Basis(Vector3.UP, (p.x + 1.0) * 0.5 * PI)

func _neu() -> void:
	for n in [_umriss, _schatten, _echt]:
		if n != null: (n as Node).queue_free()
	_fig = (_fig + zufall.randi_range(1, FIGUREN.size() - 1)) % FIGUREN.size(); var alt: Vector2 = soll
	for i in 30:
		soll = Vector2(zufall.randf_range(-0.85, 0.85), zufall.randf_range(-0.85, 0.85))
		if (soll - alt).length() > 0.8: break
	_umriss = _riss(Color("fff6da"), Z - 0.015); (_umriss.get_child(0) as Node3D).basis = lage(soll); _schatten = _riss(Color(0.20, 0.13, 0.16), Z - 0.005)
	_echt = Node3D.new(); add_child(_echt); _echt.position = Vector3(-1.05, 0.42, 0.75); var e: Node3D = teil(FIGUREN[_fig][0], _echt); e.scale = Vector3.ONE * float(FIGUREN[_fig][1]) * 0.42; e.position.y = float(FIGUREN[_fig][2]) * 0.42

func schritt(dt: float) -> void:
	_pause -= dt; (_schatten.get_child(0) as Node3D).basis = lage(zeiger); _echt.basis = lage(zeiger)
	if abschluss(dt, 1.0): return
	if gedrueckt and _pause <= 0.0:
		var e: float = maxf(absf(zeiger.x - soll.x), absf(zeiger.y - soll.y)); var q: float = clampf(1.0 - (e - 0.11 * leicht) / 0.22, 0.0, 1.0); nr += 1; _punkte += q; _pause = 0.5; _wort = "Bravo! Wie angegossen" if q > 0.85 else ("Beinahe" if q > 0.3 else "Das passt noch nicht"); klang.emit("anvil" if q > 0.5 else "dook", 1.3 if q > 0.5 else 0.8)
		if q > 0.6: platzen(_papier, Vector3(0, 1.7, 0.2))
		if nr >= anzahl: _schluss = 0.0; _wort = "Applaus, Applaus!"
		else: _neu()

func zug() -> Array: return [soll, _pause <= 0.0 and (zeiger - soll).length() < 0.04]
