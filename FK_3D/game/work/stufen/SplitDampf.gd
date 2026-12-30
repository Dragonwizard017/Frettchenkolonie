extends WorkGame
## Holz ab Stufe 4: Der Dampfspalter. Dünne und dicke Hölzer rollen heran, jedes braucht seinen eigenen Druck.

const BEDARF: Array = [0.25, 0.52, 0.82]        # Druck für dünn, mittel, dick
const TEMPO: float = 0.52
const BAND: float = 0.07                       # so liegt das Band über dem Hackklotz, der im Raum steht
const ABSTAND: float = 1.18
var anzahl: int = 11
var druck: float = 0.0
var hoelzer: Array = []                         # {n, x, d: Dicke 0..2, fertig}
var _punkte: float = 0.0
var _erledigt: int = 0
var _fall: float = 0.0
var _pause: float = 0.0
var _beil: Node3D = null
var _zeiger3d: Node3D = null
var _felder: Array = []
var _ventil: Node3D = null
var _spaene: CPUParticles3D = null
var _dampf: CPUParticles3D = null
var _wort: String = "Stell den Druck ein"

func _init() -> void: blickpunkt = Vector3(0.0, 0.42, 0.0)
func titel() -> String: return "Dampfspalter bedienen"
func hilfe() -> String: return "Maus oder Pfeiltasten: Dampf auf und zu, bis der Zeiger im grünen Feld steht. [E]: Hammer fallen lassen"
func meldung() -> String: return "%s   (%d von %d)" % [_wort, mini(_erledigt + 1, anzahl), anzahl]
func guete() -> float: return clampf(_punkte / anzahl, 0.0, 1.0)
func verlauf() -> float: return maxf(zeit / dauer, float(_erledigt) / anzahl)
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "v": 6.0, "t": 18.0, "s": [
	["s", "Schau, wie dick das nächste Holz ist. Das grüne Feld auf der Uhr zeigt den passenden Druck."],
	["m", "Nach rechts: mehr Dampf. Nach links: weniger. Der Zeiger soll ins grüne Feld."],
	["e", "[E] drücken, sobald das Holz genau unter dem Hammer liegt."]]}

func aufbauen() -> void:
	dauer = 33.0; anzahl = maxi(3, roundi(11.0 * kurz))
	blick(Vector3(0.0, 1.16, 1.85), Vector3(-0.05, 0.46, 0.0))
	teil("Laufband").position = Vector3(0.0, BAND, 0.0)
	var p: Node3D = teil("Dampfpresse"); p.position = Vector3(0.0, BAND - 0.02, 0.0)
	for s in [-1.0, 1.0]:
		var bein := BoxMesh.new(); bein.size = Vector3(0.07, 0.22, 0.30); form(bein, stoff(Color("4b4f57")), Vector3(1.0 * s, -0.19, 0.0))
	_beil = teil("Fallbeil")
	var uhr := Node3D.new(); uhr.position = Vector3(-0.78, 0.92, 0.12); uhr.rotation.x = -0.25; add_child(uhr)      # Druckuhr
	var rand := CylinderMesh.new(); rand.top_radius = 0.30; rand.bottom_radius = 0.30; rand.height = 0.05
	var blatt := CylinderMesh.new(); blatt.top_radius = 0.265; blatt.bottom_radius = 0.265; blatt.height = 0.06
	form(rand, stoff(Color("d9a441")), Vector3.ZERO, uhr).rotation.x = PI * 0.5; form(blatt, stoff(Color("fff6df")), Vector3.ZERO, uhr).rotation.x = PI * 0.5
	for i in 25:
		var b := BoxMesh.new(); b.size = Vector3(0.030, 0.055, 0.01); var w: float = _winkel(i / 24.0)
		var f: MeshInstance3D = form(b, stoff(Color("cfc4a8"), 0.1), Vector3(sin(w) * 0.215, cos(w) * 0.215, 0.034), uhr); f.rotation.z = -w; _felder.append(f)
	_zeiger3d = Node3D.new(); _zeiger3d.position.z = 0.045; uhr.add_child(_zeiger3d)
	var z := BoxMesh.new(); z.size = Vector3(0.022, 0.20, 0.012); form(z, stoff(Color("c23b2e"), 0.2), Vector3(0, 0.085, 0), _zeiger3d)
	var nabe := SphereMesh.new(); nabe.radius = 0.028; nabe.height = 0.056; form(nabe, stoff(Color("4b4f57")), Vector3.ZERO, _zeiger3d)
	var stange := CylinderMesh.new(); stange.top_radius = 0.02; stange.bottom_radius = 0.02; stange.height = 0.95; form(stange, stoff(Color("8b5a3a")), Vector3(-0.78, 0.40, 0.05))
	_ventil = Node3D.new(); _ventil.position = Vector3(0.62, 0.72, 0.02); add_child(_ventil)
	var r := TorusMesh.new(); r.inner_radius = 0.09; r.outer_radius = 0.12; form(r, stoff(Color("c23b2e")), Vector3.ZERO, _ventil).rotation.x = PI * 0.5
	for i in 2:
		var s2 := BoxMesh.new(); s2.size = Vector3(0.20, 0.02, 0.02); form(s2, stoff(Color("c23b2e")), Vector3.ZERO, _ventil).rotation.z = PI * 0.5 * i
	_spaene = funken(Color("ddb27c"), Vector3(0, 0.25, 0), 26, 0.03); _spaene.one_shot = true; _spaene.explosiveness = 0.95
	_dampf = funken(Color(0.96, 0.96, 0.94), Vector3(0.0, 1.38, 0.1), 16, 0.07); _dampf.gravity = Vector3(0, 0.6, 0); _dampf.one_shot = true; _dampf.explosiveness = 0.7
	helfer(Vector3(1.55, -0.28, -0.35), -0.9, "Shovel", 77)
	for i in anzahl:
		var d: int = zufall.randi_range(0, 2)
		if i > 0 and d == int(hoelzer[-1]["d"]) and zufall.randf() < 0.7: d = (d + zufall.randi_range(1, 2)) % 3
		var n: Node3D = teil("Rundholz_%d" % d); n.position = Vector3(9, BAND, 0); hoelzer.append({"n": n, "x": 0.95 + i * ABSTAND, "d": d, "weg": false})
	_malen()

