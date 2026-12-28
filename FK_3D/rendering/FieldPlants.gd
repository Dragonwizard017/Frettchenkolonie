class_name FieldPlants
extends Node3D
## Getreide auf den Feldern: Ackerfurchen auf jedem Feld, darauf Büschel, die mit dem Feld wachsen und reifen.
## Zwei MultiMeshes für alle Felder zusammen, damit auch große Äcker nur zwei Zeichenaufrufe kosten. Stand kommt aus FarmSys.

const REIHEN: int = 4
const JE_FELD: int = REIHEN * REIHEN
const SHADER: Shader = preload("res://assets/shaders/crops.gdshader")

var _halme: MultiMeshInstance3D = null
var _furchen: MultiMeshInstance3D = null
var _platz: Dictionary = {}          # Feld-Schlüssel -> Nummer
var _schnitt: Dictionary = {}        # Feld-Schlüssel -> so viele Büschel sind bei der laufenden Ernte schon weg
var _stand: Dictionary = {}          # Feld-Schlüssel -> zuletzt gezeichnetes [Wachstum, Reife]

func _ready() -> void:
	_halme = _schar("Halme", _bueschel(), true)
	var m := ShaderMaterial.new(); m.shader = SHADER; _halme.material_override = m
	_furchen = _schar("Furchen", _furche(), false)
	var erde := ShaderMaterial.new(); erde.shader = preload("res://assets/shaders/soil.gdshader")
	_furchen.material_override = erde
	_furchen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _schar(n: String, mesh: Mesh, custom: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = custom; mm.mesh = mesh
	var i := MultiMeshInstance3D.new(); i.name = n; i.multimesh = mm; add_child(i)
	return i

func leeren() -> void:
	_platz.clear(); _stand.clear(); _schnitt.clear()
	_halme.multimesh.instance_count = 0; _furchen.multimesh.instance_count = 0

## Zeichnet nur, was sich geändert hat. neu = alles neu setzen (z. B. nach geänderter Geländehöhe)
func auffrischen(r: WorldRenderer3D, neu: bool = false) -> void:
	var gleich: bool = not neu and _platz.size() == FarmSys.fields.size()
	if gleich:
		for k in FarmSys.fields:
			if not _platz.has(k): gleich = false; break
	if not gleich: _setzen(r)
	for k in FarmSys.fields:
		var s: Array = stand(FarmSys.fields[k])
		if _stand.get(k) == s: continue
		_stand[k] = s
		_zeichnen(k)

func _zeichnen(k: String) -> void:
	var s: Array = _stand[k]
	var erste: int = int(_platz[k]) * JE_FELD
	var weg: int = int(_schnitt.get(k, 0))
	for i in JE_FELD:
		var z: float = float(hash(str(k) + str(i)) % 1000) / 1000.0
		var g: float = float(s[0]) if i >= weg else -1.0
		_halme.multimesh.set_instance_custom_data(erste + i, Color(g * lerpf(0.88, 1.0, z) if g > 0.0 else g, s[1], z * 0.9, 0.0))

## Laufende Ernten: Kachel -> Anteil 0..1. Die Büschel fallen Reihe für Reihe.
func schneiden(ernten: Dictionary) -> void:
	var neu: Dictionary = {}
	for p in ernten: neu["%d_%d" % [p.x, p.y]] = int(float(ernten[p]) * JE_FELD)
	var alt: Dictionary = _schnitt; _schnitt = neu
	for k in neu:
		if int(alt.get(k, 0)) != int(neu[k]) and _stand.has(k): _zeichnen(k)
	for k in alt:
		if not neu.has(k) and _stand.has(k): _zeichnen(k)

## [Wachstum, Reife] eines Feldes; -1 = nichts gesät
static func stand(f: Dictionary) -> Array:
	match str(f.get("state", "EMPTY")):
		"READY": return [1.0, 1.0]
		"GROWING":
			var g: float = snappedf(float(f.get("growth", 0.0)), 0.01)
			return [g, smoothstep(0.75, 1.0, g) * 0.6]
	return [-1.0, 0.0]

func _setzen(r: WorldRenderer3D) -> void:
	leeren()
	_halme.multimesh.instance_count = FarmSys.fields.size() * JE_FELD
	_furchen.multimesh.instance_count = FarmSys.fields.size()
	var rng := RandomNumberGenerator.new()
	var weite: float = WorldRenderer3D.TILE_SIZE / float(REIHEN)
	for k in FarmSys.fields:
		var f: Dictionary = FarmSys.fields[k]
		var n: int = _platz.size(); _platz[k] = n
		var mitte: Vector3 = r.tile_to_world3d(int(f["tile_x"]), int(f["tile_y"]))
		_furchen.multimesh.set_instance_transform(n, Transform3D(Basis.IDENTITY, mitte))
		rng.seed = hash(str(k))
		for i in JE_FELD:
			@warning_ignore("integer_division")
			var p := Vector3((float(i % REIHEN) + 0.5) * weite - 1.0 + rng.randf_range(-0.07, 0.07), 0.05, (float(i / REIHEN) + 0.5) * weite - 1.0 + rng.randf_range(-0.03, 0.03))
			_halme.multimesh.set_instance_transform(n * JE_FELD + i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 1.3)), mitte + p))

