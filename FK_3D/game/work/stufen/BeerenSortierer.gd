extends "res://game/work/stufen/BeerenSauger.gd"
## Beeren ab Stufe 5: Der große Beerensauger mit Weiche. Rot und Blau wachsen am selben Strauch, und im Rohr sitzt die Weiche aus Stufe 2.

var weiche: int = 0                             # 0 = rotes Glas, 1 = blaues Glas
var _glaeser: Array = []
var _klappe: Node3D = null
var _lampe: MeshInstance3D = null
var _gold: CPUParticles3D = null

func titel() -> String: return "Der große Beerensauger"
func hilfe() -> String: return "Maus oder Pfeiltasten: Saugrohr über reife Beeren halten. [E]: Weiche umstellen, Rot ins rote Glas, Blau ins blaue"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 2, "t": 17.0, "v": 8.0, "s": [
	["m", "Das Saugrohr kennst du: Halt es auf reife Beeren, grüne verstopfen es."],
	["s", "Neu: Es reifen rote und blaue. Die Lampe an der Weiche zeigt, in welches Glas gerade gesaugt wird."],
	["e", "[E] drücken: Die Weiche springt um. Erst umstellen, dann saugen!"]]}

func _farbe() -> int: return zufall.randi_range(0, 1)

func aufbauen() -> void:
	super.aufbauen(); anzahl = menge(24, 6); _wort = "Schau auf die Lampe"; _glaeser = [_glas]; _glas.position = Vector3(0.74, 0.0, 0.10)
	var g2 := Node3D.new(); g2.position = Vector3(1.06, 0.0, 0.10); add_child(g2); _glaeser.append(g2)
	var g := CylinderMesh.new(); g.top_radius = 0.13; g.bottom_radius = 0.13; g.height = 0.42; form(g, stoff(Color(0.85, 0.96, 0.97, 0.28), 0.0, true), Vector3(0, 0.22, 0), g2)
	for i in 2:
		for y in [0.015, 0.44]: walze(0.145, 0.045, (FARBE[i] as Color).lerp(Color("d9b25a"), 0.25), Vector3(0, y, 0), _glaeser[i])
	_klappe = Node3D.new(); _klappe.position = Vector3(0.90, 0.66, 0.10); add_child(_klappe); quader(Vector3(0.26, 0.03, 0.12), Color("ddb27c"), Vector3.ZERO, _klappe); walze(0.05, 0.13, Color("d9b25a"), Vector3.ZERO, _klappe).rotation.x = PI * 0.5
	_lampe = kugel(0.055, FARBE[0], Vector3(0.90, 0.84, 0.12), null, 1.2); _gold = splitter(Color("ffc15e"), Vector3(0.90, 0.9, 0.1), 50, 0.022)

func schritt(dt: float) -> void:
	_pause -= dt
	if gedrueckt and _pause <= 0.0: _pause = 0.18; weiche = 1 - weiche; _glas = _glaeser[weiche]; klang.emit("pick", 1.4 + 0.3 * weiche); _wort = "Weiche auf %s" % ["Rot", "Blau"][weiche]
	_klappe.rotation.z = lerpf(_klappe.rotation.z, 0.55 if weiche == 0 else -0.55, minf(1.0, dt * 16.0)); farbe(_lampe, FARBE[weiche], 1.2)
	if _schluss >= 0.0: abschluss(dt, 1.6); return
	super.schritt(dt)
	if fertig: fertig = false; _schluss = 0.0; _gold.restart(); klang.emit("anvil", 1.5); _wort = "Sauber sortiert!" if guete() > 0.8 else "Alles abgeerntet"

func _einfuellen(n: Node3D, b: Dictionary) -> void:
	_ins_glas(n, _glas)
	if int(b["farbe"]) == weiche: _punkte += 1.0; _wort = "Schwupp, ins richtige Glas!"; klang.emit("bubble", 1.6 + 0.3 * weiche)
	else: strafe(0.4); _wort = "Oh, falsches Glas"; klang.emit("rustle", 0.7)

func zug() -> Array:
	var z: Array = super.zug(); var i: int = -1
	for k in S * Z:
		if not (beeren[k] as Dictionary).is_empty() and zeiger_fuer(k).distance_to(z[0]) < 0.01: i = k
	if i < 0 or int(beeren[i]["farbe"]) == weiche: return [z[0], false]
	return [zeiger, _pause <= -0.1]
