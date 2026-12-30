extends "res://game/work/PlantGame.gd"
## Garten ab Stufe 3: Dieselben Beete, dazu ein Bienenvolk. Wo die Bienen sitzen, wächst alles dreimal so schnell.
## Wer dort gießt, verscheucht sie. BeetRegner (5) baut darauf auf.

var beet: int = 2                                # hier sitzen die Bienen, -1 = weggeflogen
var _bleiben: float = 5.0
var _bienen: Array = []
var _bort: Vector3 = Vector3(0, 0.6, 0)
var _nass_t: float = 0.0

func titel() -> String: return "Bienen im Beet"
func hilfe() -> String: return "Gießen, Unkraut ziehen, pflücken. Wo die Bienen summen, wächst es dreimal so schnell. Dort nicht gießen, sonst fliegen sie weg"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 2, "t": 16.0, "s": [
	["m", "Gieße die Beete wie bisher, bis der Ring grün ist."],
	["s", "Neu: Wo die Bienen summen, wächst alles dreimal so schnell. Dort nicht gießen, sonst fliegen sie weg!"],
	["e", "[E]: Unkraut ziehen und reife Beeren pflücken."]]}

func aufbauen() -> void:
	super.aufbauen(); ziel_ernte = roundi(ziel_ernte * 1.45); beet = zufall.randi_range(0, N - 1)
	for i in 5: var n: Node3D = teil("Biene"); n.scale = Vector3.ONE * 0.8; _bienen.append(n)

func schritt(dt: float) -> void:
	super.schritt(dt); _bleiben -= dt
	if beet >= 0 and wahl == beet and _wasser.emitting: _nass_t += dt
	else: _nass_t = 0.0
	if beet >= 0 and _nass_t > 0.45: beet = -1; _bleiben = 3.0; _wort = "Die Bienen sind nass und fliegen weg!"; klang.emit("rustle", 2.0)
	elif _bleiben <= 0.0 or (beet >= 0 and reif(beet)):
		_bleiben = zufall.randf_range(4.5, 6.5) * lerpf(1.0, leicht, 0.5); var alt: int = beet; beet = zufall.randi_range(0, N - 1)
		for v in 6:
			if beet != alt and not reif(beet): break
			beet = zufall.randi_range(0, N - 1)
		_wort = "Die Bienen fliegen weiter"
	if beet >= 0 and not kraut[beet] and float(feuchte[beet]) >= TROCKEN: wuchs[beet] = minf(0.999, float(wuchs[beet]) + 2.0 * dt / WACHSEN)
	_bort = _bort.lerp(ort(beet) + Vector3(0, 0.30, 0) if beet >= 0 else Vector3(0.2, 0.85, -0.5), minf(1.0, dt * 3.0))
	for i in _bienen.size(): var a: float = zeit * (2.6 + 0.3 * i) + i * TAU / 5.0; (_bienen[i] as Node3D).position = _bort + Vector3(cos(a) * 0.13, 0.04 * sin(zeit * 5.0 + i * 2.0), sin(a) * 0.13); (_bienen[i] as Node3D).rotation.y = -a

func dringend(i: int) -> float:
	var f: float = feuchte[i]; return (4.0 if reif(i) else 0.0) + (3.0 if kraut[i] else 0.0) + maxf(0.0, 0.5 - f) * 4.0 + (1.0 - f) * 0.3 + (2.5 if i == wahl and f < 0.65 else 0.0) - (3.5 if i == beet and not reif(i) and not kraut[i] and f > 0.1 else 0.0)

func zug() -> Array:
	var hin: int = wahl; var best: float = -99.0
	for i in N:
		var d: float = dringend(i)
		if d > best: best = d; hin = i
	return [zeiger_fuer(hin), wahl == hin and (reif(hin) or kraut[hin])]
