extends WorkGame
## Weizen: Worfeln. Korn hochwerfen, wenn der Wind die Spreu wegträgt. Danach den Korb unter die fallenden Körner schieben.

const WEIT: float = 0.62
const HOCH: float = 0.95                        # so hoch fliegt das Korn
const FLUG: float = 1.05
const GUT_VON: float = 0.46                     # Wind in diesem Bereich trägt nur die Spreu weg
const GUT_BIS: float = 0.84
var anzahl: int = 9
var wind: float = 0.0
var wuerfe: int = 0
var landet: float = 0.0                         # hier kommt das Korn herunter
var _flug: float = -1.0
var _von: float = 0.0
var _windsumme: float = 0.0
var _punkte: float = 0.0
var _pause: float = 0.3
var _boen: Array = []                           # {"t", "stark", "breit"}
var korb_x: float = 0.0
var _korb: Node3D = null
var _band: Array = []
var _korn: MultiMeshInstance3D = null
var _streu: Array = []                          # Versatz je Korn
var _spreu: CPUParticles3D = null
var _blaetter: CPUParticles3D = null
var _haufen: Node3D = null
var _zeichen: MeshInstance3D = null
var _wort: String = "Auf den Wind achten"

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.72, 0.0); feld_kamera = Vector3(0.0, 1.10, 1.75)

func hilfe() -> String: return "[E] hochwerfen, wenn das Band waagrecht weht. Dann mit Maus oder Pfeiltasten unter das Korn"
func meldung() -> String: return "%s   Wurf %d von %d" % [_wort, mini(wuerfe + 1, anzahl), anzahl]
func verlauf() -> float: return maxf(zeit / dauer, float(wuerfe) / anzahl)
func guete() -> float: return clampf(_punkte / anzahl * 1.08, 0.0, 1.0)
func fliegt() -> bool: return _flug >= 0.0
func bereit() -> bool: return _flug < 0.0 and _pause <= 0.0

## Windstärke zu einem Zeitpunkt, Böen kommen und gehen
func wind_um(t: float) -> float:
	var w: float = 0.10 + 0.05 * sin(t * 1.7)
	for b in _boen: w += float(b["stark"]) * exp(-pow((t - float(b["t"])) / float(b["breit"]), 2.0))
	return w

func aufbauen() -> void:
	dauer = 34.0; anzahl = maxi(3, roundi(9.0 * kurz))
	var t: float = 1.6
	while t < 40.0:
		_boen.append({"t": t, "stark": zufall.randf_range(0.50, 0.62) if zufall.randf() < 0.72 else 1.05, "breit": zufall.randf_range(0.85, 1.1)}); t += zufall.randf_range(2.7, 3.3)
	_korb = teil("Worfel")
	var mast: Node3D = teil("Windmast"); mast.position = Vector3(-0.80, 0.0, -0.35)
	for i in 6:
		var b := BoxMesh.new(); b.size = Vector3(0.105, 0.075 - 0.006 * i, 0.008)
		_band.append(form(b, stoff(Color("cf4a3e") if i % 2 == 0 else Color("f3e7d0")), Vector3.ZERO))
	var k := SphereMesh.new(); k.radius = 0.013; k.height = 0.034; k.radial_segments = 6; k.rings = 3
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = k; m.instance_count = 110
	_korn = MultiMeshInstance3D.new(); _korn.multimesh = m; _korn.material_override = stoff(Color("e8b84a"), 0.12); _korn.layers = _ebene_jetzt; add_child(_korn)
	for i in 110: _streu.append(Vector3(zufall.randfn(0.0, 0.075), zufall.randf_range(-0.10, 0.10), zufall.randfn(0.0, 0.06)))
	_spreu = funken(Color("f4e3a8"), Vector3(0, HOCH, 0), 46, 0.016); _spreu.gravity = Vector3(0, -0.5, 0); _spreu.lifetime = 1.4; _spreu.initial_velocity_max = 0.5
	_blaetter = funken(Color("9fb95a"), Vector3(-1.3, 0.9, -0.5), 14, 0.03); _blaetter.lifetime = 2.2; _blaetter.gravity = Vector3(0, -0.15, 0)
	_blaetter.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _blaetter.emission_box_extents = Vector3(0.1, 0.5, 0.3); _blaetter.direction = Vector3.RIGHT; _blaetter.spread = 12.0; _blaetter.emitting = true
	_haufen = teil("Kornhaufen"); _haufen.position = Vector3(0.0, 0.0, -0.42); _haufen.scale = Vector3.ONE * 0.05
	var r := CylinderMesh.new(); r.top_radius = 0.17; r.bottom_radius = 0.17; r.height = 0.004
	_zeichen = form(r, stoff(Color(1.0, 0.85, 0.4, 0.45), 0.4, true), Vector3.ZERO); _zeichen.visible = false

