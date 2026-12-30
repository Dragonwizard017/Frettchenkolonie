extends Fassung
## Bretter auf Stufe 5: Die Dampfsäge bekommt ein ganz feines Blatt an einem Arm, der in alle Richtungen fährt. Sie frisst sich nur weiter, wenn sie der Zeichnung folgt. Am Ende springt ein Frettchen heraus.

const MITTE: Vector3 = Vector3(-1.02, 0.075, 0.0)
const WX: float = 0.40                          # Zeiger rechts -> +z, Zeiger hoch -> +x
const WY: float = 0.30
## Umriss eines sitzenden Frettchens, x nach rechts, y nach oben, -1..1
const UMRISS: Array = [Vector2(-0.30, -0.80), Vector2(-0.42, -0.45), Vector2(-0.36, -0.05), Vector2(-0.26, 0.22), Vector2(-0.44, 0.40), Vector2(-0.46, 0.66), Vector2(-0.36, 0.86), Vector2(-0.22, 0.72),
	Vector2(-0.04, 0.76), Vector2(0.10, 0.90), Vector2(0.20, 0.68), Vector2(0.22, 0.44), Vector2(0.06, 0.22), Vector2(0.16, -0.10), Vector2(0.26, -0.40), Vector2(0.52, -0.52), Vector2(0.78, -0.30), Vector2(0.90, -0.50), Vector2(0.72, -0.76), Vector2(0.30, -0.84)]
var kurve := Curve2D.new()
var lang: float = 1.0
var weg: float = 0.0
var ort: Vector2 = Vector2.ZERO
var _tempo: float = 0.0
var _spur: MeshInstance3D = null
var _saege: Node3D = null
var _punkt: MeshInstance3D = null
var _dampf: CPUParticles3D = null
var _spaene: CPUParticles3D = null
var _gold: CPUParticles3D = null
var _figur: MeshInstance3D = null
var _laut: float = 0.0
var _mess: float = 0.0

func titel() -> String: return "Ein Frettchen mit Dampf aussägen"
func hilfe() -> String: return "Maus oder Pfeiltasten: Säge am hellen Punkt halten, immer der Zeichnung nach. In den Kurven ruhig bleiben"
func meldung() -> String: return _wort
func verlauf() -> float: return clampf(weg / lang, 0.0, 1.0)
func guete() -> float: return clampf(_punkte / maxf(0.5, _mess), 0.0, 1.0) * clampf(weg / lang * 1.02, 0.0, 1.0)
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": false, "t": 9.0, "v": 9.0, "s": [
	["s", "Neu: Die Dampfsäge hat ein feines Blatt an einem Arm. Auf dem Brett ist ein Frettchen vorgezeichnet. Der helle Punkt läuft die Linie entlang."],
	["m", "In alle Richtungen bewegen: Halte die Säge auf dem Punkt. Bist du zu weit weg, wartet er auf dich."]]}

## Säule mit Zylinder hinten, Arm nach vorn, feines Blatt. Säule und Arm wandern mit.
func _maschine() -> void:
	_saege = Node3D.new(); add_child(_saege)
	quader(Vector3(0.012, 0.30, 0.005), Color("e6edf0"), Vector3(0, 0.13, 0), _saege, 0.1); walze(0.030, 0.07, Color("d9b25a"), Vector3(0, 0.30, 0), _saege)
	quader(Vector3(0.86, 0.045, 0.05), Color("6a7480"), Vector3(0.40, 0.355, 0), _saege); walze(0.055, 0.20, Color("b8794a"), Vector3(0.78, 0.46, 0), _saege); walze(0.060, 0.03, Color("d9b25a"), Vector3(0.78, 0.57, 0), _saege); quader(Vector3(0.09, 0.44, 0.09), Color("4b4f57"), Vector3(0.80, 0.14, 0), _saege)
	quader(Vector3(0.10, 0.04, 1.5), Color("6a7480"), MITTE + Vector3(0.80, -0.03, 0)); _dampf = funken(Color(0.97, 0.97, 0.95), Vector3(0.78, 0.62, 0), 10, 0.05); _dampf.reparent(_saege); _dampf.position = Vector3(0.78, 0.62, 0); _dampf.gravity = Vector3(0, 0.6, 0); _dampf.emitting = true

static func _p3(p: Vector2, h: float = 0.0) -> Vector3: return MITTE + Vector3(p.y * WY, h, p.x * WX)

