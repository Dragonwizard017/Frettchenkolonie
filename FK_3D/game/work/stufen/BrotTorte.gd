extends Fassung
## Brot ab Stufe 5: Die Festtagstorte. Sie dreht sich auf der Platte. Setze auf jede Rosette genau eine Erdbeere, Etage für Etage.

const RAD: Array = [0.27, 0.19, 0.115]
const HOCH: Array = [0.12, 0.23, 0.33]
var etage: int = 0
var winkel: float = 0.0
var v: float = 1.1
var marken: Array = []                          # je Etage: Winkel, die noch frei sind
var _punkt: Array = []                          # die Rosetten dazu
var _torte: Node3D = null
var _hand: Node3D = null
var _ring: MeshInstance3D = null
var _krume: CPUParticles3D = null
var _setz: float = 0.0
var _runde: float = 0.0

func titel() -> String: return "Die Festtagstorte"
func hilfe() -> String: return "[E]: Erdbeere aufsetzen, wenn eine Sahnerosette vorn unter ihr ankommt"
func anleitung() -> Dictionary: return {"x": false, "y": false, "e": true, "n": 3, "t": 14.0, "s": [
	["s", "Die Torte dreht sich. Jede rosa Rosette am Rand wartet auf eine Erdbeere."],
	["e", "[E] drücken, wenn eine Rosette genau vorn unter der Erdbeere ist."],
	["s", "Ist eine Etage fertig, kommt die nächste. Ganz oben sitzt am Ende die goldene Beere."]]}

func aufbauen() -> void:
	dauer = 37.0; _wort = "Die erste Etage"; blick(Vector3(0.0, 0.80, 0.98), Vector3(0.0, 0.20, 0.0))
	walze(0.35, 0.03, Color("d9b25a"), Vector3(0, 0.0, 0)); _torte = Node3D.new(); _torte.position.y = 0.015; add_child(_torte); var y: float = 0.0; anzahl = 0
	for i in 3:
		var t: Node3D = teil("Torte_%d" % i, _torte); t.position.y = y; y += [0.12, 0.11, 0.10][i]; var m: int = maxi(2, roundi([9, 7, 5][i] * kurz)); var a: Array = []; var w: float = zufall.randf() * TAU; var p: Array = []
		for k in m: a.append(w); w += TAU / m * zufall.randf_range(0.80, 1.20)
		if w - float(a[0]) - TAU > 0.0 or wrapf(float(a[0]) - float(a[-1]), 0.0, TAU) < 0.40: a = range(m).map(func(k): return float(a[0]) + TAU / m * k + 0.10 * sin(k * 2.3))
		for x in a: p.append(kugel(0.026, Color("f08aa8"), Vector3(cos(x) * (RAD[i] - 0.035), HOCH[i], sin(x) * (RAD[i] - 0.035)), _torte, 0.25)); (p[-1] as Node3D).scale.y = 0.5
		marken.append(a); _punkt.append(p); anzahl += m
	_hand = teil("Tortenerdbeere"); _hand.scale = Vector3.ONE * 1.15; _ring = ring(0.050, 0.009, Color("ffc15e"), Vector3.ZERO); _krume = splitter(Color("fff3e0"), Vector3.ZERO, 14, 0.014)

## Abstand der nächsten freien Rosette zur Hand, in Metern am Rand entlang. Positiv = kommt noch
func naechste() -> Array:
	var best: Array = [-1, 99.0]
	for k in (marken[etage] as Array).size():
		if is_nan(float(marken[etage][k])): continue
		var d: float = wrapf(PI * 0.5 - (float(marken[etage][k]) - winkel) , -PI, PI) * (RAD[etage] - 0.035)
		if absf(d) < absf(best[1]): best = [k, d]
	return best

func schritt(dt: float) -> void:
	_pause -= dt; _setz = move_toward(_setz, 0.0, dt * 6.0)
	if _schluss < 0.0: v = lerpf(v, (1.15 + 0.35 * etage) * (1.0 + 0.45 * sin(zeit * 0.9)), minf(1.0, dt * 3.0))
	winkel -= v * dt; _torte.rotation.y = winkel; _runde += v * dt      # drehen um y mit w: ein Punkt bei a steht danach bei a - w
	if abschluss(dt, 1.6): return
	var ort := Vector3(0, HOCH[etage] + 0.015, RAD[etage] - 0.035); var n: Array = naechste(); _hand.position = _hand.position.lerp(ort + Vector3(0, 0.15 - 0.13 * sin(_setz * PI), 0), minf(1.0, dt * 20.0)); _ring.position = ort + Vector3(0, 0.012, 0); farbe(_ring, Color("7ddc7a") if absf(n[1]) < 0.022 else Color("ffc15e"))
	if gedrueckt and _pause <= 0.0:
		_pause = 0.16; _setz = 1.0; var e: float = absf(n[1]); var q: float = clampf(1.0 - (e - 0.018 * leicht) / 0.040, 0.0, 1.0)
		if q <= 0.0: strafe(0.35); _wort = "Neben der Rosette"; platzen(_krume, ort); klang.emit("rustle", 0.8)
		else: _setzen(n[0], q)
	if _runde > TAU * 3.2: _weiter()

func _setzen(k: int, q: float) -> void:
	_punkte += q; nr += 1; var p: Node3D = _punkt[etage][k]; var b: Node3D = teil("Tortenerdbeere", _torte); b.position = p.position + Vector3(0, -0.002, 0); b.rotation.y = zufall.randf() * TAU; huepfer(b, 1.4, 0.25); marken[etage][k] = NAN; _wort = "Zuckersüß!" if q > 0.85 else "Ein bisschen schief"; klang.emit("bubble", 1.4 + 0.2 * etage)
	if (marken[etage] as Array).all(func(x): return is_nan(float(x))): _weiter()

func _weiter() -> void:
	_runde = 0.0; etage += 1
	if etage < 3: _wort = ["", "Die zweite Etage", "Jetzt ganz oben"][etage]; klang.emit("hammer", 1.6); return
	etage = 2; _schluss = 0.0; _wort = "Was für ein Festtag!"; _hand.visible = false; _ring.visible = false; var g: Node3D = teil("Goldbeere", _torte); g.position.y = 0.375; g.scale = Vector3.ONE * 0.38; aufploppen(g, 0.4); klang.emit("anvil", 1.6)

func zug() -> Array: return [Vector2.ZERO, _schluss < 0.0 and _pause <= 0.0 and absf(naechste()[1]) < 0.010]