func schritt(dt: float) -> void:
	wind = wind_um(zeit); _pause = maxf(0.0, _pause - dt)
	korb_x = lerpf(korb_x, zeiger.x * WEIT, minf(1.0, dt * 10.0))
	_korb.position = Vector3(korb_x, 0.34, 0.0); _korb.rotation.z = clampf((korb_x - zeiger.x * WEIT) * 0.5, -0.25, 0.25)
	_windband()
	_blaetter.speed_scale = 0.2 + wind * 1.6
	if gedrueckt and bereit():
		_flug = 0.0; _von = korb_x; _windsumme = 0.0; klang.emit("rustle", 1.3); _wort = "Hoch damit!"
		landet = clampf(_von + _mittel() * 0.75 - 0.22 + zufall.randf_range(-0.16, 0.16), -WEIT, WEIT)
	if _flug >= 0.0: _fliegen(dt)
	else: _im_korb()
	if wuerfe >= anzahl and _pause <= 0.0: fertig = true

## Mittlerer Wind, während das Korn in der Luft ist
func _mittel() -> float: return (wind_um(zeit) + 2.0 * wind_um(zeit + FLUG * 0.5) + wind_um(zeit + FLUG)) * 0.25

func _fliegen(dt: float) -> void:
	_flug += dt / FLUG; _windsumme += wind * dt / FLUG
	var q: float = minf(1.0, _flug); var x: float = lerpf(_von, landet, q * q); var y: float = 0.40 + 4.0 * HOCH * q * (1.0 - q)
	_spreu.position = Vector3(x, y, 0.0); _spreu.emitting = q > 0.15 and q < 0.85; _spreu.direction = Vector3(wind, 0.25, 0.0); _spreu.gravity = Vector3(wind * 2.6, -0.8, 0.0)
	_zeichen.visible = true; _zeichen.position = Vector3(landet, 0.02, 0.0)
	for i in _streu.size():
		var s: Vector3 = _streu[i]; var weit: float = 1.0 + 1.6 * sin(q * PI)
		_korn.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.FORWARD, i + _flug * 6.0), Vector3(x + s.x * weit, y + s.y * weit, s.z * weit)))
	if _flug >= 1.0: _landen()

func _landen() -> void:
	_flug = -1.0; wuerfe += 1; _pause = 0.35; _zeichen.visible = false; _spreu.emitting = false
	var w: float = _windsumme
	var sauber: float = clampf(1.0 - maxf(0.0, GUT_VON - w) * 3.2 / leicht, 0.0, 1.0) if w < GUT_BIS else clampf(1.0 - (w - GUT_BIS) * 3.0 / leicht, 0.0, 1.0)
	var fang: float = clampf(1.0 - maxf(0.0, absf(landet - korb_x) - 0.09 * leicht) / 0.16, 0.0, 1.0)
	_punkte += sauber * fang
	_haufen.scale = Vector3.ONE * lerpf(0.05, 1.0, sqrt(_punkte / anzahl))
	if fang < 0.3: _wort = "Daneben gefallen!"; klang.emit("rustle", 0.6)
	elif w < GUT_VON - 0.1: _wort = "Zu wenig Wind, noch voller Spreu"; klang.emit("rustle", 0.9)
	elif w > GUT_BIS + 0.1: _wort = "Der Wind hat Korn mitgenommen"; klang.emit("wind", 1.6)
	else: _wort = "Reines Korn!"; klang.emit("bubble", 1.6)

func _im_korb() -> void:
	for i in _streu.size():
		var s: Vector3 = _streu[i]
		_korn.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.FORWARD, i), Vector3(korb_x + s.x * 1.1, 0.385 + absf(s.y) * 0.18, s.z * 1.1)) if _pause <= 0.2 or wuerfe == 0 else Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3.ZERO))

## Das Band am Mast hängt schlaff, weht waagrecht (gut) oder flattert steil nach oben (zu viel)
func _windband() -> void:
	var p := Vector3(-0.80, 1.36, -0.35); var hub: float = lerpf(-1.45, 0.0, smoothstep(0.08, GUT_VON + 0.05, wind)) + smoothstep(GUT_BIS, GUT_BIS + 0.30, wind) * 0.75
	for i in _band.size():
		var a: float = hub + sin(zeit * (5.0 + 5.0 * wind) - i * 0.9) * (0.05 + 0.13 * wind)
		var r := Vector3(cos(a), sin(a), 0.0); var n: Node3D = _band[i]
		n.position = p + r * 0.05; n.rotation.z = a; p += r * 0.10
