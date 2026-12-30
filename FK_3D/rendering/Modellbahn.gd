class_name Modellbahn
extends Node3D
## Modellbahn auf dem Tisch im Maschinenraum des Frettchenbaums (v16.51): fährt die echten Linien der Kolonie nach, mit ihren Farben und Halten.
## Gibt es noch keine Linie, dreht ein Zug auf einem Oval seine Runden.

const HALB: float = 1.48                        # so weit reichen die Gleise von der Mitte des Tischs
const TEMPO: Array = [0.35, 0.7, 1.2]

var an: bool = false
var _zuege: Array = []                          # [Kurve, Weg, Wagen (Knoten), hin und her?]
var _stand: String = "-"
var _warten: float = 0.0
var _gang: int = 0
var _t: float = 0.0

func schneller() -> void: _gang = (_gang + 1) % TEMPO.size()

func _linien_stand() -> String:
	var s: String = "%d" % RailSys.rails.size()
	for id in RailSys.lines: s += "|%s%s" % [id, (RailSys.lines[id] as Dictionary)["stops"]]
	return s

func _process(dt: float) -> void:
	if not an: return
	_warten -= dt
	if _warten <= 0.0:
		_warten = 2.0
		if _stand != _linien_stand(): _stand = _linien_stand(); _bauen()
	_t += dt
	for z in _zuege:
		z[1] = float(z[1]) + dt * float(TEMPO[_gang])
		var k: Curve3D = z[0]; var l: float = k.get_baked_length(); var wagen: Array = z[2]
		for i in wagen.size():
			var w: float = fposmod(float(z[1]) - i * 0.21, l)
			var p: Vector3 = k.sample_baked(w); var q: Vector3 = k.sample_baked(fposmod(w + 0.05, l))
			var n: Node3D = wagen[i]; n.position = p + Vector3.UP * 0.02
			if p.distance_squared_to(q) > 0.000001: n.rotation.y = atan2(q.x - p.x, q.z - p.z)

func _bauen() -> void:
	for c in get_children(): c.queue_free()
	_zuege = []
	var wege: Array = []                                                 # [Punkte, Farbe, Halte]
	for id in RailSys.lines:
		var halte: Array = (RailSys.lines[id] as Dictionary)["stops"]
		if wege.size() >= 3 or halte.size() < 2 or not RailSys.meine_linie(int(id)): continue
		var punkte: Array = []; var bhf: Array = []; var ganz: bool = true
		for i in halte.size():
			var weg: Array = RailSys.find_path(int(halte[i]), int(halte[(i + 1) % halte.size()]))
			if weg.is_empty(): ganz = false; break
			bhf.append(Vector2(RailSys.key_vec(int(halte[i]))))
			for k in weg:
				var v := Vector2(RailSys.key_vec(int(k)))
				if punkte.is_empty() or punkte[-1] != v: punkte.append(v)
		if ganz and punkte.size() > 2: wege.append([punkte, RailSys.line_color(int(id)), bhf])
	if wege.is_empty():
		var oval: Array = []
		for i in 28: oval.append(Vector2(cos(TAU * i / 28.0) * 1.35, sin(TAU * i / 28.0) * 0.95))
		wege.append([oval, Color(0.80, 0.22, 0.16), [Vector2(0, 0.95), Vector2(0, -0.95)]])
	var r := Rect2(wege[0][0][0], Vector2.ZERO)
	for w in wege:
		for v in w[0]: r = r.expand(v)
	var mitte: Vector2 = r.get_center(); var g: float = HALB / maxf(0.5, r.size.length() * 0.5)
	var gelegt: Dictionary = {}
	var schwelle: Array = []; var schiene: Array = []
	for w in wege:
		var k := Curve3D.new(); k.bake_interval = 0.04; var alle: Array = w[0]; var n: int = alle.size()
		if alle[0] == alle[n - 1]: n -= 1
		for i in n + 1:                                                  # Ecken abrunden: durch die Mitte jeder Strecke, Knick als Griff
			var a: Vector2 = alle[i % n]; var b: Vector2 = alle[(i + 1) % n]; var m: Vector2 = ((a + b) * 0.5 - mitte) * g
			var a2: Vector2 = ((a - mitte) * g - m) * 0.55; var b2: Vector2 = ((b - mitte) * g - m) * 0.55
			k.add_point(Vector3(m.x, 0, m.y), Vector3(a2.x, 0, a2.y), Vector3(b2.x, 0, b2.y))
		var l: float = k.get_baked_length()
		if l < 0.5: continue
		for i in int(l / 0.07):
			var p: Vector3 = k.sample_baked(i * 0.07); var q: Vector3 = k.sample_baked(minf(l, i * 0.07 + 0.03))
			var feld := Vector2i(roundi(p.x / 0.05), roundi(p.z / 0.05))
			if gelegt.has(feld) or p.is_equal_approx(q): continue                # hin und zurück auf demselben Gleis: nur einmal legen
			gelegt[feld] = true
			var dreh := Basis(Vector3.UP, atan2(q.x - p.x, q.z - p.z))
			schwelle.append(Transform3D(dreh.scaled_local(Vector3(0.115, 0.010, 0.028)), p + Vector3.UP * 0.005))
			for s in [-0.034, 0.034]: schiene.append(Transform3D(dreh.scaled_local(Vector3(0.010, 0.012, 0.078)), p + dreh.x * float(s) + Vector3.UP * 0.016))
		for h in w[2]: _bahnhof(((h as Vector2) - mitte) * g, w[1])
		_zuege.append([k, 0.0, _zug(w[1])])
	_reihe(schwelle, Color(0.36, 0.23, 0.14)); _reihe(schiene, Color(0.62, 0.64, 0.68))
	for i in 9:                                                          # Bäumchen, wo kein Gleis liegt
		var o := Vector3(cos(i * 2.4) * (0.35 + 0.15 * i), 0, sin(i * 2.4) * (0.35 + 0.15 * i)); var frei: bool = true
		for t in schwelle: frei = frei and (t as Transform3D).origin.distance_to(o) > 0.16
		if frei: _teil(self, Vector3(0.03, 0.07, 0.03), o + Vector3.UP * 0.035, Color(0.40, 0.26, 0.16)); _teil(self, Vector3(0.12, 0.16, 0.12), o + Vector3.UP * 0.14, Color(0.20, 0.46, 0.22), true)
	_ebene(self)

