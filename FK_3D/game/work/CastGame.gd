extends WorkGame
## Eisenbarren: Gießen. Tiegel nach rechts kippen, dann läuft das Eisen. Die Form genau bis zum Strich füllen. Enge Stellen füllen sich schneller.

const SCHNAUZE: Vector3 = Vector3(0.0, 0.88, 0.02)
const TISCH: float = 0.0
const BREIT: float = 0.62
const HOCH: float = 0.46
const TIEF: float = 0.22
const SOCKEL: float = 0.05
const LAUF: float = 0.075                       # Fläche je Sekunde bei voll gekipptem Tiegel
const AB: float = 0.30                          # ab dieser Neigung läuft es
## Formen von unten nach oben: [halbe Breite, Höhe]. Barren, Glocke, Amboss, Flasche, Stufen
const FORMEN: Array = [[[0.20, 0.34]], [[0.24, 0.12], [0.16, 0.22]], [[0.12, 0.13], [0.23, 0.21]], [[0.23, 0.17], [0.07, 0.17]], [[0.22, 0.11], [0.15, 0.11], [0.08, 0.12]]]
var anzahl: int = 8
var neigung: float = 0.0
var stand: float = 0.0                          # Höhe des Eisens in der Form
var strich: float = 0.2
var _form: Array = []
var _nr: int = 0
var _punkte: float = 0.0
var _ruhe: float = 0.0
var _wechsel: float = 0.0
var _kasten: Node3D = null
var _schichten: Array = []
var _strahl: MeshInstance3D = null
var _tiegel: Node3D = null
var _buegel: Node3D = null
var _spritzer: CPUParticles3D = null
var _laut: float = 0.0
var _kisten: int = 0
var _wort: String = "Langsam nach rechts kippen"

func _init() -> void: blickpunkt = Vector3(0.0, 0.48, 0.0)

func hilfe() -> String: return "Maus oder Pfeiltasten nach rechts: gießen, nach links: aufhören. Genau bis zum hellen Strich"
func meldung() -> String: return "%s   Form %d von %d" % [_wort, mini(maxi(1, _nr), anzahl), anzahl]
func verlauf() -> float: return maxf(zeit / dauer, float(_nr - 1) / anzahl)
func guete() -> float: return clampf(_punkte / anzahl, 0.0, 1.0)
func giesst() -> bool: return neigung > AB
func bereit() -> bool: return _wechsel <= 0.0

func formen() -> Array: return FORMEN

func aufbauen() -> void:
	dauer = 38.0; anzahl = maxi(2, roundi(8.0 * kurz))
	_tiegel = teil("Tiegel"); _buegel = teil("Buegel")
	var z := CylinderMesh.new(); z.top_radius = 0.030; z.bottom_radius = 0.022; z.height = 1.0; z.radial_segments = 10
	_strahl = form(z, stoff(Color("f58a20"), 0.7), Vector3.ZERO); _strahl.visible = false
	_spritzer = funken(Color("ffd26a"), Vector3.ZERO, 14, 0.012); _spritzer.initial_velocity_max = 1.0; _spritzer.lifetime = 0.45
	_neue_form()

func hoehe_ganz() -> float:
	var h: float = 0.0
	for s in _form: h += float(s[1])
	return h

func halbe_breite(h: float) -> float:
	for s in _form:
		if h < float(s[1]): return float(s[0])
		h -= float(s[1])
	return float(_form[-1][0])

