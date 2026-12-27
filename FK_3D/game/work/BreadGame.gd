extends WorkGame
## Brot: erst im Takt kneten (drücken, wenn der Ring den Teig berührt), dann drei Laibe im richtigen Moment aus dem Ofen holen.

const TAKT: float = 1.05
const OFEN: Vector3 = Vector3(0.0, 0.035, -0.92)
var schlaege: int = 8
var phase: int = 0                              # 0 = kneten, 1 = backen
var braeune: Array = [0.0, 0.0, 0.0]            # 1 = goldbraun, > 1.5 = verkohlt
var draussen: Array = [false, false, false]
var wahl: int = 1
var _tempo: Array = []
var _schlag: int = 0
var _t: float = 0.0
var _getroffen: bool = false
var _punkte: float = 0.0
var _laib_punkte: float = 0.0
var _teig: Node3D = null
var _ring: MeshInstance3D = null
var _ziel: MeshInstance3D = null
var _laibe: Array = []
var _haut: Array = []
var _marke: MeshInstance3D = null
var _mehl: CPUParticles3D = null
var _rauch: CPUParticles3D = null
var _stauch: float = 0.0
var _wort: String = "Im Takt kneten"
var _kam0: Transform3D = Transform3D()

func felder() -> Vector2i: return Vector2i(3, 0) if phase > 0 else Vector2i.ZERO
func hilfe() -> String:
	return "[E], wenn der Ring den Teig berührt" if phase == 0 else "Pfeiltasten: Laib wählen, [E]: herausholen, wenn er goldbraun ist"
func meldung() -> String: return _wort

func verlauf() -> float: return 0.5 * _schlag / schlaege if phase == 0 else 0.5 + 0.5 * minf(1.0, float(braeune.max()) / 1.75)

func guete() -> float: return clampf(0.45 * _punkte / float(schlaege) + 0.55 * _laib_punkte / 3.0, 0.0, 1.0)

func aufbauen() -> void:
	dauer = 60.0; schlaege = maxi(3, roundi(8.0 * kurz)); _kam0 = kamera
	_teig = teil("Teig")
	_ziel = ring(0.24, 0.012, Color("8cc16a"), Vector3(0, 0.02, 0))
	_ring = ring(0.24, 0.016, Color("ffc15e"), Vector3(0, 0.025, 0))
	_mehl = funken(Color("fff6e0"), Vector3(0, 0.05, 0), 26, 0.018); _mehl.one_shot = true; _mehl.explosiveness = 0.9
	for i in 3:
		_tempo.append([0.150, 0.215, 0.300][i] * zufall.randf_range(0.92, 1.08))
		var l: Node3D = teil("Laib"); l.position = OFEN + Vector3((i - 1) * 0.30, 0, 0); l.scale = Vector3.ONE * 0.86; l.visible = false
		var m: StandardMaterial3D = stoff(Color.WHITE)
		for n in l.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).material_override = m
		_laibe.append(l); _haut.append(m)
	_tempo.shuffle()
	_marke = ring(0.17, 0.014, Color("ffc15e"), OFEN); _marke.visible = false
	_rauch = funken(Color("55504c"), OFEN, 16, 0.05); _rauch.gravity = Vector3(0, 0.6, 0)

func schritt(dt: float) -> void:
	_stauch = move_toward(_stauch, 0.0, dt * 3.2)
	var gross: float = 0.85 + 0.35 * float(_schlag) / schlaege
	_teig.scale = Vector3(1.0 + 0.28 * _stauch, 1.0 - 0.45 * _stauch, 1.0 + 0.28 * _stauch) * gross
	if phase == 0: _kneten(dt)
	else: _backen(dt)

func _kneten(dt: float) -> void:
	_t += dt
	var q: float = _t / TAKT
	_ring.visible = not _getroffen; _ring.scale = Vector3.ONE * maxf(0.3, lerpf(2.4, 1.0, q))
	if gedrueckt and not _getroffen and q > 0.45:
		_getroffen = true
		var fehler: float = absf(_t - TAKT)
		var p: float = clampf(1.0 - (fehler - 0.05 * leicht) / (0.24 * leicht), 0.0, 1.0)
		_punkte += p; _stauch = 1.0; _mehl.restart()
		_wort = "Perfekt geknetet!" if p > 0.9 else ("Gut!" if p > 0.45 else ("Zu früh" if _t < TAKT else "Zu spät"))
		klang.emit("dig", 1.4 + 0.2 * p)
	if _t > TAKT + 0.28 * leicht:
		if not _getroffen: _wort = "Verpasst"
		_t -= TAKT; _t = maxf(_t, 0.0); _getroffen = false; _schlag += 1
		if _schlag >= schlaege: _in_den_ofen()

func _in_den_ofen() -> void:
	phase = 1; _wort = "Ab in den Ofen!"; _teig.visible = false; _ring.visible = false; _ziel.visible = false
	for l in _laibe: (l as Node3D).visible = true
	_marke.visible = true
	kamera = Transform3D(Basis(), Vector3(0.0, 0.42, -0.18)).looking_at(OFEN + Vector3(0, 0.05, 0), Vector3.UP)

func farbe(b: float) -> Color:
	if b < 1.0: return Color("f7ebcb").lerp(Color("d08a3c"), pow(b, 1.4))
	return Color("d08a3c").lerp(Color("2a1a12"), smoothstep(1.0, 1.7, b))

func _backen(dt: float) -> void:
	wahl = clampi(roundi(zeiger.x * 1.5) + 1, 0, 2)
	_marke.position = OFEN + Vector3((wahl - 1) * 0.30, 0.01, 0); _marke.visible = not draussen[wahl]
	var qualmt: bool = false
	for i in 3:
		if draussen[i]: continue
		braeune[i] = float(braeune[i]) + dt * float(_tempo[i])
		(_haut[i] as StandardMaterial3D).albedo_color = farbe(braeune[i])
		(_laibe[i] as Node3D).scale = Vector3.ONE * (0.72 + 0.18 * minf(1.0, float(braeune[i])))
		if float(braeune[i]) > 1.25: qualmt = true; _rauch.position = (_laibe[i] as Node3D).position
		if float(braeune[i]) > 1.75: _wort = "Verkohlt!"; _heraus(i, 0.0)
	_rauch.emitting = qualmt
	if gedrueckt and not draussen[wahl]:
		var p: float = clampf(1.0 - (absf(float(braeune[wahl]) - 1.0) - 0.07 * leicht) / (0.38 * leicht), 0.0, 1.0)
		_wort = "Goldbraun!" if p > 0.85 else ("Noch etwas blass" if float(braeune[wahl]) < 1.0 else "Etwas dunkel")
		_heraus(wahl, p)
	if draussen.min() == true and not fertig: fertig = true

func _heraus(i: int, p: float) -> void:
	draussen[i] = true; _laib_punkte += p
	werfen(_laibe[i], Vector3((i - 1) * 0.38, 0.0, -0.10), 0.25, 0.45)
	klang.emit("hammer" if p > 0.4 else "rustle", 1.3)
