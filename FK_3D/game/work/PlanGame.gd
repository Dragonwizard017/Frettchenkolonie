extends WorkGame
## Ingenieursgilde und Baubüro: der Rohrplan. Felder drehen, bis das Wasser vom gelben Tank zum Brunnen fließt.

const B: int = 4
const H: int = 3
const FELD: float = 0.28
const RECHTS: int = 0                           # Richtungen im Uhrzeigersinn
const UNTEN: int = 1
const LINKS: int = 2
const OBEN: int = 3
const SCHRITT: Array = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
const ARME: Array = [[0, 2], [0, 1], [0, 1, 2]] # gerade, Bogen, T-Stück ohne Drehung
var art: Array = []                             # je Feld (Reihe * B + Spalte)
var dreh: Array = []                            # Vierteldrehungen im Uhrzeigersinn
var loesung: Dictionary = {}                    # Feld -> Drehungen, die gehen (für den Test)
var von: int = 0
var nach: int = 0
var nass: Array = []
var geloest: int = 0
var plaene: int = 3
var wahl: int = 0
var _anteil: float = 0.0
var _pause: float = 0.2
var _platten: Array = []
var _wasser: Material = null
var _tank: Node3D = null
var _brunnen: Node3D = null
var _marke: MeshInstance3D = null
var _strahl: CPUParticles3D = null
var _wort: String = "Rohre drehen, bis alles passt"

func _init() -> void: blickpunkt = Vector3(0.0, 0.0, 0.0)

func felder() -> Vector2i: return Vector2i(B, H)
func hilfe() -> String: return "Maus oder Pfeiltasten: Feld wählen, [E]: drehen. Das Wasser muss vom Tank links zum Brunnen rechts"
func meldung() -> String: return "%s   Plan %d von %d" % [_wort, mini(geloest + 1, plaene), plaene]
func verlauf() -> float: return maxf(zeit / dauer, float(geloest) / plaene)
func guete() -> float: return clampf((geloest + _anteil * 0.5) / plaene, 0.0, 1.0)
func bereit() -> bool: return _pause <= 0.0
func zeiger_fuer(i: int) -> Vector2: return Vector2((i % B) * 2.0 / (B - 1) - 1.0, 1.0 - (i / B) * 2.0 / (H - 1))
static func _ort(i: int) -> Vector3: return Vector3((i % B - (B - 1) * 0.5) * FELD, ((H - 1) * 0.5 - i / B) * FELD, 0.0)
func arme(i: int) -> Array: return (ARME[art[i]] as Array).map(func(a): return (int(a) + int(dreh[i])) % 4)

func aufbauen() -> void:
	dauer = 38.0; plaene = maxi(2, roundi(3.0 * kurz)); teil("Planrahmen")
	_wasser = stoff(Color("4faedc"), 0.55); _tank = teil("Wassertank"); _brunnen = teil("Zierbrunnen")
	var k := BoxMesh.new(); k.size = Vector3(FELD, 0.018, 0.02); _marke = form(k, stoff(Color("ffd76a"), 0.9), Vector3.ZERO)
	for q in [[Vector3(0, FELD, 0), 0.0], [Vector3(-FELD * 0.5, FELD * 0.5, 0), PI * 0.5], [Vector3(FELD * 0.5, FELD * 0.5, 0), PI * 0.5]]: form(k, _marke.material_override, q[0], _marke).rotation.z = q[1]
	_strahl = funken(Color("8fd0f0"), Vector3.ZERO, 40, 0.018); _strahl.initial_velocity_max = 1.1
	_neuer_plan()

