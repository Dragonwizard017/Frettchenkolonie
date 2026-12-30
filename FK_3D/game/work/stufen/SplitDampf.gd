extends "res://game/work/stufen/SplitAst.gd"
## Holz ab Stufe 4: Der Drehteller bekommt einen Dampfspalter. Dünne, mittlere und dicke Klötze brauchen verschieden viel Druck, ein Ast nur wenig.

const BEDARF: Array = [0.34, 0.60, 0.86]        # Druck für dünn, mittel, dick
const DICKE: Array = [0.72, 0.95, 1.20]
const AST: float = 0.12
var druck: float = 0.0
var _beil: Node3D = null
var _zeiger3d: Node3D = null
var _feld: Array = []
var _dampf: CPUParticles3D = null

func titel() -> String: return "Dampfspalter am Drehteller"
func hilfe() -> String: return "Links und rechts: Teller drehen. Hoch und runter: Dampf, bis der Zeiger im grünen Feld steht. [E]: Hammer fallen lassen"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 3, "t": 20.0, "s": [
	["m", "Links und rechts: Teller drehen, bis ein Ast oder Riss vorn unter dem Dampfhammer liegt."],
	["m", "Neu: Hoch und runter regelst du den Dampf. Dicke Klötze brauchen viel, ein Ast nur ganz wenig."],
	["e", "[E] drücken, wenn der rote Zeiger im grünen Feld steht."]]}

func _vorbereiten() -> void:
	super._vorbereiten(); dauer = 38.0; anzahl = maxi(3, roundi(8.0 * kurz)); _gesamt = anzahl; _axt.visible = false; blick(Vector3(0.0, 1.62, 2.02), Vector3(0.0, 0.34, 0.10))
	for s in [-1.0, 1.0]: _saeule(Vector3(0.10, 1.32, 0.12), Color("4b4f57"), Vector3(0.36 * s, 0.40, RADIUS - 0.02))
	_saeule(Vector3(0.86, 0.12, 0.20), Color("6a7480"), Vector3(0, 1.08, RADIUS - 0.02)); _saeule(Vector3(0.24, 0.26, 0.24), Color("b8794a"), Vector3(0, 1.22, RADIUS - 0.02))
	_beil = teil("Fallbeil")
	var uhr := Node3D.new(); uhr.position = Vector3(-0.80, 0.98, RADIUS - 0.10); uhr.rotation.x = -0.3; add_child(uhr)      # Druckuhr
	for q in [[0.27, 0.05, "d9a441"], [0.24, 0.06, "fff6df"]]:
		var c := CylinderMesh.new(); c.top_radius = q[0]; c.bottom_radius = q[0]; c.height = q[1]; form(c, stoff(Color(str(q[2]))), Vector3.ZERO, uhr).rotation.x = PI * 0.5
	for i in 25:
		var b := BoxMesh.new(); b.size = Vector3(0.027, 0.05, 0.01); var w: float = _winkel(i / 24.0)
		var f: MeshInstance3D = form(b, stoff(Color("cfc4a8"), 0.1), Vector3(sin(w) * 0.195, cos(w) * 0.195, 0.034), uhr); f.rotation.z = -w; _feld.append(f)
	_zeiger3d = Node3D.new(); _zeiger3d.position.z = 0.045; uhr.add_child(_zeiger3d)
	var z := BoxMesh.new(); z.size = Vector3(0.022, 0.18, 0.012); form(z, stoff(Color("c23b2e"), 0.2), Vector3(0, 0.075, 0), _zeiger3d)
	_saeule(Vector3(0.04, 0.95, 0.04), Color("8b5a3a"), Vector3(-0.80, 0.30, RADIUS - 0.16))
	_dampf = funken(Color(0.96, 0.96, 0.94), Vector3(0.0, 1.40, RADIUS), 16, 0.07); _dampf.gravity = Vector3(0, 0.6, 0); _dampf.one_shot = true; _dampf.explosiveness = 0.7

func _saeule(gr: Vector3, c: Color, ort: Vector3) -> void:
	var m := BoxMesh.new(); m.size = gr; form(m, stoff(c), ort)

func _zurichten(i: int) -> void:
	var d: int = zufall.randi_range(0, 2); (plaetze[i]["n"] as Node3D).scale = Vector3(DICKE[d], 1.0, DICKE[d]); super._zurichten(i); plaetze[i]["d"] = d

func _winkel(p: float) -> float: return lerpf(-2.2, 2.2, p)
func bedarf(i: int) -> float: return AST if hat_ast(i) else float(BEDARF[int(plaetze[i].get("d", 1))])

func wucht(i: int) -> float:
	var d: float = druck - bedarf(i); var k: float = clampf(1.0 - (absf(d) - 0.08 * leicht) / 0.17, 0.0, 1.0)
	if k < 1.0: _wort = "Zu viel Dampf, viele Späne" if d > 0.0 else ("Zu wenig Dampf, es hält" if k <= 0.1 else "Knapp genug Dampf")
	return maxf(0.2, k) if d > 0.0 else k

func _werkzeug(schlag: float) -> void: _beil.position = Vector3(0.0, 0.82 - 0.36 * schlag, RADIUS)

func schritt(dt: float) -> void:
	druck = lerpf(druck, zeiger.y * 0.5 + 0.5, minf(1.0, dt * 5.0)); _zeiger3d.rotation.z = -_winkel(druck) + 0.02 * sin(zeit * 31.0) * druck
	super.schritt(dt); var i: int = vorn(); var da: bool = fehlt(i) < 0.6
	for k in 25:
		var an: bool = da and absf(k / 24.0 - bedarf(i)) < 0.095 * leicht; var m: StandardMaterial3D = (_feld[k] as MeshInstance3D).material_override
		m.albedo_color = Color("58b35c") if an else Color("cfc4a8"); m.emission = m.albedo_color; m.emission_energy_multiplier = 0.9 if an else 0.1

func _schlagen() -> void: super._schlagen(); _dampf.restart()

func zug() -> Array:
	var z: Array = super.zug(); var i: int = vorn()
	if fehlt(i) > 8.0: return z
	return [Vector2((z[0] as Vector2).x, bedarf(i) * 2.0 - 1.0), bool(z[1]) and absf(druck - bedarf(i)) < 0.04]