func _winkel(p: float) -> float: return lerpf(-2.2, 2.2, p)
func naechstes() -> Dictionary:
	for h in hoelzer:
		if not h["weg"]: return h
	return {}

func _malen() -> void:
	var h: Dictionary = naechstes()
	for i in 25:
		var an: bool = not h.is_empty() and absf(i / 24.0 - float(BEDARF[h["d"]])) < 0.095 * leicht
		var m: StandardMaterial3D = (_felder[i] as MeshInstance3D).material_override
		m.albedo_color = Color("58b35c") if an else Color("cfc4a8"); m.emission = m.albedo_color; m.emission_energy_multiplier = 0.9 if an else 0.1

func schritt(dt: float) -> void:
	_pause -= dt
	druck = lerpf(druck, zeiger.x * 0.5 + 0.5, minf(1.0, dt * 3.4))
	_zeiger3d.rotation.z = -_winkel(druck) + 0.02 * sin(zeit * 31.0) * druck; _ventil.rotation.z = -zeiger.x * 2.4
	_fall = move_toward(_fall, 0.0, dt * 2.6); _beil.position = Vector3(0, BAND + 0.62 - 0.44 * sin(minf(1.0, _fall * 1.2) * PI * 0.5) if _fall > 0.0 else BAND + 0.62, 0)
	for h in hoelzer:
		h["x"] = float(h["x"]) - TEMPO * dt
		(h["n"] as Node3D).position.x = h["x"]; (h["n"] as Node3D).visible = absf(float(h["x"])) < 1.28 and (not h["weg"] or bool(h.get("ganz", false)))
		if not h["weg"] and float(h["x"]) < -0.22:
			h["weg"] = true; h["ganz"] = true; _erledigt += 1; _wort = "Verpasst, das nächste kommt"; _malen()
	if gedrueckt and _pause <= 0.0: _schlagen()
	if _erledigt >= anzahl and _pause <= 0.0: fertig = true

func _schlagen() -> void:
	_fall = 1.0; _pause = 0.42; _dampf.restart()
	var h: Dictionary = naechstes()
	if h.is_empty(): return
	var lage: float = clampf(1.0 - (absf(float(h["x"])) - 0.07 * leicht) / 0.13, 0.0, 1.0)
	if lage <= 0.0:
		_wort = "Zu früh, das Holz ist noch nicht da"; klang.emit("hammer", 0.8); _punkte = maxf(0.0, _punkte - 0.2); druck *= 0.6; return
	var d: float = druck - float(BEDARF[h["d"]]); var kraft: float = clampf(1.0 - (absf(d) - 0.08 * leicht) / 0.20, 0.0, 1.0)
	h["weg"] = true; _erledigt += 1; druck *= 0.55; _malen()
	if kraft <= 0.1 and d < 0.0:
		_wort = "Zu wenig Dampf, es hält"; h["ganz"] = true; klang.emit("hammer", 0.7); return
	_punkte += lage * maxf(0.15, kraft); _spaene.restart(); klang.emit("chop", 1.25 - 0.2 * int(h["d"]))
	_wort = "Perfekter Druck!" if lage * kraft > 0.85 else ("Zu viel Dampf, viele Späne" if d > 0.1 else "Gespalten")
	for s in [-1.0, 1.0]:
		var n: Node3D = teil("Scheit"); n.scale = Vector3.ONE * (0.7 + 0.15 * int(h["d"])); n.position = Vector3(float(h["x"]), 0.02, 0.06 * s); n.rotation.y = -PI * 0.5 * s
		werfen(n, Vector3(-0.55 - 0.08 * (_erledigt % 5), -0.24, 0.62 if s > 0.0 else -0.62), 0.25, 0.5)
		var weg: Tween = bewegung(); weg.tween_interval(2.2); weg.tween_callback(n.queue_free)

func zug() -> Array:
	var h: Dictionary = naechstes()
	if h.is_empty(): return [zeiger, false]
	var soll: float = float(BEDARF[h["d"]])
	return [Vector2(clampf((soll + (soll - druck) * 0.5) * 2.0 - 1.0, -1, 1), 0), _pause <= 0.0 and absf(float(h["x"])) < 0.05]
