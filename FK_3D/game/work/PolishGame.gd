extends WorkGame
## Statue: die goldene Tafel putzen. Auf einem Fleck bleiben und kräftig reiben, sonst trocknet er wieder an. Und auf die Vögel achten.

const HB: float = 0.56                          # halbe Breite und Höhe der Tafel
const HH: float = 0.31
const NAH: float = 0.115
const WEG: float = 0.45                         # so viele Meter reiben je Fleck
var flecken: Array = []                         # {"p", "rest": 1..0, "n"}
var geputzt: int = 0
var gesamt: int = 18
var _anfang: int = 13
var _gekommen: int = 0
var _bis_vogel: float = 4.0
var _pos: Vector2 = Vector2.ZERO
var _tuch: Node3D = null
var _glanz: CPUParticles3D = null
var _laut: float = 0.0
var _wort: String = "Da glänzt ja gar nichts mehr"

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.0, 0.0); feld_kamera = Vector3(0.0, 0.22, 1.45); feld_breite = 0.7; feld_hoehe = 0.86; tasten_tempo = 1.0

func hilfe() -> String: return "Maus oder Pfeiltasten: auf einem Fleck hin und her reiben, bis er weg ist, dann zum nächsten"
func meldung() -> String: return "%s   %d von %d blank" % [_wort, geputzt, gesamt]
func verlauf() -> float: return maxf(zeit / dauer, float(geputzt) / gesamt)
func guete() -> float: return clampf(float(geputzt) / (gesamt * 0.94), 0.0, 1.0)
func zeiger_fuer(p: Vector2) -> Vector2: return Vector2(p.x / HB, p.y / HH)

func aufbauen() -> void:
	dauer = 34.0; gesamt = maxi(8, roundi(18.0 * kurz)); _anfang = roundi(gesamt * 0.72); teil("Plakette")
	if im_freien:                                                        # Sockel unter der Tafel
		var b := BoxMesh.new(); b.size = Vector3(1.02, 0.44, 0.22); form(b, stoff(Color("b5a999")), Vector3(0, -0.66, -0.09))
	_tuch = teil("Putztuch"); _tuch.rotation.x = PI * 0.5
	_glanz = funken(Color("fff2a8"), Vector3.ZERO, 18, 0.016); _glanz.one_shot = true; _glanz.explosiveness = 0.9; _glanz.gravity = Vector3(0, -0.6, 0)
	for i in _anfang: _fleck(false)

func _fleck(vogel: bool) -> void:
	var p := Vector2.ZERO
	for v in 30:
		p = Vector2(zufall.randf_range(-HB, HB), zufall.randf_range(-HH, HH)) * 0.92
		if flecken.all(func(f): return (f["p"] as Vector2).distance_to(p) > 0.19): break
	var n := Node3D.new(); add_child(n); n.position = Vector3(p.x, p.y, 0.012); _gekommen += 1
	for i in 3:
		var c := CylinderMesh.new(); c.top_radius = [0.075, 0.050, 0.040][i]; c.bottom_radius = c.top_radius; c.height = 0.004 + 0.002 * i; c.radial_segments = 14
		var m: MeshInstance3D = form(c, stoff(Color("f7f3ea") if vogel else [Color("6d7a4a"), Color("7a5236"), Color("5d6b45")][_gekommen % 3], 0.0, true), Vector3([0.0, 0.055, -0.045][i], [0.0, 0.035, -0.045][i], 0.0), n); m.rotation.x = PI * 0.5
		(m.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	flecken.append({"p": p, "rest": 1.0, "n": n})
	if vogel: _wort = "Platsch! Ein Vogel"; klang.emit("splash", 1.8); n.scale = Vector3.ONE * 0.1; create_tween().tween_property(n, "scale", Vector3.ONE, 0.15)

func schritt(dt: float) -> void:
	var neu: Vector2 = Vector2(zeiger.x * HB, zeiger.y * HH); var strich: float = minf(neu.distance_to(_pos), 2.4 * dt); _pos = neu; _laut -= dt      # schneller als 2,4 m/s putzt niemand
	_tuch.position = Vector3(_pos.x, _pos.y, 0.022); _tuch.rotation.z = lerpf(_tuch.rotation.z, 0.25 * sin(zeit * 9.0) if strich > 0.002 else 0.0, minf(1.0, dt * 8.0))
	var dran: Dictionary = {}; var best: float = NAH * leicht
	for f in flecken:
		var d: float = (f["p"] as Vector2).distance_to(_pos)
		if d < best: best = d; dran = f
	for f in flecken:
		if f == dran: f["rest"] = float(f["rest"]) - strich / WEG
		else: f["rest"] = minf(1.0, float(f["rest"]) + dt * 0.9)
		for m in (f["n"] as Node3D).get_children(): ((m as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = clampf(0.15 + 0.85 * float(f["rest"]), 0.0, 1.0)
	if not dran.is_empty():
		if strich > 0.004 and _laut <= 0.0: _laut = 0.22; klang.emit("rustle", 1.3)
		if float(dran["rest"]) <= 0.0:
			flecken.erase(dran); (dran["n"] as Node3D).queue_free(); geputzt += 1; _wort = "Blitzblank!"; klang.emit("anvil", 2.2); _glanz.position = Vector3(_pos.x, _pos.y, 0.06); _glanz.restart()
	_bis_vogel -= dt
	if _gekommen < gesamt and (_bis_vogel <= 0.0 or flecken.is_empty()): _bis_vogel = 3.6; _fleck(true)
	if geputzt >= gesamt: fertig = true
