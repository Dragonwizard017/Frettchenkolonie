extends WorkGame
## Wissen: Versuchsreihe. Die Kolben leuchten der Reihe nach auf. In derselben Reihenfolge in den Kessel gießen.

const FARBEN: Array = [Color("e8503f"), Color("f2c14b"), Color("4fb36a"), Color("4c8fe0")]
const NAMEN: Array = ["Rot", "Gelb", "Grün", "Blau"]
const TOENE: Array = [0.75, 0.95, 1.2, 1.5]
var runden: Array = [3, 4, 5]
var folge: Array = []
var stelle: int = 0
var zeigt: bool = true                          # Vorführung läuft
var wahl: int = 0
var _runde: int = 0
var _richtig: int = 0
var _gesamt: int = 0
var _t: float = -0.5
var _an: int = -1
var _kolben: Array = []
var _saft: Array = []
var _marke: MeshInstance3D = null
var _suppe: MeshInstance3D = null
var _dampf: CPUParticles3D = null
var _guss: Array = [0.0, 0.0, 0.0, 0.0]
var _pause: float = 0.0
var _wort: String = "Gut aufpassen ..."

func _init() -> void: blickpunkt = Vector3(0.0, 0.16, 0.0)

func felder() -> Vector2i: return Vector2i(4, 0)
func hilfe() -> String: return "Reihenfolge merken. Dann mit Maus oder Pfeiltasten den Kolben wählen, [E]: hineingießen"
func meldung() -> String: return _wort
func verlauf() -> float: return maxf(zeit / dauer, float(_runde) / runden.size())
func guete() -> float: return clampf(float(_richtig) / maxf(1.0, _gesamt), 0.0, 1.0)
func _ort(i: int) -> Vector3: return Vector3((i - 1.5) * 0.30, 0.0, 0.24)

func aufbauen() -> void:
	dauer = 38.0
	if kurz < 0.8: runden = [3, 4]
	for r in runden: _gesamt += int(r)
	teil("Kesselchen").position = Vector3(0, 0, -0.18)
	var d := CylinderMesh.new(); d.top_radius = 0.165; d.bottom_radius = 0.165; d.height = 0.01
	_suppe = form(d, stoff(Color("cfe6e8"), 0.35), Vector3(0, 0.215, -0.18))
	for i in 4:
		var n := Node3D.new(); n.position = _ort(i); add_child(n); _kolben.append(n)
		var k := SphereMesh.new(); k.radius = 0.078; k.height = 0.125; k.radial_segments = 18; k.rings = 9
		_saft.append(form(k, stoff(FARBEN[i], 0.3), Vector3(0, 0.072, 0), n))
		var g: Node3D = teil("Kolben", n)
		for m in g.find_children("*", "MeshInstance3D", true, false): _glas(m as MeshInstance3D)
		teil("Zeichen_%d" % i, n).position = Vector3(0, 0.075, 0.098)
	_marke = ring(0.115, 0.012, Color("ffc15e"), Vector3.ZERO)
	_dampf = funken(Color("f4f4f4"), Vector3(0, 0.23, -0.18), 16, 0.035); _dampf.gravity = Vector3(0, 0.6, 0); _dampf.one_shot = true; _dampf.explosiveness = 0.7
	_neue_runde()

func _glas(m: MeshInstance3D) -> void:
	for i in m.mesh.get_surface_count():
		if str(m.mesh.surface_get_material(i).resource_name) == "M_Glas": m.set_surface_override_material(i, stoff(Color(0.9, 1.0, 1.0, 0.28), 0.0, true))

func _neue_runde() -> void:
	folge = []; stelle = 0; zeigt = true; _t = -0.45; _an = -1
	for i in int(runden[_runde]):
		var n: int = zufall.randi_range(0, 3)
		if not folge.is_empty() and n == folge.back(): n = (n + zufall.randi_range(1, 3)) % 4
		folge.append(n)
	_wort = "Versuch %d: gut aufpassen ..." % (_runde + 1)

func schritt(dt: float) -> void:
	wahl = clampi(roundi((zeiger.x + 1.0) * 1.5), 0, 3)
	for i in 4:
		_guss[i] = move_toward(float(_guss[i]), 0.0, dt * 3.2)
		var g: float = sin(float(_guss[i]) * PI); var licht: bool = i == _an
		(_kolben[i] as Node3D).position = _ort(i).lerp(Vector3(_ort(i).x * 0.45, 0.30, 0.02), g) + Vector3(0, 0.07 if licht else 0.0, 0)
		(_kolben[i] as Node3D).rotation.x = -1.7 * g
		((_saft[i] as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 2.4 if licht else 0.25
	_marke.visible = not zeigt and _pause <= 0.0; _marke.position = _ort(wahl) + Vector3(0, 0.008, 0)
	if _pause > 0.0:
		_pause -= dt
		if _pause <= 0.0:
			_runde += 1
			if _runde >= runden.size(): fertig = true
			else: _neue_runde()
		return
	if zeigt: _vorfuehren(dt)
	elif gedrueckt and float(_guss[wahl]) <= 0.35: _giessen()

func _vorfuehren(dt: float) -> void:
	_t += dt
	var i: int = floori(_t / 0.62); var neu: int = -1
	if i >= folge.size(): zeigt = false; _an = -1; _wort = "Jetzt du!"; return
	if i >= 0 and fmod(_t, 0.62) < 0.44: neu = folge[i]
	if neu >= 0 and neu != _an: klang.emit("anvil", TOENE[neu])
	_an = neu

func _giessen() -> void:
	_guss[wahl] = 1.0
	if wahl != folge[stelle]:
		_wort = "Puff! Es wäre %s gewesen" % NAMEN[folge[stelle]]; klang.emit("rustle", 0.5); _pause = 1.0; _farbe(Color("5a5560")); _rauch(Color("5a5560")); return
	_richtig += 1; stelle += 1; klang.emit("anvil", TOENE[wahl]); _farbe(FARBEN[wahl]); _rauch(FARBEN[wahl]); _wort = "%d von %d" % [stelle, folge.size()]
	if stelle >= folge.size(): _wort = "Versuch geglückt!"; klang.emit("bubble", 1.2); _pause = 0.8

func _farbe(c: Color) -> void:
	var m: StandardMaterial3D = _suppe.material_override
	create_tween().tween_method(func(x: Color): m.albedo_color = x; m.emission = x, m.albedo_color, m.albedo_color.lerp(c, 0.75), 0.4)

func _rauch(c: Color) -> void:
	var m: StandardMaterial3D = (_dampf.mesh as BoxMesh).material; m.albedo_color = c; m.emission = c; _dampf.restart()