func aufbauen() -> void:
	dauer = 38.0; anzahl = 1; blick(Vector3(-1.62, 1.02, 0.0), Vector3(-0.98, 0.04, 0.0)); _wort = "Folge dem hellen Punkt"
	var n: int = UMRISS.size(); kurve.bake_interval = 0.02
	for i in n + 1:
		var p: Vector2 = UMRISS[i % n]; var t: Vector2 = (UMRISS[(i + 1) % n] - UMRISS[(i - 1 + n) % n]) * 0.17; kurve.add_point(p, -t, t)
	lang = kurve.get_baked_length() * (0.35 if vorfuehrung else maxf(0.6, kurz))
	quader(Vector3(0.74, 0.03, 0.94), Color("ecc891"), MITTE - Vector3(0, 0.020, 0)); quader(Vector3(0.80, 0.03, 1.0), Color("b07b4a"), MITTE - Vector3(0, 0.048, 0))
	_linie(1.0, Color("6b4a30"), 0.007, 0.0)
	_spur = form(ArrayMesh.new(), stoff(Color("2c1a0f")), Vector3.ZERO); _spur.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	_punkt = kugel(0.020, Color("ffe08a"), Vector3.ZERO, null, 2.0); _maschine()
	_spaene = funken(Color("ddb27c"), Vector3.ZERO, 20, 0.010); _gold = splitter(Color("ffc15e"), MITTE + Vector3(0, 0.1, 0), 60, 0.018)
	ort = kurve.sample_baked(0.0)

func _streifen(bis: float, b: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var m: int = maxi(2, int(bis / 0.03))
	for i in m + 1:
		var s: float = bis * i / m; var p: Vector2 = kurve.sample_baked(s); var q: Vector2 = kurve.sample_baked(s + 0.01) - kurve.sample_baked(maxf(0.0, s - 0.01)); q = q.orthogonal().normalized() * b
		for v in [-1.0, 1.0]: st.set_normal(Vector3.UP); st.add_vertex(_p3(p, h) + Vector3(q.y, 0, q.x) * v)
	return st.commit()

func _linie(anteil: float, c: Color, b: float, h: float) -> void:
	var m: StandardMaterial3D = stoff(c); m.cull_mode = BaseMaterial3D.CULL_DISABLED; form(_streifen(kurve.get_baked_length() * anteil, b, h), m, Vector3.ZERO)

func soll() -> Vector2: return kurve.sample_baked(weg)

func schritt(dt: float) -> void:
	if _schluss >= 0.0:
		_saege.visible = false; _punkt.visible = false; _spaene.emitting = false; _figur.position.y = lerpf(_figur.position.y, 0.17, minf(1.0, dt * 3.0)); _figur.rotation.x = 0.06 * sin(_schluss * 5.0); abschluss(dt, 2.6); return
	ort = ort.lerp(zeiger, minf(1.0, dt * 14.0)); var d: float = ort.distance_to(soll()); var tol: float = 0.10 * leicht
	var q: float = clampf(1.0 - (d - tol) / 0.16, 0.0, 1.0); _tempo = lerpf(_tempo, kurve.get_baked_length() / 23.0 * q * 1.12, minf(1.0, dt * 5.0)); weg += _tempo * dt
	_mess += dt; _punkte += dt * q; _wort = "Schön ruhig" if q > 0.9 else ("Näher an die Linie" if q > 0.0 else "Die Säge klemmt, zurück zum Punkt!")
	_punkt.position = _p3(soll(), 0.012); _punkt.scale = Vector3.ONE * (1.0 + 0.2 * sin(zeit * 8.0))
	_saege.position = _p3(ort, 0.02 * sin(zeit * 40.0) * q); _spaene.emitting = q > 0.0; _spaene.position = _p3(ort, 0.02)
	_laut -= dt
	if _laut <= 0.0 and q > 0.0: _laut = 1.05; klang.emit("saw", 1.7)
	if Engine.get_process_frames() % 3 == 0: _spur.mesh = _streifen(maxf(0.02, weg), 0.010, 0.004)
	if weg >= lang: _heraus()

func _heraus() -> void:
	_schluss = 0.0; var v: PackedVector2Array = []; var m: int = 70
	for i in m: v.append(kurve.sample_baked(kurve.get_baked_length() * i / m))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var tri: PackedInt32Array = Geometry2D.triangulate_polygon(v)
	for k in tri: st.set_normal(Vector3.UP); st.add_vertex(_p3(v[k], 0.03))
	for i in m:
		var a: Vector2 = v[i]; var b: Vector2 = v[(i + 1) % m]; var nn: Vector3 = Vector3((b - a).orthogonal().y, 0, (b - a).orthogonal().x).normalized()
		for e in [[a, 0.03], [b, 0.03], [a, 0.0], [b, 0.03], [b, 0.0], [a, 0.0]]: st.set_normal(nn); st.add_vertex(_p3(e[0], e[1]))
	var s: StandardMaterial3D = stoff(Color("f6d8a2")); s.cull_mode = BaseMaterial3D.CULL_DISABLED; _figur = form(st.commit(), s, Vector3.ZERO)
	_linie(1.0, Color("2c1a0f"), 0.014, 0.003); _gold.restart(); klang.emit("chop", 1.4); klang.emit("anvil", 1.6)
	_wort = "Wunderschön! Es kommt gerahmt in den Raum" if guete() >= 0.85 else "Ausgesägt!"

func zug() -> Array: return [kurve.sample_baked(minf(weg + _tempo * 0.09, kurve.get_baked_length())), false]
