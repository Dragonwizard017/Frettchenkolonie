extends "res://game/work/SawGame.gd"
## Bretter ab Stufe 4: Zwei Blätter mit Dampf. Links und rechts schiebt das Brett, hoch und runter verstellt das zweite Blatt.

var _breit: float = 0.13                        # Abstand der Blätter
var _blatt: Node3D = null
var _q: Array = []
var _abstand2: float = 0.0
var _punkte2: PackedVector3Array = []
var _spur2: MeshInstance3D = null
var _dampf: CPUParticles3D = null

func titel() -> String: return "Mit zwei Blättern sägen"
func hilfe() -> String: return "Links und rechts: Brett auf die weiße Linie schieben. Hoch und runter: das zweite Blatt auf die blaue Linie stellen"
func meldung() -> String:
	if _s < 0.0: return super.meldung()
	var a: bool = _abstand < 0.03 * leicht; var b: bool = _abstand2 < 0.03 * leicht
	return "Beide genau!" if a and b else ("Das zweite Blatt nachstellen!" if a else ("Brett schieben!" if b else "Beide Linien suchen"))
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": false, "t": 9.0, "v": 9.0, "s": [
	["m", "Nach links und rechts: Schieb das Brett, bis die weiße Linie aufs linke Blatt trifft."],
	["m", "Nach oben und unten: Das zweite Blatt rückt weiter weg oder näher heran. Es gehört auf die blaue Linie."],
	["s", "Schau etwas voraus: Mal wird das Brett breiter, mal schmaler."]]}

func aufbauen() -> void:
	_blatt = teil("Zweitblatt"); _blatt.position = Vector3(SCHNITT_X, 0.0, _breit)
	super.aufbauen(); _dampf = funken(Color(0.97, 0.97, 0.95), Vector3(SCHNITT_X + 0.2, 0.75, 0.25), 10, 0.06); _dampf.gravity = Vector3(0, 0.6, 0); _dampf.emitting = true

func linie(s: float) -> float: return clampf(super.linie(s), -0.12, 0.12) * 0.75 - 0.055
func breite(s: float) -> float: return 0.125 + 0.055 * sin(s * float(_q[0]) + float(_q[1])) if not _q.is_empty() else 0.13

func _neues_brett() -> void:
	_q = [zufall.randf_range(2.6, 3.8), zufall.randf_range(0.0, TAU)]
	super._neues_brett()
	_band(0.0075, Color("6fb8ee"), func(s: float) -> float: return linie(s) + breite(s), _brett, 0.0565)
	_punkte2 = []; var m: StandardMaterial3D = stoff(Color("3a2415")); m.cull_mode = BaseMaterial3D.CULL_DISABLED; _spur2 = form(ArrayMesh.new(), m, Vector3.ZERO, _brett)

func schritt(dt: float) -> void:
	_breit = lerpf(_breit, 0.125 + 0.065 * zeiger.y, minf(1.0, dt * 9.0)); _blatt.position.z = _breit; _blatt.position.y = 0.03 * sin(zeit * 22.0)
	if _s > 0.0 and _s < LANG:
		_abstand2 = absf(_z + linie(_s) + breite(_s) - _breit)
		_summe += dt * clampf(1.0 - (_abstand2 - 0.015 * leicht) / (0.045 * leicht), 0.0, 1.0); _mess += dt
		_punkte2.append(Vector3(LANG * 0.5 - _s, 0.058, _breit - _z))
		if _punkte2.size() > 2 and _punkte2.size() % 3 == 0:
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for p in _punkte2:
				for v in [-0.006, 0.006]: st.set_normal(Vector3.UP); st.add_vertex(p + Vector3(0, 0, v))
			_spur2.mesh = st.commit()
	super.schritt(dt)

func zug() -> Array: return [Vector2(-linie(_s + 0.05) / WEG, clampf((breite(_s + 0.05) - 0.125) / 0.065, -1, 1)), false]
