extends "res://game/work/BreadGame.gd"
## Brot auf Stufe 5: Die Festtagstorte. Kneten und backen wie bisher, nur dass jetzt ein Dampfstempel knetet.
## Aus den drei Böden wird eine Torte auf der Dampfplatte: auf jede Rosette genau eine Erdbeere, Etage für Etage.

const RAD: Array = [0.27, 0.19, 0.115]
const HOCH: Array = [0.12, 0.23, 0.33]
var etage: int = 0
var winkel: float = 0.0
var v: float = 1.1
var marken: Array = []                          # je Etage: Winkel, die noch frei sind
var beeren: float = 0.0
var viele: int = 0
var _punkt: Array = []                          # die Rosetten dazu
var _torte: Node3D = null
var _hand: Node3D = null
var _arm: Node3D = null
var _reif: MeshInstance3D = null
var _krume: CPUParticles3D = null
var _stempel: Node3D = null
var _setz: float = 0.0
var _runde: float = 0.0
var _sperre: float = 0.0
var _schluss: float = -1.0

func titel() -> String: return "Die Festtagstorte"
func felder() -> Vector2i: return super.felder() if phase < 2 else Vector2i.ZERO
func hilfe() -> String: return super.hilfe() if phase < 2 else "[E]: Erdbeere aufsetzen, wenn eine Rosette vorn unter ihr ankommt"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 6, "t": 25.0, "s": [
	["e", "Kneten wie bisher, nur macht das jetzt ein Dampfstempel: [E], wenn der Ring den Teig berührt."],
	["m", "Die drei Böden goldbraun aus dem Ofen holen."],
	["e", "Neu: Die Torte dreht sich auf der Dampfplatte. [E], wenn eine rosa Rosette vorn unter der Erdbeere ist."]]}
func verlauf() -> float: return super.verlauf() * 0.6 if phase < 2 else clampf(0.6 + 0.4 * beeren / maxf(1.0, viele), 0.0, 1.0)
func guete() -> float: return clampf(0.6 * super.guete() + 0.4 * beeren / maxf(1.0, viele), 0.0, 1.0)

func aufbauen() -> void:
	super.aufbauen(); schlaege = maxi(3, roundi(6.0 * kurz)); _stempel = Node3D.new(); add_child(_stempel); walze(0.10, 0.05, Color("d9b25a"), Vector3.ZERO, _stempel); walze(0.022, 0.70, Color("8f9aa3"), Vector3(0, 0.37, 0), _stempel)

func _dekorieren() -> void:
	phase = 2; _wort = "Drei Böden, eine Torte!"; _marke.visible = false; _rauch.emitting = false; _stempel.visible = false; _sperre = 0.7; kamera = _kam0; blick(Vector3(0.0, 0.80, 0.98), Vector3(0.0, 0.20, 0.0))
	for l in _laibe: (l as Node3D).visible = false
	walze(0.35, 0.03, Color("d9b25a"), Vector3(0, 0.0, 0)); _torte = Node3D.new(); _torte.position.y = 0.015; add_child(_torte); var y: float = 0.0
	for i in 3:
		var t: Node3D = teil("Torte_%d" % i, _torte); t.position.y = y; aufploppen(t, 0.25 + 0.15 * i); y += [0.12, 0.11, 0.10][i]; var m: int = maxi(1 if vorfuehrung else 2, roundi([6, 5, 3][i] * kurz)); var a: Array = []; var p: Array = []; var w: float = zufall.randf() * TAU
		for k in m: a.append(w + TAU / m * k + zufall.randf_range(-0.10, 0.10))
		for x in a: p.append(kugel(0.026, Color("f08aa8"), Vector3(cos(x) * (RAD[i] - 0.035), HOCH[i], sin(x) * (RAD[i] - 0.035)), _torte, 0.25)); (p[-1] as Node3D).scale.y = 0.5
		marken.append(a); _punkt.append(p); viele += m
	_hand = teil("Tortenerdbeere"); _hand.scale = Vector3.ONE * 1.15; _reif = ring(0.050, 0.009, Color("ffc15e"), Vector3.ZERO); _krume = splitter(Color("fff3e0"), Vector3.ZERO, 14, 0.014)
	_arm = Node3D.new(); add_child(_arm); walze(0.016, 0.50, Color("8f9aa3"), Vector3(0, 0.33, 0), _arm); walze(0.030, 0.04, Color("d9b25a"), Vector3(0, 0.08, 0), _arm)

