extends WorkGame
## Fleisch: Ruhige Pfote am Bogen. Holzscheiben schwingen an Seilen. Wer den Zeiger ruhig führt, dessen Pfeil fliegt genau.

const WEIT: float = 1.15                        # so weit zur Seite lässt sich zielen
const TIEF: float = 0.62                        # Zielhöhe unten und oben
const HOCH: float = 1.55
const R: float = 0.21                           # Halbmesser einer Scheibe
const FLUG: float = 0.22                        # so lange fliegt der Pfeil
const BALKEN: float = 2.15                      # Höhe, an der die Seile hängen
var anzahl: int = 9
var scheiben: Array = []                        # {"n", "seil", "x", "l", "weit", "takt", "ph"}
var unruhe: float = 0.6                         # 0 = ganz ruhige Pfote
var geschossen: int = 0
var _punkte: float = 0.0
var _pfeil: Dictionary = {}                     # {"n", "t", "von", "nach"}
var _laden: float = 0.4
var _bogen: Node3D = null
var _pfeil_im_bogen: Node3D = null
var _zielring: MeshInstance3D = null
var _punkt: MeshInstance3D = null
var _spaene: CPUParticles3D = null
var _wort: String = "Ruhig zielen"

func _init() -> void:
	blickpunkt = Vector3(0.0, 1.08, 0.0); feld_kamera = Vector3(0.0, 1.15, 3.1)

func hilfe() -> String: return "Maus oder Pfeiltasten: zielen. Kurz stillhalten, bis der Ring klein ist, dann [E]"
func meldung() -> String: return "%s   Noch %d Pfeile" % [_wort, anzahl - geschossen]
func verlauf() -> float: return maxf(zeit / dauer, float(geschossen) / anzahl)
func guete() -> float: return clampf(_punkte / anzahl * 1.12, 0.0, 1.0)

func ziel() -> Vector2: return Vector2(zeiger.x * WEIT, lerpf(TIEF, HOCH, zeiger.y * 0.5 + 0.5))
func bereit() -> bool: return _laden <= 0.0 and _pfeil.is_empty() and geschossen < anzahl
## Mitte einer Scheibe in t Sekunden
func wo(s: Dictionary, t: float) -> Vector2:
	var a: float = float(s["weit"]) * sin((zeit + t) * float(s["takt"]) + float(s["ph"]))
	return Vector2(float(s["x"]) + sin(a) * float(s["l"]), BALKEN - cos(a) * float(s["l"]))

func aufbauen() -> void:
	dauer = 32.0; anzahl = maxi(3, roundi(9.0 * kurz))
	for i in 3: _neue(i)
	_bogen = teil("Bogen"); _pfeil_im_bogen = teil("Pfeil", _bogen)
	_zielring = ring(1.0, 0.07, Color(1.0, 0.95, 0.8, 0.85), Vector3.ZERO); _zielring.rotation.x = PI * 0.5
	var k := SphereMesh.new(); k.radius = 0.014; k.height = 0.028; k.radial_segments = 8; k.rings = 4
	_punkt = form(k, stoff(Color("cf4a3e"), 0.8, true), Vector3.ZERO)
	_spaene = funken(Color("ddb27c"), Vector3.ZERO, 22, 0.03); _spaene.one_shot = true; _spaene.explosiveness = 0.95

func _neue(i: int) -> void:
	var s: Dictionary = {"x": (i - 1) * 0.78, "l": zufall.randf_range(0.75, 1.30), "weit": zufall.randf_range(0.16, 0.30), "ph": zufall.randf_range(0.0, TAU)}
	s["takt"] = 1.9 / sqrt(float(s["l"]))
	s["n"] = teil("Scheibe")
	var z := CylinderMesh.new(); z.top_radius = 0.010; z.bottom_radius = 0.010; z.height = 1.0; z.radial_segments = 6
	s["seil"] = form(z, stoff(Color("d8bc86")), Vector3.ZERO)
	if i < scheiben.size(): scheiben[i] = s
	else: scheiben.append(s)

