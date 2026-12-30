extends Fassung
## Försterei auf Stufe 5: Der Sonnenbaum. Er wächst, während man ihn lenkt: von Sonnentropfen zu Sonnentropfen, vorbei an den Dornen.

const WEIT: float = 0.95
const TEMPO: float = 0.62                       # so schnell wächst er (m/s)
const SPITZE: float = 0.62
var x: float = 0.0
var hoch: float = 0.0
var ding: Array = []                            # {h, x, gut, n}
var gesammelt: int = 0
var gestochen: int = 0
var _vx: float = 0.0
var _weg: PackedVector2Array = []
var _stamm: MeshInstance3D = null
var _blaetter: Array = []
var _knospe: Node3D = null
var _glitzer: CPUParticles3D = null
var _baum: Node3D = null
var _ende: float = 0.0

func titel() -> String: return "Den Sonnenbaum ziehen"
func hilfe() -> String: return "Maus oder Pfeiltasten: Lenke die Spitze zu den goldenen Tropfen, vorbei an den Dornen"
func meldung() -> String: return _wort if _schluss >= 0.0 else "%s   %d Tropfen" % [_wort, gesammelt]
func guete() -> float: return clampf(float(gesammelt) / anzahl - 0.07 * gestochen, 0.0, 1.0)
func verlauf() -> float: return clampf(hoch / maxf(0.1, _ende), 0.0, 1.0)
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": false, "t": 9.0, "v": 9.0, "s": [
	["m", "Nach links und rechts: Die Spitze wächst in diese Richtung."],
	["s", "Sammle die goldenen Sonnentropfen. Die Spitze ist etwas träge, lenke also früh."],
	["s", "Rote Dornenkugeln bremsen den Baum. Wachs daran vorbei."]]}

func aufbauen() -> void:
	dauer = 60.0; blick(Vector3(0.0, 0.92, 2.0), Vector3(0.0, 0.78, 0.0)); _wort = "Er wächst!"; teil("Pflanztopf").position = Vector3(0, 0, 0); anzahl = menge(30, 8)
	var h: float = 1.15; var ph: float = zufall.randf_range(0, TAU); var alt: float = 0.0
	for i in anzahl:
		var ziel: float = clampf(0.85 * sin(h * 1.25 + ph) + 0.30 * sin(h * 2.9 + ph * 2.0), -WEIT, WEIT); alt += clampf(ziel - alt, -0.38, 0.38); ding.append({"h": h, "x": alt, "gut": true})
		if i % 3 == 2:                                                    # Dornen neben dem Weg, nie darauf
			var vor: Dictionary = ding[-2]; ding.append({"h": h - 0.23, "x": (alt + float(vor["x"])) * 0.5 + (0.36 if alt < 0.0 else -0.36), "gut": false})
		h += 0.46
	_ende = h + 0.3
	for d in ding: d["n"] = teil("Sonnentropfen" if d["gut"] else "Dornenkugel"); (d["n"] as Node3D).visible = false
	_stamm = form(ArrayMesh.new(), stoff(Color("7a5236")), Vector3.ZERO); _knospe = teil("Goldknospe"); _glitzer = splitter(Color("ffe08a"), Vector3.ZERO, 16, 0.018); _weg = [Vector2(0, 0)]

func schritt(dt: float) -> void:
	if _schluss >= 0.0: _baum.rotation.y += dt * 1.2; abschluss(dt, 2.6); return
	_vx = lerpf(_vx, zeiger.x * 1.25, minf(1.0, dt * 5.0)); x = clampf(x + _vx * dt, -1.05, 1.05); hoch += TEMPO * dt * (1.0 if _pause <= 0.0 else 0.45); _pause -= dt
	if _weg[-1].distance_to(Vector2(x, hoch)) > 0.05:
		_weg.append(Vector2(x, hoch))
		if _weg.size() % 4 == 0: var b: Node3D = teil("Rankenblatt"); b.set_meta("w", _weg[-1]); b.rotation.z = 0.8 if _weg.size() % 8 == 0 else -2.3; aufploppen(b); _blaetter.append(b)
	var ab: float = SPITZE - hoch if hoch > SPITZE - 0.215 else 0.215
	_knospe.position = Vector3(x, hoch + ab, 0.02); _knospe.rotation.z = -_vx * 0.5
	for b in _blaetter: var p: Vector2 = b.get_meta("w"); b.position = Vector3(p.x * smoothstep(0.16, 0.52, p.y + ab), p.y + ab, 0.0); b.visible = b.position.y > 0.24
	for d in ding:
		if d["n"] == null: continue
		var n: Node3D = d["n"]; var y: float = float(d["h"]) + ab; n.visible = y < 1.75 and y > 0.1; n.position = Vector3(d["x"], y, 0.0); n.rotation.y += dt * 2.0
		if Vector2(float(d["x"]) - x, float(d["h"]) - hoch).length() < (0.125 * leicht if d["gut"] else 0.10): _treffen(d)
		elif y < 0.30: n.queue_free(); d["n"] = null
	if Engine.get_process_frames() % 2 == 0: _zeichnen(ab)
	if hoch >= _ende: _fertig()

func _treffen(d: Dictionary) -> void:
	(d["n"] as Node).queue_free(); d["n"] = null
	if d["gut"]: gesammelt += 1; klang.emit("pick", 1.1 + 0.05 * (gesammelt % 8)); platzen(_glitzer, _knospe.position); _wort = "Sonnig!"; huepfer(_knospe, 1.25, 0.2)
	else: gestochen += 1; _pause = 0.5; klang.emit("rustle", 0.6); _wort = "Autsch, Dornen!"

func _zeichnen(ab: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var von: int = maxi(0, _weg.size() - 40)
	for i in range(von, _weg.size() + 1):
		var p: Vector2 = _weg[i] if i < _weg.size() else Vector2(x, hoch); var y: float = p.y + ab
		if y < 0.18: continue
		var b: float = lerpf(0.045, 0.014, clampf((y - 0.2) / 0.5, 0.0, 1.0))
		for v in [-b, b]: st.set_normal(Vector3(v * 12.0, 0, 1).normalized()); st.add_vertex(Vector3(p.x * smoothstep(0.16, 0.52, y) + v, y, 0))
	_stamm.mesh = st.commit(); (_stamm.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED

func _fertig() -> void:
	_schluss = 0.0; _stamm.visible = false; _knospe.visible = false
	for b in _blaetter: (b as Node3D).visible = false
	_baum = teil("Sonnenbaum"); _baum.position = Vector3(0, 0.20, 0); _baum.scale = Vector3.ONE * 1.7; aufploppen(_baum, 0.7); _glitzer.amount = 60; platzen(_glitzer, Vector3(0, 0.9, 0.2)); klang.emit("anvil", 1.6); klang.emit("rustle", 1.0)
	_wort = "Er trägt goldene Blätter und bleibt im Raum!" if guete() >= 0.85 else "Der Sonnenbaum ist gewachsen!"

func zug() -> Array:
	var z: float = 0.0
	for d in ding:
		if d["gut"] and d["n"] != null and float(d["h"]) > hoch + 0.02: z = d["x"]; break
	return [Vector2(clampf((z - x) * 5.0 - _vx * 0.5, -1, 1), 0), false]
