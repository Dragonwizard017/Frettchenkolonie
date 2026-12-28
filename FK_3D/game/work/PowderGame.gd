extends WorkGame
## Dynamit: Pulver abfüllen. Den vollen Löffel ruhig über die Flaschen zur Hülse tragen. Wackelt er zu sehr oder stößt er an, macht es Puff.

const FASS_X: float = -1.02
const HUELSEN: Array = [0.62, 0.86, 1.10]
const FLASCHEN_X: Array = [-0.42, 0.08]
const HOEHEN: Array = [0.32, 0.46, 0.62]        # Flasche, Kanne, große Kanne (Hindernis_1, Hindernis_2, 1,35-mal so groß)
const WEIT: float = 1.15
const TIEF: float = 0.38
const HOCH: float = 0.90
const RUHIG: float = 0.95                       # so schnell (m/s) darf man tragen
var ziel_zahl: int = 8
var ladung: float = 0.0                         # Pulver auf dem Löffel, 0..1
var wackeln: float = 0.0
var huelse: int = 1                             # dorthin
var fertige: int = 0
var ort: Vector2 = Vector2(FASS_X, 0.55)
var hindernis: Array = [0, 1]                   # Größe je Platz
var _punkte: float = 0.0
var _kippen: float = -1.0
var _schoepfen: float = 0.0
var _sperre: float = 0.0
var _loeffel: Node3D = null
var _haufen: MeshInstance3D = null
var _rohre: Array = []
var _dinge: Array = [null, null]
var _marke: MeshInstance3D = null
var _staub: CPUParticles3D = null
var _russ: CPUParticles3D = null
var _strahl: CPUParticles3D = null
var _wort: String = "Pulver schöpfen"

func _init() -> void:
	blickpunkt = Vector3(0.02, 0.40, 0.0)

func hilfe() -> String: return "Maus oder Pfeiltasten: Löffel führen. Links schöpfen, ruhig hinüber zur Hülse mit dem Ring, nirgends anstoßen"
func meldung() -> String: return "%s   Ruhe %d %%" % [_wort, roundi((1.0 - wackeln) * 100.0)]
func verlauf() -> float: return maxf(zeit / dauer, float(fertige) / ziel_zahl)
func guete() -> float: return clampf(_punkte / (ziel_zahl * 0.94), 0.0, 1.0)
func zeiger_fuer(p: Vector2) -> Vector2: return Vector2(p.x / WEIT, (p.y - TIEF) / (HOCH - TIEF) * 2.0 - 1.0)
func voll() -> bool: return ladung > 0.0 and _schoepfen <= 0.0

func aufbauen() -> void:
	dauer = 36.0; ziel_zahl = maxi(2, roundi(8.0 * kurz))
	teil("Pulverfass").position = Vector3(FASS_X, 0.0, 0.0)
	_loeffel = teil("Pulverloeffel")
	var k := SphereMesh.new(); k.radius = 0.085; k.height = 0.12; k.radial_segments = 14; k.rings = 7; _haufen = form(k, stoff(Color("3b3638")), Vector3(0, 0.005, 0), _loeffel)
	for i in HUELSEN.size(): _rohre.append(null); _neue_huelse(i)
	_marke = ring(0.115, 0.018, Color("ffd76a"), Vector3.ZERO)
	_staub = funken(Color("4a4446"), Vector3.ZERO, 14, 0.014); _staub.direction = Vector3.DOWN; _staub.spread = 25.0; _staub.initial_velocity_max = 0.5
	_strahl = funken(Color("4a4446"), Vector3.ZERO, 30, 0.018); _strahl.direction = Vector3.DOWN; _strahl.spread = 6.0; _strahl.lifetime = 0.35
	_russ = funken(Color("3a3436"), Vector3.ZERO, 46, 0.075); _russ.one_shot = true; _russ.explosiveness = 1.0; _russ.spread = 180.0; _russ.gravity = Vector3(0, 0.6, 0); _russ.lifetime = 1.1; _russ.initial_velocity_max = 1.1
	_umstellen()

func _neue_huelse(i: int) -> void:
	var n: Node3D = teil("Huelse"); n.position = Vector3(HUELSEN[i], 0.0, 0.0); _rohre[i] = n; n.scale = Vector3.ONE * 0.05
	create_tween().tween_property(n, "scale", Vector3.ONE, 0.25)

func _umstellen() -> void:                                               # nächste Hülse und andere Flaschen im Weg
	huelse = (huelse + zufall.randi_range(1, 2)) % 3
	var neu: Array = [zufall.randi_range(0, 2), zufall.randi_range(0, 2)]
	if neu == hindernis: neu[0] = (int(neu[0]) + 1) % 3
	hindernis = neu
	for i in 2:
		if _dinge[i] != null: (_dinge[i] as Node).queue_free()
		var n: Node3D = teil("Hindernis_%d" % (1 if hindernis[i] == 0 else 2)); n.position = Vector3(FLASCHEN_X[i], 0.0, 0.0)
		if hindernis[i] == 2: n.scale = Vector3.ONE * 1.35
		_dinge[i] = n

