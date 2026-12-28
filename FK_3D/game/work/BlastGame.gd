extends WorkGame
## Stahl: Blasebalg. Drei Feuerkammern kühlen verschieden schnell ab. Mit jedem Luftstoß schlägt die gewählte Flamme höher.
## Stahl entsteht nur, solange die Flammen zwischen den beiden Marken stehen.

const N: int = 3
const ABSTAND: float = 0.62                     # wie KAMMER_B und KAMMER_H in tools/gen_innen_eisen.py
const UNTEN: float = 0.34
const HOCH: float = 0.92
const TIEFE: float = -0.30
const BAND: float = 0.28                        # so hoch ist der gute Bereich
const STOSS: float = 0.19
var hitze: Array = [0.38, 0.38, 0.38]
var mitte: Array = [0.55, 0.55, 0.55]           # Mitte des guten Bereichs
var wahl: int = 1
var _ziel: Array = [0.55, 0.55, 0.55]
var _kalt: Array = [0.1, 0.1, 0.1]
var _gut: float = 0.0
var _flammen: Array = []
var _marken: Array = []
var _balg: Node3D = null
var _druck: float = 0.0
var _pause: float = 0.0
var _wechsel: float = 9.0
var _funken: CPUParticles3D = null
var _stahl: float = 0.0
var _traeger: int = 0
var _wort: String = "Alle Flammen zwischen die Marken"

func _init() -> void: blickpunkt = Vector3(0.0, 0.74, -0.15)