func _ebene(n: Node) -> void:
	if n is VisualInstance3D: DoorPortal.auf_ebene(n as VisualInstance3D, InteriorRoom.EBENE)
	for c in n.get_children(): _ebene(c)

static func _farbe(f: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = f; m.roughness = 0.6
	return m

func _teil(an_: Node3D, g: Vector3, o: Vector3, f: Color, rund: bool = false) -> void:
	var n: PrimitiveMesh
	if rund: n = SphereMesh.new(); (n as SphereMesh).radius = 0.5; (n as SphereMesh).height = 1.0; (n as SphereMesh).radial_segments = 10; (n as SphereMesh).rings = 5
	else: n = BoxMesh.new()
	n.material = _farbe(f)
	var i := MeshInstance3D.new(); i.mesh = n; i.position = o; i.scale = g; an_.add_child(i)

func _reihe(wo: Array, f: Color) -> void:
	var n := BoxMesh.new(); n.material = _farbe(f)
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = n; m.instance_count = wo.size()
	for i in wo.size(): m.set_instance_transform(i, wo[i])
	var x := MultiMeshInstance3D.new(); x.multimesh = m; add_child(x)

func _bahnhof(p: Vector2, f: Color) -> void:
	var n := Node3D.new(); var weg: Vector2 = p.normalized() * 0.17 if p.length() > 0.1 else Vector2(0.17, 0)
	n.position = Vector3(p.x + weg.x, 0, p.y + weg.y); n.rotation.y = atan2(-weg.x, -weg.y); add_child(n)
	_teil(n, Vector3(0.20, 0.11, 0.12), Vector3(0, 0.055, 0), Color(0.94, 0.86, 0.68))
	var d := PrismMesh.new(); d.material = _farbe(f)
	var i := MeshInstance3D.new(); i.mesh = d; i.scale = Vector3(0.25, 0.08, 0.17); i.position = Vector3(0, 0.15, 0); n.add_child(i)
	_teil(n, Vector3(0.04, 0.07, 0.01), Vector3(0, 0.035, 0.062), Color(0.36, 0.24, 0.16))

func _zug(f: Color) -> Array:
	var aus: Array = []
	for i in 3:
		var n := Node3D.new(); add_child(n); aus.append(n)
		_teil(n, Vector3(0.085, 0.03, 0.17), Vector3(0, 0.035, 0), Color(0.18, 0.16, 0.17))
		if i == 0:
			_teil(n, Vector3(0.07, 0.07, 0.10), Vector3(0, 0.085, 0.03), f); _teil(n, Vector3(0.085, 0.10, 0.06), Vector3(0, 0.10, -0.05), f.darkened(0.25))
			_teil(n, Vector3(0.025, 0.06, 0.025), Vector3(0, 0.145, 0.06), Color(0.18, 0.16, 0.17)); _teil(n, Vector3(0.03, 0.03, 0.02), Vector3(0, 0.09, 0.085), Color(1.0, 0.88, 0.5), true)
		else: _teil(n, Vector3(0.09, 0.07, 0.165), Vector3(0, 0.085, 0), f.lightened(0.25 if i == 1 else 0.45))
	return aus
