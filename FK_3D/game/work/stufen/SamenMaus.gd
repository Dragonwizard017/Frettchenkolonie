extends Fassung
## Försterei ab Stufe 3: Wühlmäuse! Sie wollen an den Wurzeln knabbern. Ein Glöckchen verscheucht sie. Die Frettchenkinder gießen nur, die lässt man in Ruhe.

const N: int = 5
const B: float = 0.45
var plan: Array = []                            # {t, i, maus, lang}
var stelle: int = 0
var da: Array = [{}, {}, {}, {}, {}]            # wer gerade aus dem Topf schaut
var _baeume: Array = []
var _glocke: Node3D = null
var _laeuten: float = 0.0
var _erde: CPUParticles3D = null
var _ziel: int = 0

func titel() -> String: return "Wühlmäuse verscheuchen"
func felder() -> Vector2i: return Vector2i(N, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: zum Topf mit der Wühlmaus. [E]: Glöckchen läuten. Frettchenkinder nicht erschrecken"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 14.0, "v": 9.0, "s": [
	["s", "Aus einem Topf schaut eine graue Wühlmaus. Sie will an die Wurzeln."],
	["m", "Nach links und rechts: Halte das Glöckchen über diesen Topf."],
	["e", "[E] drücken: Bimmel, und sie verschwindet. Die kleinen Frettchen mit Blume gießen nur, die bleiben."]]}

func aufbauen() -> void:
	dauer = 60.0; blick(Vector3(0.0, 0.95, 1.85), Vector3(0.0, 0.40, 0.0)); _wort = "Wer schaut da heraus?"
	for i in N:
		teil("Pflanztopf").position = Vector3(_x(i), 0.0, 0.0); var k: Node3D = teil("Keimling"); k.position = Vector3(_x(i), 0.215, -0.07); k.scale = Vector3.ONE * 1.5; _baeume.append(k)
	_glocke = teil("Gloeckchen"); _erde = splitter(Color("7a5236"), Vector3.ZERO, 18, 0.02)
	var t: float = 0.9; var alt: int = 2; var m: int = menge(24, 5)
	for i in m:
		var ort: int = (alt + zufall.randi_range(1, N - 1)) % N; alt = ort; var maus: bool = zufall.randf() < 0.72 or i < 2; var f: float = float(i) / m
		plan.append({"t": t, "i": ort, "maus": maus, "lang": lerpf(1.55, 1.10, f) * leicht}); t += lerpf(1.35, 0.98, f)
	anzahl = m

func _x(i: int) -> float: return (i - (N - 1) * 0.5) * B

func schritt(dt: float) -> void:
	_pause -= dt; _laeuten = move_toward(_laeuten, 0.0, dt * 2.6); var w: int = feld(N)
	_glocke.position = _glocke.position.lerp(Vector3(_x(w), 0.84 - 0.10 * sin(_laeuten * PI), 0.10), minf(1.0, dt * 16.0)); _glocke.rotation.z = sin(zeit * 38.0) * 0.45 * _laeuten
	while stelle < plan.size() and zeit >= float(plan[stelle]["t"]):
		var p: Dictionary = plan[stelle]; stelle += 1
		if not (da[p["i"]] as Dictionary).is_empty(): nr += 1; continue
		var n: Node3D = teil("Wuehlmaus" if p["maus"] else "Frettchenkind"); n.position = Vector3(_x(p["i"]), 0.0, 0.06); da[p["i"]] = {"n": n, "maus": p["maus"], "rest": p["lang"], "hoch": 0.0}; platzen(_erde, Vector3(_x(p["i"]), 0.24, 0.05)); klang.emit("dig" if p["maus"] else "dook", 1.6)
	for i in N:
		var d: Dictionary = da[i]
		if d.is_empty(): (_baeume[i] as Node3D).rotation.z = lerpf((_baeume[i] as Node3D).rotation.z, 0.0, dt * 5.0); continue
		d["rest"] = float(d["rest"]) - dt; d["hoch"] = move_toward(float(d["hoch"]), 1.0 if float(d["rest"]) > 0.0 else 0.0, dt * 6.0); (d["n"] as Node3D).position.y = 0.02 + 0.20 * float(d["hoch"]); (d["n"] as Node3D).rotation.y = 0.25 * sin(zeit * 5.0)
		if d["maus"]: (_baeume[i] as Node3D).rotation.z = 0.16 * sin(zeit * 30.0)
		if float(d["rest"]) > -0.15: continue
		if d["maus"]: _wort = "Sie hat geknabbert!"; strafe(0.15)
		else: _punkte += 1.0; _wort = "Danke fürs Gießen!"
		_leeren(i)
	if gedrueckt and _pause <= 0.0: _bimmeln(w)
	if stelle >= plan.size() and da.all(func(q): return (q as Dictionary).is_empty()): fertig = true

func _leeren(i: int) -> void: (da[i]["n"] as Node).queue_free(); da[i] = {}; nr += 1

func _bimmeln(i: int) -> void:
	_laeuten = 1.0; _pause = 0.24; klang.emit("anvil", 1.9); var d: Dictionary = da[i]
	if d.is_empty(): strafe(0.3); _wort = "Da ist niemand"; return
	if d["maus"]: _punkte += 1.0; _wort = "Husch, weg!"; platzen(_erde, Vector3(_x(i), 0.26, 0.05)); huepfer(_baeume[i], 1.2)
	else: strafe(0.6); _wort = "Oh, das war ein Frettchenkind"
	_leeren(i)

func zug() -> Array:
	for i in N:
		if not (da[i] as Dictionary).is_empty() and da[i]["maus"] and float(da[i]["rest"]) > 0.1: _ziel = i; return [Vector2(feld_x(i, N), 0), feld(N) == i and float(da[i]["hoch"]) > 0.8 and _pause <= 0.0]
	return [zeiger, false]
