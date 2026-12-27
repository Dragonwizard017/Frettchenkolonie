extends WorkGame
## Holz: Faser lesen. Der Klotz hat einen tiefen Riss. Drehen, bis der Riss zur Axt zeigt, dann zuschlagen.

const WEITE: float = 1.75                       # so weit dreht der Zeiger den Klotz (Bogenmaß)
const OBEN: float = 0.34                        # Höhe der Schnittfläche
var anzahl: int = 8
var _nr: int = 0
var _riss: float = 0.0                          # Richtung des Risses im Klotz
var _dreh: float = 0.0                          # so weit ist der Klotz gedreht
var _punkte: float = 0.0
var _versuch: int = 0
var _pause: float = 0.0
var _klotz: Node3D = null
var _axt: Node3D = null
var _hieb: float = 0.0
var _spaene: CPUParticles3D = null
var _marken: Array = []
var _wort: String = "Such den tiefen Riss"

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.24, 0.0); feld_kamera = Vector3(0.30, 1.12, 0.92); feld_hoehe = 0.28

func hilfe() -> String: return "Maus oder Pfeiltasten: Klotz drehen, bis der dunkle Riss zwischen den Kerben liegt. [E]: zuschlagen"
func meldung() -> String: return "%s   (%d von %d)" % [_wort, mini(_nr + 1, anzahl), anzahl]
func verlauf() -> float: return maxf(zeit / dauer, float(_nr) / anzahl)
func guete() -> float: return clampf(_punkte / anzahl, 0.0, 1.0)

## Winkel zwischen Riss und Axt, 0 = passt genau
func abweichung() -> float: return absf(wrapf(_riss + _dreh, -PI * 0.5, PI * 0.5))

func unterbau() -> void: teil("Hackklotz")

func aufbauen() -> void:
	dauer = 27.0; anzahl = maxi(3, roundi(8.0 * kurz))
	for s in [-1.0, 1.0]:                                               # goldene Kerben: hier trifft die Axt
		var m := PrismMesh.new(); m.size = Vector3(0.05, 0.07, 0.02)
		var n: MeshInstance3D = form(m, stoff(Color("ffc15e"), 0.8), Vector3(0.0, OBEN + 0.02, s * 0.27)); n.rotation.x = -PI * 0.5 * s
		_marken.append(n)
	_axt = teil("Axt")
	_spaene = funken(Color("ddb27c"), Vector3(0, OBEN, 0), 22, 0.028); _spaene.one_shot = true; _spaene.explosiveness = 0.95
	_neuer_klotz()

func _neuer_klotz() -> void:
	_versuch = 0
	_klotz = Node3D.new(); add_child(_klotz); teil("Klotz", _klotz)
	_riss = zufall.randf_range(0.45, 1.35) * (1.0 if zufall.randf() < 0.5 else -1.0) - _dreh
	_strich(_riss, 0.35, 0.020, Color("3a2415"))
	for i in 2:                                                         # feine Risse führen in die Irre
		_strich(_riss + zufall.randf_range(0.5, 1.1) * (1.0 if i == 0 else -1.0), zufall.randf_range(0.15, 0.22), 0.007, Color("8a5a38"))
	_klotz.rotation.y = _dreh; _klotz.position.y = 0.5
	create_tween().tween_property(_klotz, "position:y", 0.0, 0.16)

func _strich(w: float, lang: float, breit: float, c: Color) -> void:
	var b := BoxMesh.new(); b.size = Vector3(breit, 0.008, lang)
	form(b, stoff(c), Vector3(0.0, OBEN + 0.002, 0.0), _klotz).rotation.y = w

func schritt(dt: float) -> void:
	_dreh = lerpf(_dreh, zeiger.x * WEITE, minf(1.0, dt * 7.0))         # der Klotz ist schwer und folgt träge
	_pause -= dt; _hieb = move_toward(_hieb, 0.0, dt * 3.6)
	if _klotz != null: _klotz.rotation.y = _dreh
	var schlag: float = sin(_hieb * PI)
	_axt.position = Vector3(0.0, OBEN + 0.34 - 0.30 * schlag, 0.10); _axt.rotation.x = 0.75 - 0.75 * schlag
	var passt: bool = _klotz != null and abweichung() < 0.09 * leicht
	for m in _marken: ((m as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 2.2 if passt else 0.6
	if _klotz == null:
		if _pause <= 0.0:
			if _nr >= anzahl: fertig = true
			else: _neuer_klotz()
	elif gedrueckt and _pause <= 0.0: _schlagen()

func _schlagen() -> void:
	_hieb = 1.0; _pause = 0.35; _versuch += 1; _spaene.restart()
	var q: float = clampf(1.0 - (abweichung() - 0.07 * leicht) / (0.26 * leicht), 0.0, 1.0)
	if q <= 0.15:
		_wort = "Quer zur Faser, die Axt klemmt"; klang.emit("hammer", 0.7)
		if _versuch < 2: return
	else:
		_punkte += q * (1.0 if _versuch == 1 else 0.5); klang.emit("chop", 0.9 + 0.3 * q)
		_wort = "Glatt gespalten!" if q > 0.85 else "Gespalten"
	_nr += 1; _pause = 0.42
	var alt: Node3D = _klotz; _klotz = null; alt.queue_free()
	for s in [-1.0, 1.0]:
		if q <= 0.15 and s < 0.0: continue
		var h: Node3D = teil("Scheit" if q > 0.15 else "Klotz"); h.position = Vector3(0.03 * s, 0.0, 0.0); h.rotation.y = 0.0 if s > 0.0 else PI
		werfen(h, Vector3(0.62 * s, -0.22, 0.10 * _nr - 0.4), 0.22, 0.5)
		create_tween().tween_property(h, "rotation:z", -1.5 * s, 0.5)
		var weg: Tween = create_tween(); weg.tween_interval(2.4); weg.tween_callback(h.queue_free)
