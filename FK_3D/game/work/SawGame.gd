extends WorkGame
## Bretter: An der Linie sägen. Das Brett läuft von selbst ins Blatt, man schiebt es seitlich so, dass die Kreidelinie genau aufs Blatt trifft.

const LANG: float = 2.2
const SCHNITT_X: float = -0.40                  # Vorderkante des Sägeblatts
const WEG: float = 0.19                         # so weit lässt sich das Brett schieben
var anzahl: int = 3
var _nr: int = 0
var _s: float = -0.5                            # Schnittweg im aktuellen Brett (negativ = Anlauf)
var _brett: Node3D = null
var _spur: MeshInstance3D = null
var _punkte: PackedVector3Array = []
var _k: Array = []                              # Schwingungen der Linie
var _summe: float = 0.0
var _mess: float = 0.0
var _abstand: float = 0.0
var _spaene: CPUParticles3D = null
var _laut: float = 0.0
var _z: float = 0.0

func hilfe() -> String: return "Maus oder Pfeiltasten: Brett schieben, bis die Kreidelinie aufs Sägeblatt trifft"
func meldung() -> String:
	if _s < 0.0: return "Brett %d von %d" % [mini(_nr + 1, anzahl), anzahl]
	return "Genau auf der Linie!" if _abstand < 0.018 * leicht else ("Knapp daneben" if _abstand < 0.05 * leicht else "Zurück zur Linie!")

func verlauf() -> float: return clampf((_nr + maxf(0.0, _s) / LANG) / anzahl, 0.0, 1.0)

func guete() -> float: return clampf(_summe / maxf(0.001, _mess), 0.0, 1.0) if _mess > 0.0 else 0.0

func aufbauen() -> void:
	anzahl = maxi(1, roundi(3.0 * kurz)); dauer = 60.0            # endet mit dem letzten Brett
	_spaene = funken(Color("ddb27c"), Vector3(SCHNITT_X, 0.07, 0.0), 30, 0.016)
	_spaene.direction = Vector3(-0.6, 1.0, 0.0)
	_neues_brett()

## Seitliche Lage der Linie an der Stelle s
func linie(s: float) -> float:
	var y: float = 0.0
	for w in _k: y += float(w[0]) * sin(s * float(w[1]) + float(w[2]))
	return clampf(y, -0.15, 0.15) * smoothstep(0.0, 0.35, s + 0.12)

## Hierauf soll das Blatt treffen. Die Fassung mit den Nägeln weicht hier von der Linie ab.
func soll(s: float) -> float: return linie(s)

func _band(b: float, c: Color, f: Callable, eltern: Node3D, hoch: float) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 61:
		var s: float = LANG * i / 60.0; var z: float = f.call(s)
		for v in [-b, b]: st.set_normal(Vector3.UP); st.add_vertex(Vector3(LANG * 0.5 - s, hoch, z + v))
	var m: StandardMaterial3D = stoff(c, 0.5); m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return form(st.commit(), m, Vector3.ZERO, eltern)

func _neues_brett() -> void:
	_k = [[zufall.randf_range(0.085, 0.115), zufall.randf_range(2.4, 3.4), zufall.randf_range(0.0, TAU)],
		[zufall.randf_range(0.025, 0.045), zufall.randf_range(4.5, 6.5), zufall.randf_range(0.0, TAU)]]
	_s = -0.5; _punkte = []
	_brett = Node3D.new(); add_child(_brett)
	teil("Brett", _brett).scale = Vector3(LANG, 1.0, 1.0)
	_band(0.0075, Color("fdf8ea"), linie, _brett, 0.0565)
	var m: StandardMaterial3D = stoff(Color("3a2415")); m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_spur = form(ArrayMesh.new(), m, Vector3.ZERO, _brett)
	_stellen()

func _stellen() -> void:
	_brett.position = Vector3(SCHNITT_X + _s - LANG * 0.5, 0.0, _z)

func schritt(dt: float) -> void:
	_z = lerpf(_z, zeiger.x * WEG, minf(1.0, dt * 9.0))              # das Brett ist schwer und folgt etwas träge
	_s += dt * (0.34 if _s > 0.0 else 0.55)
	_stellen()
	var schneidet: bool = _s > 0.0 and _s < LANG
	_spaene.emitting = schneidet
	if schneidet:
		_abstand = absf(_z + soll(_s))
		_summe += dt * clampf(1.0 - (_abstand - 0.015 * leicht) / (0.055 * leicht), 0.0, 1.0); _mess += dt
		_punkte.append(Vector3(LANG * 0.5 - _s, 0.058, -_z))
		_spur_zeichnen()
		_laut -= dt
		if _laut <= 0.0: _laut = 1.05; klang.emit("saw", 1.0 - _abstand * 1.5)
	elif _s >= LANG + 0.25:
		_nr += 1
		var weg: Node3D = _brett
		var tw: Tween = bewegung(); tw.tween_property(weg, "position:x", weg.position.x + 1.6, 0.6); tw.tween_callback(weg.queue_free)
		klang.emit("hammer", 1.2)
		if _nr >= anzahl: fertig = true
		else: _neues_brett()

func _spur_zeichnen() -> void:
	if _punkte.size() < 2 or _punkte.size() % 3 != 0: return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p in _punkte:
		for v in [-0.006, 0.006]: st.set_normal(Vector3.UP); st.add_vertex(p + Vector3(0, 0, v))
	_spur.mesh = st.commit()