func _neuer_plan() -> void:
	for p in _platten: (p as Node3D).queue_free()
	_platten = []; art = []; dreh = []; loesung = {}; nass = []; _anteil = 0.0; _strahl.emitting = false
	von = zufall.randi_range(0, H - 1); nach = zufall.randi_range(0, H - 1)
	for i in B * H: art.append(zufall.randi_range(0, 2)); dreh.append(zufall.randi_range(0, 3))
	var weg: Array = [Vector2i(0, von)]; var y: int = von                 # Weg: Spalte für Spalte, dazwischen hoch oder runter
	for x in B:
		var hin: int = nach if x == B - 1 else zufall.randi_range(0, H - 1)
		while y != hin: y += signi(hin - y); weg.append(Vector2i(x, y))
		if x < B - 1: weg.append(Vector2i(x + 1, y))
	for n in weg.size():
		var i: int = weg[n].y * B + weg[n].x
		var a: int = LINKS if n == 0 else SCHRITT.find(weg[n - 1] - weg[n]); var b: int = RECHTS if n == weg.size() - 1 else SCHRITT.find(weg[n + 1] - weg[n])
		art[i] = 0 if (a + 2) % 4 == b else 1
		var geht: Array = _geht(i, a, b)
		if zufall.randf() < 0.22: art[i] = 2; geht = _geht(i, a, b)
		loesung[i] = geht; dreh[i] = zufall.randi_range(0, 3)
		if n in [1, weg.size() - 2]:                                      # nie fast fertig
			while geht.has(dreh[i]): dreh[i] = zufall.randi_range(0, 3)
	for i in B * H:
		var p: Node3D = teil("Rohr_%d" % int(art[i])); p.position = _ort(i); p.rotation.z = -PI * 0.5 * int(dreh[i]); _platten.append(p)
	_tank.position = _ort(von * B) + Vector3(-FELD * 0.5 - 0.20, 0, 0.03); _brunnen.position = _ort(nach * B + B - 1) + Vector3(FELD * 0.5 + 0.22, 0.02, 0.03)
	_strahl.position = _brunnen.position + Vector3(0, 0.10, 0); _fliessen()

## Mit welchen Drehungen verbindet Feld i die Richtungen a und b?
func _geht(i: int, a: int, b: int) -> Array:
	var aus: Array = []
	for d in 4:
		dreh[i] = d; var r: Array = arme(i)
		if r.has(a) and r.has(b): aus.append(d)
	return aus

## Wohin kommt das Wasser? Färbt alle nassen Rohre.
func _fliessen() -> bool:
	var alt: Array = nass; nass = []; var am_ziel: bool = false; var offen: Array = []; var start: int = von * B
	if arme(start).has(LINKS): offen.append(start); nass.append(start)
	while not offen.is_empty():
		var i: int = offen.pop_back(); var p := Vector2i(i % B, i / B)
		for a in arme(i):
			if p == Vector2i(B - 1, nach) and a == RECHTS: am_ziel = true
			var q: Vector2i = p + SCHRITT[a]
			if q.x < 0 or q.y < 0 or q.x >= B or q.y >= H: continue
			var j: int = q.y * B + q.x
			if not nass.has(j) and arme(j).has((int(a) + 2) % 4): nass.append(j); offen.append(j)
	for i in _platten.size():
		if alt.has(i) != nass.has(i): _faerben(_platten[i], nass.has(i))
	var gut_: int = 0
	for i in loesung: gut_ += 1 if nass.has(i) else 0
	_anteil = float(gut_) / loesung.size()
	return am_ziel

func _faerben(p: Node3D, an: bool) -> void:
	for m in p.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		for s in mi.mesh.get_surface_count():
			var stoff_: Material = mi.mesh.surface_get_material(s)
			if stoff_ != null and "Metall" in stoff_.resource_name: mi.set_surface_override_material(s, _wasser if an else null)

func schritt(dt: float) -> void:
	_pause -= dt
	var s: int = clampi(roundi((zeiger.x + 1.0) * 0.5 * (B - 1)), 0, B - 1); var r: int = clampi(roundi((1.0 - zeiger.y) * 0.5 * (H - 1)), 0, H - 1); wahl = r * B + s
	_marke.position = _marke.position.lerp(_ort(wahl) + Vector3(0, -FELD * 0.5, 0.055), minf(1.0, dt * 20.0))
	for i in _platten.size():
		var p: Node3D = _platten[i]; p.rotation.z = lerp_angle(p.rotation.z, -PI * 0.5 * int(dreh[i]), minf(1.0, dt * 18.0)); p.position.z = lerpf(p.position.z, 0.03 if i == wahl else 0.0, minf(1.0, dt * 12.0))
	if _strahl.emitting:
		if _pause <= 0.0:
			if geloest >= plaene: fertig = true
			else: _neuer_plan(); _pause = 0.15; _wort = "Der nächste Plan"
		return
	if gedrueckt and _pause <= 0.0:
		dreh[wahl] = (int(dreh[wahl]) + 1) % 4; _pause = 0.05; klang.emit("pick", 1.3); var vorher: int = nass.size()
		if _fliessen(): geloest += 1; _anteil = 0.0; _pause = 1.1; _strahl.emitting = true; _wort = "Es sprudelt!"; klang.emit("splash", 1.1)
		elif nass.size() > vorher: _wort = "Das Wasser läuft weiter"; klang.emit("water", 1.5)