## Ein Büschel: acht gebogene Blätter und vier Halme mit Ähren, 0,8 m hoch
static func _bueschel() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a: float = TAU * float(i) / 8.0 + 0.3
		_blatt(st, Vector3(cos(a), 0.0, sin(a)), 0.44 + 0.10 * float(i % 3), 0.20 + 0.07 * float(i % 2))
	for i in 4:
		var a: float = TAU * float(i) / 4.0
		_halm(st, Vector2(cos(a), sin(a)) * 0.13, 0.62 + 0.05 * float((i * 3) % 4))
	st.generate_normals()
	return st.commit()

static func _blatt(st: SurfaceTool, zu: Vector3, hoch: float, weit: float) -> void:
	var quer := Vector3(-zu.z, 0.0, zu.x)
	var reihe: Array = []
	for j in 4:
		var t: float = float(j) / 3.0
		reihe.append([zu * (0.03 + weit * t * t) + Vector3.UP * hoch * sin(t * PI * 0.6) , quer * 0.04 * (1.0 - t * t) + quer * 0.004, t * 0.7])
	for j in 3:
		var u: Array = reihe[j]; var o: Array = reihe[j + 1]
		for e in [[u, -1.0], [u, 1.0], [o, 1.0], [u, -1.0], [o, 1.0], [o, -1.0]]:
			st.set_color(Color(0.0, e[0][2], 0.0)); st.set_uv2(Vector2.ZERO); st.add_vertex(e[0][0] + (e[0][1] as Vector3) * float(e[1]))

## Halm mit Ähre: Ringe [Höhe, Radius]. Dicke und dünne Ringe wechseln sich ab und sind verdreht, das ergibt die Körner
static func _halm(st: SurfaceTool, achse: Vector2, hoch: float) -> void:
	var ringe: Array = [[0.0, 0.012], [hoch - 0.24, 0.012], [hoch - 0.20, 0.046], [hoch - 0.15, 0.028], [hoch - 0.11, 0.050], [hoch - 0.06, 0.028], [hoch - 0.02, 0.040], [hoch + 0.10, 0.0]]
	st.set_smooth_group(-1)
	for j in ringe.size() - 1:
		for i in 4:
			for e in [[j, i], [j, i + 1], [j + 1, i + 1], [j, i], [j + 1, i + 1], [j + 1, i]]:
				var q: Array = ringe[e[0]]
				var w: float = TAU * (float(e[1]) + (0.5 if int(e[0]) % 2 == 1 and int(e[0]) > 1 else 0.0)) / 4.0
				st.set_color(Color(1.0, clampf(float(q[0]) / 0.85, 0.0, 1.0), 0.0)); st.set_uv2(achse)
				st.add_vertex(Vector3(achse.x + cos(w) * q[1], q[0], achse.y + sin(w) * q[1]))
	st.set_smooth_group(0)

## Vier runde Erdwälle über die ganze Kachel, Nachbarfelder gehen ineinander über
static func _furche() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tief := Color(0.30, 0.20, 0.12); var hell := Color(0.50, 0.35, 0.21)
	var weite: float = WorldRenderer3D.TILE_SIZE / float(REIHEN)
	for r in REIHEN:
		var z0: float = float(r) * weite - 1.0
		for s in 6:
			var ta: float = float(s) / 6.0; var tb: float = float(s + 1) / 6.0
			for x in 4:
				var xa: float = -1.0 + 2.0 * float(x) / 4.0; var xb: float = -1.0 + 2.0 * float(x + 1) / 4.0
				for e in [[xa, ta, x], [xb, tb, x + 1], [xa, tb, x], [xa, ta, x], [xb, ta, x + 1], [xb, tb, x + 1]]:
					var h: float = sin(float(e[1]) * PI)
					var rand: float = 0.8 if int(e[2]) in [0, 4] else 1.0
					var buckel: float = 1.0 + 0.25 * sin(float(e[2]) * 2.3 + float(r) * 1.7)
					st.set_color(tief.lerp(hell, h)); st.add_vertex(Vector3(e[0], 0.012 + 0.10 * h * rand * buckel, z0 + float(e[1]) * weite))
	st.index(); st.generate_normals()
	return st.commit()
