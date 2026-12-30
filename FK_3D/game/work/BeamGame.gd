extends WorkGame
## Bauen: Balken einpassen. BauNageln (2) und BauWind (4) bauen darauf auf. Der Balken hängt am Kran und pendelt. Ablassen, wenn er genau über der Lücke hängt.

const BREIT: float = 0.46                       # Länge eines Balkens
const REIHE: float = 0.115
const SEITE: float = 0.72                       # halbe Breite der Wand
const OBEN: float = 1.22
var anzahl: int = 7
var luecke: float = 0.0
var kran: float = 0.0
var pendel: float = 0.0                         # Ausschlag
var _pv: float = 0.0
var _v: float = 0.0
var _wurf: float = 0.0                          # dort wurde losgelassen
var _nr: int = 0
var _punkte: float = 0.0
var _faellt: float = -1.0
var _pause: float = 0.0
var _balken: Node3D = null
var _haken: Node3D = null
var _seil: MeshInstance3D = null
var _staub: CPUParticles3D = null
var _wort: String = "Über die Lücke fahren"

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.62, 0.0); feld_kamera = Vector3(0.0, 0.95, 1.85)

func hilfe() -> String: return "Maus oder Pfeiltasten: Kran fahren. Auspendeln lassen, dann mit [E] ablassen"
func meldung() -> String: return "%s   (%d von %d)" % [_wort, mini(_nr + 1, anzahl), anzahl]
func verlauf() -> float: return maxf(zeit / dauer, float(_nr) / anzahl)
func guete() -> float: return clampf(_punkte / anzahl, 0.0, 1.0)

func balken_x() -> float: return kran + pendel
func _y() -> float: return 0.06 + _nr * REIHE

func aufbauen() -> void:
	dauer = 32.0; anzahl = maxi(3, roundi(7.0 * kurz))
	teil("Rahmen")
	_haken = teil("Haken")
	var s := CylinderMesh.new(); s.top_radius = 0.009; s.bottom_radius = 0.009; s.height = 1.0; s.radial_segments = 6
	_seil = form(s, stoff(Color("4a3a33")), Vector3.ZERO)
	_staub = funken(Color("ddb27c"), Vector3.ZERO, 16, 0.022); _staub.one_shot = true; _staub.explosiveness = 0.95
	_neuer()

func _stueck(x0: float, x1: float) -> void:
	if x1 - x0 < 0.02: return
	var b: Node3D = teil("Balken"); b.position = Vector3((x0 + x1) * 0.5, _y(), 0.0); b.scale = Vector3((x1 - x0) / BREIT, 1.0, 1.0)

func _neuer() -> void:
	var alt: float = luecke
	while absf(luecke - alt) < 0.14: luecke = zufall.randf_range(-0.42, 0.42)
	_stueck(-SEITE, luecke - BREIT * 0.5 - 0.012); _stueck(luecke + BREIT * 0.5 + 0.012, SEITE)
	_balken = teil("Balken"); _pv += zufall.randf_range(-0.35, 0.35); _faellt = -1.0

func schritt(dt: float) -> void:
	var alt: float = kran
	kran = lerpf(kran, zeiger.x * 0.62, minf(1.0, dt * 4.5))
	var v: float = (kran - alt) / maxf(dt, 0.001)
	_pv += (-24.0 * pendel - 1.9 * _pv) * dt - (v - _v) * 0.30           # Anfahren und Bremsen bringt ihn ins Pendeln
	_v = v; pendel = clampf(pendel + _pv * dt, -0.3, 0.3)
	var y: float = OBEN - 0.16
	if _balken != null:
		if _faellt >= 0.0:
			_faellt += dt * 5.0; y = lerpf(OBEN - 0.16, _y(), minf(1.0, _faellt * _faellt))
			_balken.position.y = y
			if _faellt >= 1.0: _landen()
		else:
			_balken.position = Vector3(balken_x(), y, 0.0); _balken.rotation.z = -pendel * 0.9
			if gedrueckt: _faellt = 0.0; _wurf = balken_x(); _balken.rotation.z = 0.0
	_haken.position = Vector3(balken_x(), OBEN - 0.09, 0.0) if _faellt < 0.0 else Vector3(kran, OBEN - 0.05, 0.0)
	var a := Vector3(kran, 1.75, 0.0); var b: Vector3 = _haken.position + Vector3(0, 0.05, 0)
	_seil.position = (a + b) * 0.5; _seil.scale = Vector3(1, a.distance_to(b), 1); _seil.rotation.z = atan2(a.x - b.x, b.y - a.y) + PI
	if _balken == null:
		_pause -= dt
		if _pause <= 0.0:
			if _nr >= anzahl: fertig = true
			else: _neuer()

func _landen() -> void:
	var d: float = _wurf - luecke
	var q: float = clampf(1.0 - (absf(d) - 0.018 * leicht) / (0.10 * leicht), 0.0, 1.0)
	_punkte += q; _faellt = -1.0; _staub.position = Vector3(_wurf, _y() + 0.05, 0.05); _staub.restart()
	if q > 0.0:
		_balken.position = Vector3(luecke + d * 0.4, _y(), 0.02 * (1.0 - q)); _balken.rotation.z = signf(d) * 0.10 * (1.0 - q)
		_wort = "Passt genau!" if q > 0.9 else "Sitzt etwas schief"; klang.emit("hammer", 1.0 + 0.3 * q)
	else:
		_wort = "Daneben!"; klang.emit("chop", 0.6)
		var n: Node3D = _balken; werfen(n, Vector3(_wurf + 0.2, -0.2, 0.7), 0.25, 0.5, n.queue_free)
		bewegung().tween_property(n, "rotation:z", 2.0, 0.5)
	_balken = null; _nr += 1; _pause = 0.3