func schritt(dt: float) -> void:
	_laden = maxf(0.0, _laden - dt)
	unruhe = clampf(unruhe + (minf(tempo, 3.0) * 0.9 - 1.5 / leicht ** 0.5 * 0.9) * dt, 0.0, 1.0)
	for s in scheiben:
		var p: Vector2 = wo(s, 0.0); var a := Vector3(float(s["x"]), BALKEN, 0.0); var b := Vector3(p.x, p.y, 0.0)
		(s["n"] as Node3D).position = b; (s["n"] as Node3D).rotation.z = atan2(p.x - a.x, a.y - p.y)
		var seil: Node3D = s["seil"]; seil.position = (a + b) * 0.5; seil.scale = Vector3(1.0, a.distance_to(b), 1.0); seil.rotation.z = atan2(p.x - a.x, a.y - p.y)
	var z: Vector2 = ziel() + Vector2(sin(zeit * 2.3), cos(zeit * 3.1)) * 0.012
	_zielring.position = Vector3(z.x, z.y, 0.12); _zielring.scale = Vector3.ONE * (0.06 + 0.20 * unruhe); _punkt.position = Vector3(z.x, z.y, 0.13)
	var auge: Vector3 = kamera.origin
	_bogen.position = auge + Vector3(0.10 + z.x * 0.10, -0.30 + (z.y - 1.08) * 0.10, -0.62)
	_bogen.basis = Basis.looking_at(Vector3(z.x, z.y, 0.0) - _bogen.position, Vector3.UP); _bogen.rotate_object_local(Vector3.BACK, -0.30)
	_pfeil_im_bogen.visible = bereit(); _pfeil_im_bogen.position.z = 0.10
	if gedrueckt and bereit(): _schiessen(z)
	if not _pfeil.is_empty(): _fliegen(dt)
	elif geschossen >= anzahl and _laden <= 0.0: fertig = true

func _schiessen(z: Vector2) -> void:
	geschossen += 1
	var ab: Vector2 = Vector2.from_angle(zufall.randf_range(0.0, TAU)) * unruhe * 0.26
	var n: Node3D = teil("Pfeil"); var von: Vector3 = _bogen.position
	_pfeil = {"n": n, "t": 0.0, "von": von, "nach": Vector3(z.x + ab.x, z.y + ab.y, 0.03)}
	n.position = von; n.basis = Basis.looking_at((_pfeil["nach"] as Vector3) - von, Vector3.UP)
	unruhe = minf(1.0, unruhe + 0.35); klang.emit("rustle", 2.0)

func _fliegen(dt: float) -> void:
	_pfeil["t"] = float(_pfeil["t"]) + dt / FLUG
	var n: Node3D = _pfeil["n"]; var nach: Vector3 = _pfeil["nach"]
	n.position = (_pfeil["von"] as Vector3).lerp(nach, minf(1.0, float(_pfeil["t"])))
	if float(_pfeil["t"]) < 1.0: return
	_pfeil = {}; _laden = 0.45
	for i in scheiben.size():
		var s: Dictionary = scheiben[i]
		var d: float = wo(s, 0.0).distance_to(Vector2(nach.x, nach.y))
		if d > R * lerpf(1.0, leicht, 0.5): continue
		var q: float = clampf(1.15 - 0.75 * d / R, 0.4, 1.0)
		_punkte += q; _wort = "Mitten ins Herz der Scheibe!" if q > 0.9 else "Getroffen"
		klang.emit("chop", 1.0 + 0.4 * q); _spaene.position = nach + Vector3(0, 0, 0.05); _spaene.restart()
		var alt: Node3D = s["n"]; n.reparent(alt); (s["seil"] as Node).queue_free()
		werfen(alt, Vector3(alt.position.x, -0.3, 0.45), 0.25, 0.5, alt.queue_free)
		_neue(i); return
	_wort = "Knapp daneben" if unruhe < 0.8 else "Zu hastig gezielt"; klang.emit("pick", 0.7)
	n.position = nach + Vector3(0, 0, -0.45)
	create_tween().tween_callback(n.queue_free).set_delay(1.2)