## Abstand der nächsten freien Rosette zur Hand, in Metern am Rand entlang. Positiv = kommt noch
func naechste() -> Array:
	var best: Array = [-1, 99.0]
	for k in (marken[etage] as Array).size():
		if is_nan(float(marken[etage][k])): continue
		var d: float = wrapf(PI * 0.5 - (float(marken[etage][k]) - winkel) , -PI, PI) * (RAD[etage] - 0.035)
		if absf(d) < absf(best[1]): best = [k, d]
	return best

func schritt(dt: float) -> void:
	if phase == 2: _schmuecken(dt); return
	super.schritt(dt); _stempel.visible = phase == 0; _stempel.position = Vector3(0, lerpf(0.42, 0.13, _stauch), 0)
	if fertig and draussen.min() == true: fertig = false; _dekorieren()

func _schmuecken(dt: float) -> void:
	_sperre -= dt; _setz = move_toward(_setz, 0.0, dt * 6.0)
	if _schluss < 0.0: v = lerpf(v, (1.25 + 0.35 * etage) * (1.0 + 0.35 * sin(zeit * 0.9)), minf(1.0, dt * 3.0))
	winkel -= v * dt; _torte.rotation.y = winkel; _runde += v * dt      # drehen um y mit w: ein Punkt bei a steht danach bei a - w
	if _schluss >= 0.0:
		_schluss += dt; fertig = _schluss > 1.4; return
	var ort := Vector3(0, HOCH[etage] + 0.015, RAD[etage] - 0.035); var n: Array = naechste(); _hand.position = _hand.position.lerp(ort + Vector3(0, 0.15 - 0.13 * sin(_setz * PI), 0), minf(1.0, dt * 20.0)); _arm.position = _hand.position; _reif.position = ort + Vector3(0, 0.012, 0); toenen(_reif, Color("7ddc7a") if absf(n[1]) < 0.022 else Color("ffc15e"))
	if gedrueckt and _sperre <= 0.0:
		_sperre = 0.16; _setz = 1.0; var e: float = absf(n[1]); var q: float = clampf(1.0 - (e - 0.018 * leicht) / 0.040, 0.0, 1.0)
		if q <= 0.0: beeren = maxf(0.0, beeren - 0.35); _wort = "Neben der Rosette"; platzen(_krume, ort); klang.emit("rustle", 0.8)
		else: _setzen(n[0], q)
	if _runde > TAU * 1.25: _weiter()

func _setzen(k: int, q: float) -> void:
	beeren += q; var p: Node3D = _punkt[etage][k]; var b: Node3D = teil("Tortenerdbeere", _torte); b.position = p.position + Vector3(0, -0.002, 0); b.rotation.y = zufall.randf() * TAU; huepfer(b, 1.4, 0.25); marken[etage][k] = NAN; _wort = "Zuckersüß!" if q > 0.85 else "Ein bisschen schief"; klang.emit("bubble", 1.4 + 0.2 * etage)
	if (marken[etage] as Array).all(func(x): return is_nan(float(x))): _weiter()

func _weiter() -> void:
	_runde = 0.0; etage += 1
	if etage < 3: _wort = ["", "Die zweite Etage", "Jetzt ganz oben"][etage]; klang.emit("hammer", 1.6); return
	etage = 2; _schluss = 0.0; _wort = "Was für ein Festtag!"; _hand.visible = false; _arm.visible = false; _reif.visible = false; var g: Node3D = teil("Goldbeere", _torte); g.position.y = 0.375; g.scale = Vector3.ONE * 0.38; aufploppen(g, 0.4); klang.emit("anvil", 1.6)

func zug() -> Array:
	if phase < 2: return []
	return [zeiger, _schluss < 0.0 and _sperre <= 0.0 and absf(naechste()[1]) < 0.010]
