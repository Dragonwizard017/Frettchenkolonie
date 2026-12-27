extends WorkGame
## Braten: Spieß drehen. Eine Seite ist schwerer und zieht nach unten. Alle Seiten sollen goldbraun werden, zu schnelles Drehen lässt den Saft spritzen.

const SEKTOREN: int = 24
const SCHEIBEN: int = 11
const SCHNELL: float = 4.2                      # ab hier spritzt der Saft
var hitze: PackedFloat32Array = []              # je Sektor, 1 = goldbraun
var winkel: float = 0.0
var drehung: float = 0.0
var _schwer: float = 0.0
var _saft: float = 0.0
var _stich: float = 0.0
var _naechste: float = 5.0
var _netz: MeshInstance3D = null
var _spiess: Node3D = null
var _spritzer: CPUParticles3D = null
var _flamme: CPUParticles3D = null
var _laut: float = 0.0

func _init() -> void: blickpunkt = Vector3(0.0, -0.12, 0.0)

func hilfe() -> String: return "Maus oder Pfeiltasten: kurbeln. Gleichmäßig drehen, nicht zu schnell"
func meldung() -> String:
	if _stich > 0.0: return "Stichflamme! Weiterdrehen!"
	if absf(drehung) > SCHNELL: return "Zu schnell, der Saft spritzt!"
	if absf(drehung) < 0.5: return "Unten wird es heiß, drehen!"
	return "Schön gleichmäßig"

func guete() -> float:
	var g: float = 0.0
	for h in hitze: g += clampf(1.0 - (absf(h - 1.0) - 0.12 * leicht) / (0.75 * leicht), 0.0, 1.0)
	return clampf(g / SEKTOREN - 0.05 * _saft, 0.0, 1.0)

func aufbauen() -> void:
	dauer = 24.0; hitze.resize(SEKTOREN); hitze.fill(0.0); _schwer = zufall.randf_range(0.0, TAU); _naechste = zufall.randf_range(4.0, 7.0)
	_spiess = Node3D.new(); add_child(_spiess)
	var s := CylinderMesh.new(); s.top_radius = 0.018; s.bottom_radius = 0.018; s.height = 2.3
	form(s, stoff(Color("8f9499")), Vector3.ZERO, _spiess).rotation.z = PI * 0.5
	var k := BoxMesh.new(); k.size = Vector3(0.05, 0.26, 0.05); form(k, stoff(Color("8a5a38")), Vector3(1.12, 0.11, 0), _spiess)
	var gr := BoxMesh.new(); gr.size = Vector3(0.20, 0.05, 0.05); form(gr, stoff(Color("8a5a38")), Vector3(1.20, 0.23, 0), _spiess)
	var kn: StandardMaterial3D = stoff(Color("f7ebcb"))
	for x in [-0.56, 0.56]:
		var kugel := SphereMesh.new(); kugel.radius = 0.06; kugel.height = 0.12; form(kugel, kn, Vector3(x, 0.03, 0), _spiess)
	var m: StandardMaterial3D = stoff(Color.WHITE); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.55
	_netz = form(ArrayMesh.new(), m, Vector3.ZERO, _spiess)
	_spritzer = funken(Color("e8a050"), Vector3.ZERO, 22, 0.022); _spritzer.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; _spritzer.emission_sphere_radius = 0.2
	_flamme = funken(Color("ff9a3c"), Vector3(0, -0.72, 0), 34, 0.06); _flamme.gravity = Vector3(0, 1.5, 0); _flamme.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; _flamme.emission_sphere_radius = 0.28
	_zeichnen()

func schritt(dt: float) -> void:
	var kraft: float = zeiger.x * 13.0 + 2.6 * sin(_schwer + winkel)
	drehung += (kraft - drehung * 1.7) * dt; winkel = fposmod(winkel + drehung * dt, TAU)
	_naechste -= dt; _stich = maxf(0.0, _stich - dt)
	if _naechste <= 0.0: _stich = 1.6; _naechste = zufall.randf_range(5.0, 8.0); klang.emit("rustle", 0.6)
	_flamme.emitting = _stich > 0.0
	var schub: float = 0.128 * (2.6 if _stich > 0.0 else 1.0)
	for i in SEKTOREN:
		var unten: float = -cos(TAU * i / SEKTOREN + winkel)             # 1 = zeigt genau ins Feuer
		hitze[i] = hitze[i] + dt * schub * maxf(0.0, unten) * maxf(0.0, unten)
	var zu_schnell: bool = absf(drehung) > SCHNELL * sqrt(leicht)
	_spritzer.emitting = zu_schnell
	if zu_schnell: _saft += dt
	_laut -= dt
	if _laut <= 0.0: _laut = 0.8; klang.emit("bubble", 0.7)
	_spiess.rotation.x = winkel
	_zeichnen()

static func farbe(h: float) -> Color:
	if h < 1.0: return Color("e8937f").lerp(Color("b5682c"), smoothstep(0.05, 1.0, h))
	return Color("b5682c").lerp(Color("231510"), smoothstep(1.1, 2.0, h))

func _zeichnen() -> void:
	var v: PackedVector3Array = []; var n: PackedVector3Array = []; var c: PackedColorArray = []; var ix: PackedInt32Array = []
	for x in SCHEIBEN:
		var q: float = 2.0 * x / (SCHEIBEN - 1) - 1.0
		var r: float = 0.235 * sqrt(maxf(0.0, 1.0 - pow(absf(q), 2.6))) + 0.012
		for i in SEKTOREN + 1:
			var a: float = TAU * i / SEKTOREN
			var rr: float = r * (1.0 + 0.10 * cos(a - PI + _schwer) + 0.05 * sin(a * 3.0 + q * 3.0))   # dicker auf der schweren Seite
			var d: Vector3 = Vector3(0, cos(a), sin(a))
			v.append(Vector3(q * 0.52, 0, 0) + d * rr); n.append((d + Vector3(q * absf(q) * 0.9, 0, 0)).normalized())
			c.append(farbe(hitze[i % SEKTOREN] * (1.0 - 0.18 * absf(q))))
	for x in SCHEIBEN - 1:
		for i in SEKTOREN:
			var a0: int = x * (SEKTOREN + 1) + i; var b0: int = a0 + SEKTOREN + 1
			ix.append_array([a0, a0 + 1, b0, a0 + 1, b0 + 1, b0])
	var f: Array = []; f.resize(Mesh.ARRAY_MAX)
	f[Mesh.ARRAY_VERTEX] = v; f[Mesh.ARRAY_NORMAL] = n; f[Mesh.ARRAY_COLOR] = c; f[Mesh.ARRAY_INDEX] = ix
	var am: ArrayMesh = _netz.mesh as ArrayMesh
	am.clear_surfaces(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f)