func schritt(dt: float) -> void:
	_sperre -= dt; tasten_tempo = 0.34 if ladung > 0.0 else 0.95
	var hin: Vector2 = Vector2(zeiger.x * WEIT, lerpf(TIEF, HOCH, (zeiger.y + 1.0) * 0.5))
	var vor: Vector2 = ort
	if _kippen < 0.0: ort = ort.lerp(hin, minf(1.0, dt * 11.0))
	var v: float = (ort - vor).length() / maxf(dt, 0.001)
	if voll() and _kippen < 0.0:
		wackeln = clampf(wackeln + (minf(1.6, maxf(0.0, v - RUHIG * leicht)) * 1.5 - (0.55 if v < RUHIG * leicht else 0.0)) * dt, 0.0, 1.0)
		if wackeln > 0.25: ladung = maxf(0.05, ladung - wackeln * wackeln * dt * 0.9)
		if wackeln >= 1.0: _puff("Zu wild geschüttelt!")
		elif _stoesst(): _puff("Angestoßen!")
	else: wackeln = move_toward(wackeln, 0.0, dt * 2.0)
	_staub.emitting = voll() and wackeln > 0.25; _staub.position = Vector3(ort.x, ort.y - 0.04, 0.0)
	if ladung <= 0.0 and _sperre <= 0.0:
		if absf(ort.x - FASS_X) < 0.17 and ort.y < 0.62: ladung = 1.0; _schoepfen = 0.28; klang.emit("dig", 1.4)
		else: _wort = "Pulver schöpfen, ganz links"
	if _schoepfen > 0.0:
		_schoepfen -= dt; ort = Vector2(FASS_X, 0.36 + 0.10 * absf(cos(_schoepfen / 0.28 * PI))); _wort = "Ruhig hinüber zum Ring"
	if voll() and _kippen < 0.0 and absf(ort.x - float(HUELSEN[huelse])) < 0.075 and ort.y < 0.62: _kippen = 0.32; klang.emit("rustle", 1.5)
	if _kippen >= 0.0:
		_kippen -= dt; ort = ort.lerp(Vector2(float(HUELSEN[huelse]) - 0.05, 0.42), minf(1.0, dt * 14.0))
		if _kippen < 0.0: _gefuellt()
	_strahl.emitting = _kippen >= 0.0 and _kippen < 0.25; _strahl.position = Vector3(float(HUELSEN[huelse]), 0.42, 0.0)
	_loeffel.position = Vector3(ort.x, ort.y, 0.0)
	_loeffel.rotation = Vector3(0.0, 0.0, (-1.1 * clampf((0.32 - _kippen) / 0.2, 0.0, 1.0) if _kippen >= 0.0 else 0.0) + wackeln * 0.45 * sin(zeit * 26.0))
	_haufen.visible = ladung > 0.02 and _schoepfen <= 0.10; _haufen.scale = Vector3(1.0, 0.35 + 0.75 * ladung, 1.0) * (0.55 + 0.45 * ladung)
	_marke.position = Vector3(float(HUELSEN[huelse]), 0.345 + 0.012 * sin(zeit * 6.0), 0.0); _marke.visible = ladung > 0.0

func _stoesst() -> bool:
	for i in 2:
		if absf(ort.x - float(FLASCHEN_X[i])) < 0.15 and ort.y < float(HOEHEN[hindernis[i]]) + 0.045: return true
	return false

func _puff(grund: String) -> void:
	_wort = grund + " Rußwolke!"; ladung = 0.0; wackeln = 0.0; _sperre = 0.35; _russ.position = Vector3(ort.x, ort.y, 0.05); _russ.restart(); klang.emit("hammer", 0.5); klang.emit("dook", 0.8)

func _wegwerfen(n: Node3D) -> void: werfen(n, Vector3(n.position.x + 0.1, 0.0, 1.3), 0.35, 0.5, n.queue_free)

func _gefuellt() -> void:
	var q: float = clampf(ladung * 1.05, 0.0, 1.0); _punkte += q; ladung = 0.0; fertige += 1; _sperre = 0.05
	_wort = "Prall gefüllt!" if q > 0.9 else "Etwas ist verschüttet"
	var n: Node3D = _rohre[huelse]; var d: Node3D = teil("Huelsendeckel", n); d.position = Vector3(0, 0.55, 0); create_tween().tween_property(d, "position:y", 0.30, 0.16)
	var tw: Tween = create_tween(); tw.tween_interval(0.22); tw.tween_callback(_wegwerfen.bind(n)); klang.emit("anvil", 1.5)
	_neue_huelse(huelse)
	if fertige >= ziel_zahl: fertig = true
	else: _umstellen()