func felder() -> Vector2i: return Vector2i(N, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: Kammer wählen. [E]: Luft geben. Jede Flamme soll zwischen ihren Marken stehen"
func meldung() -> String: return _wort
func guete() -> float: return clampf((_gut / maxf(0.1, dauer) - 0.28) / 0.55, 0.0, 1.0)
func band() -> float: return BAND * leicht
func passt(i: int) -> bool: return absf(float(hitze[i]) - float(mitte[i])) <= band() * 0.5
static func _x(i: int) -> float: return (i - 1) * ABSTAND

func aufbauen() -> void:
	dauer = 32.0 * lerpf(1.0, kurz, 0.8)
	for i in N:
		hitze[i] = zufall.randf_range(0.30, 0.42); _kalt[i] = [0.075, 0.095, 0.115][i]
		var g := Node3D.new(); add_child(g); g.position = Vector3(_x(i), UNTEN, TIEFE); _flammen.append(g)
		for k in 3:
			var c := CylinderMesh.new(); c.top_radius = 0.012; c.bottom_radius = [0.165, 0.115, 0.115][k]; c.height = 1.0; c.radial_segments = 9; c.rings = 1
			form(c, stoff(Color("ff9a3c"), 1.2), Vector3([0.0, -0.11, 0.12][k], 0.5, [0.0, 0.05, 0.04][k]), g)
		var m: Array = []
		for k in 2:
			var b := BoxMesh.new(); b.size = Vector3(0.50, 0.022, 0.022); m.append(form(b, stoff(Color("fff0b8"), 0.9), Vector3.ZERO))
		_marken.append(m)
	for i in N:                                                          # welche Kammer schnell abkühlt, ist jedes Mal anders
		var j: int = zufall.randi_range(0, N - 1); var t: float = _kalt[i]; _kalt[i] = _kalt[j]; _kalt[j] = t
	_balg = teil("Handbalg"); _balg.position = Vector3(0.0, 0.16, 0.34)
	_funken = funken(Color("ffd070"), Vector3.ZERO, 26, 0.014); _funken.one_shot = true; _funken.explosiveness = 0.8; _funken.initial_velocity_max = 2.2; _funken.spread = 25.0

func farbe(i: int) -> Color:
	var a: float = float(hitze[i]) - float(mitte[i])
	if passt(i): return Color("ff8a1c")
	return Color("a81f12") if a < 0.0 else Color("fff2c0")               # zu kalt: dunkelrot, zu heiß: weiß

func schritt(dt: float) -> void:
	wahl = clampi(roundi((zeiger.x + 1.0) * 0.5 * (N - 1)), 0, N - 1)
	_pause -= dt; _druck = move_toward(_druck, 0.0, dt * 4.5); _wechsel -= dt
	if _wechsel <= 0.0:                                                  # eine Marke wandert
		_wechsel = 4.5; var w: int = zufall.randi_range(0, N - 1); _ziel[w] = zufall.randf_range(0.36, 0.72)
	var gute: int = 0
	for i in N:
		hitze[i] = clampf(float(hitze[i]) - float(_kalt[i]) * (0.7 + 0.6 * float(hitze[i])) * dt, 0.03, 1.0)
		mitte[i] = move_toward(float(mitte[i]), float(_ziel[i]), dt * 0.12)
		if passt(i): gute += 1
		var g: Node3D = _flammen[i]; var h: float = float(hitze[i]) * HOCH; var c: Color = farbe(i)
		for k in 3:
			var f: MeshInstance3D = g.get_child(k); var z: float = h * [1.0, 0.62, 0.55][k] * (1.0 + 0.05 * sin(zeit * (17.0 + k * 5.0) + i * 2.0 + k)); f.scale = Vector3(0.75 + 0.35 * float(hitze[i]), z, 0.75 + 0.35 * float(hitze[i])); f.position.y = z * 0.5
			var m: StandardMaterial3D = f.material_override; m.albedo_color = c.darkened(0.35); m.emission = c; m.emission_energy_multiplier = 0.45 if passt(i) else (0.25 if float(hitze[i]) < float(mitte[i]) else 1.4)
		for k in 2:
			var b: MeshInstance3D = _marken[i][k]; b.position = Vector3(_x(i), UNTEN + HOCH * (float(mitte[i]) + (k - 0.5) * band()), 0.0)
			var mm: StandardMaterial3D = b.material_override; var cc: Color = Color("3fbf3a") if passt(i) else Color("e8dcc0"); mm.albedo_color = cc.darkened(0.3); mm.emission = cc; mm.emission_energy_multiplier = 0.35
	_gut += dt * gute / N; _stahl += dt * gute / N
	_wort = "Perfekte Glut, der Stahl fließt!" if gute == N else ("%d von 3 Flammen passen" % gute)
	_balg.position.x = lerpf(_balg.position.x, _x(wahl), minf(1.0, dt * 18.0)); _balg.scale.y = 1.0 - 0.5 * sin(_druck * PI)
	if gedrueckt and _pause <= 0.0:
		_pause = 0.16; _druck = 1.0; hitze[wahl] = minf(1.0, float(hitze[wahl]) + STOSS); klang.emit("rustle", 0.5 + 0.4 * float(hitze[wahl]))
		_funken.position = Vector3(_x(wahl), UNTEN + 0.1, TIEFE + 0.12); _funken.restart()
	if _stahl >= 4.0: _stahl -= 4.0; _neuer_traeger()

func _neuer_traeger() -> void:                                           # alle paar Sekunden gute Glut ist ein Stahlträger fertig
	var n := Node3D.new(); add_child(n); n.position = Vector3(0.0, 0.3, 0.2)
	for e in [[Vector3(0.52, 0.018, 0.10), 0.009], [Vector3(0.52, 0.09, 0.022), 0.05], [Vector3(0.52, 0.018, 0.10), 0.091]]:
		var b := BoxMesh.new(); b.size = e[0]; form(b, stoff(Color("ff9440"), 1.0), Vector3(0, e[1], 0), n)
	werfen(n, Vector3(1.32, 0.11 * (_traeger / 2), 0.10 + 0.14 * (_traeger % 2)), 0.45, 0.7); _traeger += 1; klang.emit("anvil", 1.1)
	for c in n.get_children():
		var m: StandardMaterial3D = (c as MeshInstance3D).material_override; var tw: Tween = create_tween().set_parallel()
		tw.tween_property(m, "albedo_color", Color("b9c2c9"), 3.0); tw.tween_property(m, "emission_energy_multiplier", 0.0, 3.0)