func _neue_form() -> void:
	var f: Array = formen()[0] if _nr == 0 else formen()[zufall.randi_range(0, formen().size() - 1)]
	while _nr > 0 and f == _form: f = formen()[zufall.randi_range(0, formen().size() - 1)]
	_nr += 1; _form = f; stand = 0.0; _ruhe = 0.0; _wechsel = 0.55; strich = hoehe_ganz() * zufall.randf_range(0.62, 0.92)
	_kasten = Node3D.new(); add_child(_kasten); _kasten.position = Vector3(1.55, TISCH, 0.0); _schichten = []
	var sand: StandardMaterial3D = stoff(Color("a8834f")); var holz: StandardMaterial3D = stoff(Color("9c6a42")); var dunkel: StandardMaterial3D = stoff(Color("3a2c27"))
	_klotz(Vector3(BREIT, SOCKEL, TIEF), Vector3(0, SOCKEL * 0.5, 0), sand)
	_klotz(Vector3(BREIT, HOCH, 0.03), Vector3(0, HOCH * 0.5, -TIEF * 0.5), dunkel)
	var y: float = SOCKEL
	for s in _form:
		var b: float = BREIT * 0.5 - float(s[0]); var h: float = float(s[1])
		for q in [-1.0, 1.0]: _klotz(Vector3(b, h, TIEF), Vector3(q * (float(s[0]) + b * 0.5), y + h * 0.5, 0), sand)
		_schichten.append(_klotz(Vector3(float(s[0]) * 2.0, h, TIEF * 0.62), Vector3(0, y, -0.01), stoff(Color("f07818"), 0.6))); y += h
	for q in [-1.0, 1.0]:                                                # Trichter oben bis zum Rand und Holzrahmen
		var w: float = BREIT * 0.5 - 0.11
		if y < HOCH: _klotz(Vector3(w, HOCH - y, TIEF), Vector3(q * (0.11 + w * 0.5), (HOCH + y) * 0.5, 0), sand)
		_klotz(Vector3(0.035, HOCH + 0.02, TIEF + 0.04), Vector3(q * (BREIT * 0.5 + 0.015), HOCH * 0.5, 0), holz)
	var hb: float = halbe_breite(strich)
	for q in [-1.0, 1.0]: _klotz(Vector3(0.075, 0.012, 0.012), Vector3(q * (hb + 0.045), SOCKEL + strich, TIEF * 0.5 + 0.006), stoff(Color("fff4c8"), 1.0))
	_klotz(Vector3(hb * 2.0, 0.006, 0.006), Vector3(0, SOCKEL + strich, TIEF * 0.5), stoff(Color(1.0, 0.96, 0.78, 0.65), 0.0, true))
	bewegung().tween_property(_kasten, "position:x", 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_fuellen()

func _klotz(g: Vector3, ort: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = g
	return form(b, m, ort, _kasten)

func _fuellen() -> void:
	var y: float = 0.0
	for i in _form.size():
		var h: float = float(_form[i][1]); var q: float = clampf((stand - y) / h, 0.0, 1.0); var n: MeshInstance3D = _schichten[i]
		n.visible = q > 0.001; n.scale.y = maxf(q, 0.001); n.position.y = SOCKEL + y + h * q * 0.5; y += h

func schritt(dt: float) -> void:
	_wechsel -= dt; _laut -= dt
	var ziel: float = clampf((zeiger.x + 0.15) / 1.15, 0.0, 1.0) if bereit() else 0.0
	neigung = lerpf(neigung, ziel, minf(1.0, dt * 6.5))
	_tiegel.position = SCHNAUZE; _tiegel.rotation.z = -neigung * 1.05
	_buegel.position = SCHNAUZE + Vector3(-0.30, -0.10, 0.0).rotated(Vector3.BACK, -neigung * 1.05)
	var fluss: float = maxf(0.0, neigung - AB) / (1.0 - AB) if bereit() else 0.0
	if fluss > 0.0:
		stand += fluss * LAUF * dt / (halbe_breite(stand) * 2.0); _ruhe = 0.0
		if _laut <= 0.0: _laut = 0.42; klang.emit("bubble", 0.7 + stand)
		_wort = "Es läuft" if stand < strich - 0.05 else ("Gleich da, zurückkippen!" if stand < strich else "Über dem Strich!")
	else: _ruhe += dt
	var unten: float = SOCKEL + stand
	_strahl.visible = fluss > 0.0; _strahl.position = Vector3(0.02, (SCHNAUZE.y + unten) * 0.5, 0.0); _strahl.scale = Vector3(0.4 + fluss, SCHNAUZE.y - unten, 0.4 + fluss)
	_spritzer.position = Vector3(0.02, unten + 0.02, 0.0); _spritzer.emitting = fluss > 0.0
	_fuellen()
	if not bereit(): return
	if stand > hoehe_ganz() + 0.02 or (stand > 0.02 and (gedrueckt or (_ruhe > 0.55 and ziel < 0.12 and stand > strich - 0.12))): _fertig()

func _fertig() -> void:
	var weg: float = absf(stand - strich) / leicht; var q: float = clampf(1.0 - (weg - 0.012) / 0.060, 0.0, 1.0); _punkte += q
	_wort = "Genau getroffen!" if q > 0.95 else ("Gut gegossen" if q > 0.6 else ("Zu voll" if stand > strich else "Zu wenig"))
	klang.emit("anvil", 0.8 + 0.5 * q)
	var k: Node3D = _kasten; var tw: Tween = bewegung(); tw.tween_property(k, "position:x", -1.7, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN); tw.tween_callback(k.queue_free)
	if q > 0.4: _barren()
	if _nr >= anzahl: fertig = true
	else: _neue_form()

## Fertiger Barren kommt rechts auf den Stapel
func _barren() -> void:
	var b := BoxMesh.new(); b.size = Vector3(0.24, 0.065, 0.11); var n: MeshInstance3D = form(b, stoff(Color("f07818"), 0.6), Vector3(0, 0.3, 0.1))
	werfen(n, Vector3(1.02 + 0.13 * (_kisten % 2), 0.035 + 0.068 * (_kisten / 2), 0.16), 0.30, 0.6); _kisten += 1
	var m: StandardMaterial3D = n.material_override; var t2: Tween = bewegung().set_parallel(); t2.tween_property(m, "albedo_color", Color("7f8a93"), 2.5); t2.tween_property(m, "emission_energy_multiplier", 0.0, 2.5)
