extends "res://game/work/BeamGame.gd"
## Bauen ab Stufe 4: Der Dampfkran hebt Eisenträger, und der Wind drückt dagegen. Die Fahne zeigt, wie stark.

var wind: float = 0.0
var _soll: float = 0.0
var _bis: float = 1.5
var _fahne: Array = []
var _luft: CPUParticles3D = null

func titel() -> String: return "Dampfkran im Wind"
func hilfe() -> String: return "Maus oder Pfeiltasten: Kran fahren und gegen den Wind halten. [E]: ablassen, wenn der Träger über der Lücke hängt"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 2, "t": 18.0, "s": [
	["s", "Schau auf die rote Fahne: Sie zeigt, woher der Wind weht und wie stark."],
	["m", "Nach links und rechts: Fahr den Kran etwas gegen den Wind, bis der Träger genau über der Lücke hängt."],
	["e", "[E] drücken: Der Träger wird abgelassen. Warte, bis er ruhig hängt."]]}

func aufbauen() -> void:
	super.aufbauen(); dauer = 37.0; quader_(Vector3(0.03, 0.62, 0.03), Color("6a7480"), Vector3(0.98, 1.20, 0.05))
	for i in 5: _fahne.append(quader_(Vector3(0.085, 0.13 - 0.018 * i, 0.012), Color("cf4a3e"), Vector3.ZERO))
	_luft = funken(Color(1, 1, 1, 0.8), Vector3(0, 0.9, 0.35), 18, 0.012); _luft.gravity = Vector3.ZERO; _luft.spread = 5.0; _luft.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _luft.emission_box_extents = Vector3(0.9, 0.45, 0.1); _luft.lifetime = 0.9

func quader_(gr: Vector3, c: Color, ort: Vector3) -> MeshInstance3D:
	var m := BoxMesh.new(); m.size = gr; return form(m, stoff(c), ort)

func teil(name_: String, eltern: Node3D = null) -> Node3D: return super.teil("Eisentraeger" if name_ == "Balken" else name_, eltern)

func schritt(dt: float) -> void:
	_bis -= dt
	if _bis <= 0.0:
		_bis = zufall.randf_range(2.2, 3.4); _soll = [-1.0, -0.55, 0.0, 0.55, 1.0][zufall.randi_range(0, 4)]
		if absf(_soll) > 0.8: klang.emit("wind", 1.0)
	wind = lerpf(wind, _soll, minf(1.0, dt * 2.0)); _pv += wind * 3.4 * dt
	var a := Vector3(0.98, 1.44, 0.05)
	for i in 5:
		var w: float = lerpf(-1.35, 0.0, minf(1.0, absf(wind) * 1.15)) + 0.16 * sin(zeit * 9.0 - i) * (0.3 + absf(wind)); var r := Vector3(cos(w) * (signf(wind) if absf(wind) > 0.03 else 1.0), sin(w), 0) * 0.08
		var f: Node3D = _fahne[i]; f.position = a + r * 0.5; f.rotation.z = atan2(r.y, r.x); a += r
	_luft.emitting = absf(wind) > 0.25; _luft.direction = Vector3(signf(wind), 0, 0); _luft.initial_velocity_min = absf(wind) * 1.4; _luft.initial_velocity_max = absf(wind) * 2.0
	super.schritt(dt)

func zug() -> Array:
	return [Vector2(clampf((luecke - wind * 3.4 / 24.0) / 0.62, -1, 1), 0), _balken != null and _faellt < 0.0 and absf(balken_x() - luecke) < 0.020 and absf(_pv) < 0.22]
