extends Fassung
## Beeren ab Stufe 3: Diebische Elstern! Sie fliegen auf den Korb zu. Ein Wasserstrahl macht sie nass, dann drehen sie ab.

const NASS: float = 0.34                        # so lange muss der Strahl treffen
const W: Vector2 = Vector2(0.95, 0.50)
const M: Vector2 = Vector2(0.0, 0.62)
const ZT: float = -0.15
var voegel: Array = []                          # {n, fl, t, lang, seite, hoch, nass, flucht}
var _los: int = 0
var _naechste: float = 0.4
var _korb: Node3D = null
var _strahl: MeshInstance3D = null
var _tropfen: CPUParticles3D = null
var _ziel: MeshInstance3D = null
var _federn: CPUParticles3D = null
var _laut: float = 0.0

func _init() -> void: blickpunkt = Vector3(0.0, 0.56, 0.0)

func titel() -> String: return "Diebische Elstern"
func hilfe() -> String: return "Maus oder Pfeiltasten: Wasserstrahl führen. Halte ihn auf jede Elster, bis sie abdreht"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": false, "t": 12.0, "v": 5.0, "s": [
	["s", "Elstern lieben Beeren. Sie flattern von den Seiten auf den vollen Korb zu."],
	["m", "In alle Richtungen: Führ den Wasserstrahl auf die Elster und bleib kurz dran."]]}

func aufbauen() -> void:
	dauer = 60.0; anzahl = menge(15, 4); _wort = "Da kommen sie!"
	_korb = teil("Korb"); _korb.position = Vector3(0, 0.0, ZT); _korb.scale = Vector3.ONE * 1.25
	for i in 16: kugel(0.040, Color("d8382f") if i % 3 else Color("3f5fc4"), Vector3(0.11 * cos(i * 2.4) * sqrt(i / 16.0), 0.13 + 0.03 * (1.0 - i / 16.0), 0.11 * sin(i * 2.4) * sqrt(i / 16.0)), _korb)
	walze(0.035, 0.26, Color("d9b25a"), Vector3(0, 0.10, 0.72), null, 0.0, 0.022).rotation.x = -0.9
	_strahl = walze(0.020, 1.0, Color("9fdcf5"), Vector3.ZERO, null, 0.3, 0.012); _ziel = ring(0.13, 0.010, Color("bfe9fa"), Vector3.ZERO); _ziel.rotation.x = PI * 0.5
	_tropfen = funken(Color("cdeefb"), Vector3.ZERO, 30, 0.018); _tropfen.emitting = true; _federn = splitter(Color("4a4448"), Vector3.ZERO, 14, 0.028)

func ziel() -> Vector2: return M + zeiger * W
func _wo(v: Dictionary, vor: float = 0.0) -> Vector2:
	var q: float = clampf(float(v["t"]) + vor, 0.0, 1.0); var s: float = v["seite"]
	return Vector2(s * 1.12 * (1.0 - q) - s * 0.24 * sin(q * PI * 2.0), lerpf(float(v["hoch"]), 0.24, q * q) + 0.13 * sin(q * 9.0 + s))

func schritt(dt: float) -> void:
	var z: Vector2 = ziel(); var a := Vector3(0, 0.18, 0.62); var e := Vector3(z.x, z.y, ZT); _ziel.position = e; _tropfen.position = e
	_strahl.position = (a + e) * 0.5; _strahl.basis = Basis(Quaternion(Vector3.UP, (e - a).normalized())).scaled_local(Vector3(1.0, a.distance_to(e), 1.0)); _laut -= dt; _naechste -= dt
	if _laut <= 0.0: _laut = 0.9; klang.emit("water", 1.9)
	if _los < anzahl and _naechste <= 0.0:
		var f: float = float(_los) / anzahl; _los += 1; _naechste = lerpf(1.75, 1.35, f); var n: Node3D = teil("Elster"); n.scale = Vector3.ONE * 1.25; var fl: Array = []
		for s in [-1, 1]:
			var w: Node3D = teil("Fluegel", n); w.position = Vector3(s * 0.045, 0.03, 0); w.scale = Vector3(s, 1, 1); fl.append(w)
		voegel.append({"n": n, "fl": fl, "t": 0.0, "lang": lerpf(3.3, 2.7, f) * leicht, "seite": 1.0 if zufall.randf() < 0.5 else -1.0, "hoch": zufall.randf_range(0.65, 1.02), "nass": 0.0, "flucht": -1.0})
	for v in voegel.duplicate():
		var n: Node3D = v["n"]
		for i in 2: ((v["fl"] as Array)[i] as Node3D).rotation.z = (0.75 if i == 1 else -0.75) * sin(zeit * 22.0 + float(v["hoch"]) * 9.0)
		if float(v["flucht"]) >= 0.0:
			v["flucht"] = float(v["flucht"]) + dt; n.position += Vector3(float(v["seite"]) * 1.1, 0.7, -0.2) * dt; n.rotation.y = 1.4 * float(v["seite"])
			if float(v["flucht"]) > 0.9: voegel.erase(v); n.queue_free()
			continue
		v["t"] = float(v["t"]) + dt / float(v["lang"]); var p: Vector2 = _wo(v); n.position = Vector3(p.x, p.y, ZT); n.rotation.y = -float(v["seite"]) * 1.1 * (1.0 - float(v["t"]))
		if p.distance_to(z) < 0.14 * leicht:
			v["nass"] = float(v["nass"]) + dt; n.scale = Vector3.ONE * (1.25 - 0.25 * minf(1.0, float(v["nass"]) / NASS))
			if float(v["nass"]) >= NASS: v["flucht"] = 0.0; nr += 1; _punkte += 1.0; _wort = "Pitschnass! Die kommt nicht wieder"; platzen(_federn, n.position); klang.emit("rustle", 1.8); continue
		if float(v["t"]) >= 1.0: v["flucht"] = 0.0; nr += 1; _wort = "Stibitzt! Eine Beere ist weg"; klang.emit("pick", 1.6); kugel(0.040, Color("d8382f"), Vector3(0, -0.10, 0.04), n)
	if nr >= anzahl and voegel.is_empty(): fertig = true

func zug() -> Array:
	var best: Dictionary = {}
	for v in voegel:
		if float(v["flucht"]) < 0.0 and (best.is_empty() or float(v["t"]) > float(best["t"])): best = v
	return [(_wo(best, 0.01) - M) / W, false] if not best.is_empty() else [zeiger, false]
