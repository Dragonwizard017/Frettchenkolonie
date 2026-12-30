extends Fassung
## Brunnen ab Stufe 3: Fundsachen. Im Brunnen steigt allerlei auf. Mit dem Kescher herausfischen, was glänzt, und die Frösche schwimmen lassen.

const R: float = 0.30
const HOEHE: float = 0.47
const SACHEN: Array = [["Goldkrone", 0.55], ["Gloeckchen", 0.85], ["Apfel", 1.0], ["Papierboot", 0.55], ["Birne", 1.0]]
var plan: Array = []
var stelle: int = 0
var da: Array = []                              # {n, p, frosch, rest, hoch, w}
var _netz: Node3D = null
var _tauch: float = 0.0
var _platsch: CPUParticles3D = null

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.42, 0.0); feld_kamera = Vector3(0.0, 1.28, 0.98)

func titel() -> String: return "Fundsachen fischen"
func unterbau() -> void: teil("Brunnenring")
func hilfe() -> String: return "Maus oder Pfeiltasten: Kescher führen. [E]: herausholen, was aufsteigt. Frösche in Ruhe lassen"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 3, "t": 14.0, "v": 7.0, "s": [
	["s", "Im Brunnen steigen verlorene Sachen auf. Nach kurzer Zeit gehen sie wieder unter."],
	["m", "In alle Richtungen: Führ den Kescher genau darüber."],
	["e", "[E] drücken: Herausholen! Nur die Frösche wollen im Wasser bleiben."]]}

func aufbauen() -> void:
	dauer = 60.0; anzahl = menge(20, 5); _wort = "Da kommt etwas hoch"; blick(Vector3(0.0, 1.30, 0.92), Vector3(0.0, 0.42, 0.0))
	walze(R + 0.10, 0.02, Color("3f9fd0"), Vector3(0, HOEHE - 0.05, 0), null, 0.12)
	_netz = Node3D.new(); add_child(_netz)
	var r: MeshInstance3D = ring(0.105, 0.012, Color("ffc15e"), Vector3.ZERO); r.reparent(_netz); r.position = Vector3.ZERO
	var st: MeshInstance3D = walze(0.012, 0.62, Color("b07b4a"), Vector3(0.0, 0.11, 0.39), _netz); st.rotation.x = 1.30
	var m := SphereMesh.new(); m.radius = 0.095; m.height = 0.10; m.is_hemisphere = true; var s: StandardMaterial3D = stoff(Color(0.97, 0.94, 0.86, 0.35), 0.0, true); s.cull_mode = BaseMaterial3D.CULL_DISABLED; form(m, s, Vector3.ZERO, _netz).rotation.x = PI
	_platsch = splitter(Color("a9dcf4"), Vector3.ZERO, 22, 0.018)
	var t: float = 0.7
	for i in anzahl: plan.append({"t": t, "frosch": i > 1 and zufall.randf() < 0.28}); t += lerpf(1.35, 1.0, float(i) / anzahl)

func _neu(frosch: bool) -> void:
	var p := Vector2.ZERO
	for k in 12:
		p = Vector2.from_angle(zufall.randf() * TAU) * R * sqrt(zufall.randf_range(0.05, 0.85))
		if da.all(func(d): return (d["p"] as Vector2).distance_to(p) > 0.17): break
	var w: Array = ["Frosch", 1.0] if frosch else SACHEN[zufall.randi_range(0, SACHEN.size() - 1)]
	var n: Node3D = teil(w[0]); n.scale = Vector3.ONE * float(w[1]); da.append({"n": n, "p": p, "frosch": frosch, "rest": lerpf(2.7, 2.0, float(stelle) / anzahl) * leicht, "hoch": 0.0, "w": Vector2.from_angle(zufall.randf() * TAU) * 0.035})

func ort() -> Vector2: return Vector2(zeiger.x, -zeiger.y) * R

func schritt(dt: float) -> void:
	_pause -= dt; _tauch = move_toward(_tauch, 0.0, dt * 3.5); var o: Vector2 = ort()
	_netz.position = _netz.position.lerp(Vector3(o.x, HOEHE + 0.16 - 0.17 * sin(_tauch * PI), o.y), minf(1.0, dt * 18.0))
	while stelle < plan.size() and zeit >= float(plan[stelle]["t"]): _neu(plan[stelle]["frosch"]); stelle += 1
	for d in da.duplicate():
		d["rest"] = float(d["rest"]) - dt; d["hoch"] = move_toward(float(d["hoch"]), 1.0 if float(d["rest"]) > 0.0 else 0.0, dt * 3.5)
		var q: Vector2 = (d["p"] as Vector2) + (d["w"] as Vector2) * dt
		if q.length() > R: d["w"] = -(d["w"] as Vector2)
		else: d["p"] = q
		var n: Node3D = d["n"]; n.position = Vector3((d["p"] as Vector2).x, HOEHE - 0.17 + 0.14 * float(d["hoch"]) + 0.008 * sin(zeit * 4.0 + q.x * 20.0), (d["p"] as Vector2).y); n.rotation = Vector3(0.12 * sin(zeit * 2.0), 0.0 if d["frosch"] else zeit * 0.6, 0.12 * cos(zeit * 2.3))
		if float(d["rest"]) > -0.3: continue
		if d["frosch"]: _punkte += 1.0; _wort = "Quak!"
		else: _wort = "Wieder untergegangen"
		_weg(d)
	if gedrueckt and _pause <= 0.0: _fischen(o)
	if stelle >= plan.size() and da.is_empty(): fertig = true

func _weg(d: Dictionary) -> void: da.erase(d); nr += 1; (d["n"] as Node).queue_free()

func _fischen(o: Vector2) -> void:
	_tauch = 1.0; _pause = 0.28; platzen(_platsch, Vector3(o.x, HOEHE, o.y)); klang.emit("splash", 1.6)
	for d in da:
		if (d["p"] as Vector2).distance_to(o) > 0.10 * leicht or float(d["hoch"]) < 0.4: continue
		if d["frosch"]: strafe(0.6); _wort = "Quak! Der wohnt hier"; _weg(d); return
		_punkte += 1.0; _wort = "Das hat jemand vermisst!"; klang.emit("bubble", 1.8); var n: Node3D = d["n"]; da.erase(d); nr += 1; wegwerfen(n, Vector3(0.75, 0.55, 0.35), 0.35, 0.5); return
	strafe(0.3); _wort = "Nur Wasser im Netz"

func zug() -> Array:
	for d in da:
		if not d["frosch"] and float(d["rest"]) > 0.1:
			var z := Vector2((d["p"] as Vector2).x, -(d["p"] as Vector2).y) / R
			return [z, float(d["hoch"]) > 0.7 and _pause <= 0.0 and (d["p"] as Vector2).distance_to(ort()) < 0.05]
	return [zeiger, false]
