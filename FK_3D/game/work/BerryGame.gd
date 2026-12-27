extends WorkGame
## Beeren: Reif oder nicht. Vom Zweig fallen Beeren. Die reifen (rot und blau) in den Korb holen, den grünen ausweichen.

const WEIT: float = 0.66
const HOCH: float = 0.80
const REIF: Array = [Color("d8382f"), Color("3f5fc4")]
var anzahl: int = 30
var fallend: Array = []                         # {"n", "x", "y", "v", "reif", "warten"}
var gefangen: int = 0
var unreif: int = 0
var reife: int = 0                              # so viele reife gibt es insgesamt
var korb_x: float = 0.0
var _nr: int = 0
var _takt: float = 0.2
var _korb: Node3D = null
var _zweig: Node3D = null
var _blaetter: CPUParticles3D = null
var _plan: Array = []
var _wort: String = "Nur die roten und blauen!"
var _hopp: float = 0.0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.56, 0.0); feld_kamera = Vector3(0.0, 0.72, 1.45); feld_hoehe = 0.04

func hilfe() -> String: return "Maus oder Pfeiltasten: Korb bewegen. Reife Beeren fangen, grüne fallen lassen"
func meldung() -> String: return _wort
func verlauf() -> float: return float(_nr) / anzahl
func guete() -> float: return clampf((gefangen - 0.8 * unreif) / maxf(1.0, reife), 0.0, 1.0)

func aufbauen() -> void:
	dauer = 40.0; anzahl = maxi(8, roundi(30.0 * kurz))
	for i in anzahl:
		var r: bool = i % 5 not in [1, 3]                                # drei von fünf sind reif
		_plan.append(r)
		if r: reife += 1
	for i in range(anzahl - 1, 0, -1):
		var j: int = zufall.randi_range(0, i); var h: bool = _plan[i]; _plan[i] = _plan[j]; _plan[j] = h
	_zweig = teil("Zweig"); _zweig.position = Vector3(0, HOCH + 0.10, -0.03)
	_korb = teil("Korb")
	_blaetter = funken(Color("5c9443"), Vector3(0, HOCH, 0), 10, 0.035); _blaetter.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_blaetter.emission_box_extents = Vector3(0.6, 0.02, 0.05); _blaetter.gravity = Vector3(0, -0.9, 0); _blaetter.lifetime = 1.2
	_blaetter.initial_velocity_min = 0.0; _blaetter.initial_velocity_max = 0.2; _blaetter.emitting = true

func _neue() -> void:
	var r: bool = _plan[_nr]; _nr += 1
	var alt: float = 9.0 if fallend.is_empty() else float((fallend.back() as Dictionary)["x"])
	var x: float = zufall.randf_range(-WEIT, WEIT)
	if absf(x - alt) > 0.75: x = alt + signf(x - alt) * 0.75 if alt < 5.0 else x      # erreichbar bleiben
	var b := SphereMesh.new(); b.radius = 0.042; b.height = 0.084; b.radial_segments = 14; b.rings = 7
	var c: Color = REIF[zufall.randi_range(0, 1)] if r else Color("9ccf4a")
	var n: MeshInstance3D = form(b, stoff(c, 0.12), Vector3(x, HOCH, 0.03)); (n.material_override as StandardMaterial3D).roughness = 0.35
	fallend.append({"n": n, "x": x, "y": HOCH, "v": 0.0, "reif": r, "warten": 0.55})

func schritt(dt: float) -> void:
	korb_x = lerpf(korb_x, zeiger.x * WEIT, minf(1.0, dt * 11.0)); _hopp = move_toward(_hopp, 0.0, dt * 5.0)
	_korb.position = Vector3(korb_x, 0.03 * sin(_hopp * PI), 0.0); _korb.rotation.z = clampf((korb_x - zeiger.x * WEIT) * 0.6, -0.3, 0.3)
	_zweig.rotation.z = 0.03 * sin(zeit * 5.0) + 0.015 * sin(zeit * 13.0)
	_takt -= dt
	if _takt <= 0.0 and _nr < anzahl: _takt = 0.74; _neue()
	for b in fallend.duplicate():
		if float(b["warten"]) > 0.0:                                     # wackelt erst am Zweig
			b["warten"] = float(b["warten"]) - dt; (b["n"] as Node3D).position.x = float(b["x"]) + 0.012 * sin(zeit * 40.0); continue
		b["v"] = float(b["v"]) + dt * 1.25; b["y"] = float(b["y"]) - float(b["v"]) * dt
		(b["n"] as Node3D).position = Vector3(b["x"], b["y"], 0.03)
		if float(b["y"]) < 0.19 and float(b["y"]) > 0.02 and absf(float(b["x"]) - korb_x) < 0.135 * leicht: _fangen(b)
		elif float(b["y"]) < -0.05: _vorbei(b)
	if _nr >= anzahl and fallend.is_empty(): fertig = true

func _fangen(b: Dictionary) -> void:
	fallend.erase(b); _hopp = 1.0
	var n: Node3D = b["n"]
	if bool(b["reif"]): gefangen += 1; _wort = "%d reife Beeren" % gefangen; klang.emit("bubble", 1.9)
	else: unreif += 1; _wort = "Igitt, die war sauer!"; klang.emit("rustle", 0.6)
	n.reparent(_korb); n.position = Vector3(zufall.randf_range(-0.06, 0.06), 0.13 + 0.002 * minf(20.0, gefangen + unreif), zufall.randf_range(-0.05, 0.05))

func _vorbei(b: Dictionary) -> void:
	fallend.erase(b)
	if bool(b["reif"]): _wort = "Die war reif!"
	(b["n"] as Node).queue_free()
