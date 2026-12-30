extends "res://game/work/PackGame.gd"
## Lager ab Stufe 3: Dasselbe Regal, aber volle Reihen fahren sofort zum Bahnhof ab, und alles darüber rutscht nach.
## Die Waren kommen vom Band und fallen nach einer Weile von selbst. LagerKran (5) baut darauf auf.

var kisten: Array = []                           # {"n", "s": Spalte, "b": Breite, "r": Reihe}
var frist: float = 3.0
var abgefahren: int = 0
var _uhr: MeshInstance3D = null

func titel() -> String: return "Volle Reihen fahren ab"
func hilfe() -> String: return "Platz wählen, [E] absetzen. Ist eine Reihe ganz voll, fährt sie ab. Nicht trödeln, sonst fällt die Ware von selbst"
func meldung() -> String: return super.meldung() + ("   %d Reihen abgefahren" % abgefahren if abgefahren > 0 else "")
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 5, "t": 13.0, "s": [
	["m", "Such wie bisher den Platz, an dem keine Lücke bleibt."],
	["s", "Neu: Ist eine Reihe ganz voll, fährt sie ab, und alles darüber rutscht nach."],
	["e", "[E]: absetzen. Der gelbe Balken zeigt, wie lange die Ware noch wartet."]]}

## Etwas großzügiger als das Grundspiel: Manche Reihenfolgen gehen nicht ganz ohne Lücke auf
func guete() -> float: return clampf((float(gepackt) / maxf(1.0, _summe) - 0.52) / 0.36, 0.0, 1.0)
func reihen_mehr() -> int: return maxi(0, roundi(4.0 * kurz))
func geduld() -> float: return lerpf(3.4, 2.2, verlauf()) * leicht
func aufbauen() -> void:
	super.aufbauen(); dauer = 39.0; var vorher: int = waren.size(); _liefern(reihen_mehr())
	for i in range(vorher, waren.size()): _summe += int(waren[i])
	_alle = waren.size(); frist = geduld(); _uhr = quader(Vector3(0.40, 0.018, 0.02), Color("ffd76a"), Vector3.ZERO, null, 0.5)

func schritt(dt: float) -> void:
	if _jetzt != null and _faellt < 0.0:
		frist -= dt
		if frist <= 0.0: gedrueckt = true
	super.schritt(dt); _uhr.visible = _jetzt != null and _faellt < 0.0
	if _uhr.visible: _uhr.position = Vector3(_jetzt.position.x, OBEN + 0.30, 0.05); _uhr.scale.x = clampf(frist / geduld(), 0.02, 1.0)

func _absetzen(b: int) -> void:
	var n: Node3D = _jetzt; var l: Vector2i = lage(spalte, b); var s: int = spalte; super._absetzen(b); frist = geduld()
	if l.x >= REIHEN: return
	n.position = Vector3(_mitte(s, b), BODEN + l.x * H, 0.0); kisten.append({"n": n, "s": s, "b": b, "r": l.x})
	for r in range(REIHEN - 1, -1, -1): _reihe_pruefen(r)

func _reihe_pruefen(r: int) -> void:
	var drin: Array = kisten.filter(func(k): return k["r"] == r); var belegt: int = 0
	for k in drin: belegt += int(k["b"])
	if belegt < SPALTEN: return
	abgefahren += 1; _wort = "Volle Reihe, gute Fahrt!"; klang.emit("anvil", 1.3 + 0.1 * abgefahren)
	for k in drin: kisten.erase(k); wegwerfen(k["n"], (k["n"] as Node3D).position + Vector3(1.6, 0.05, 0.25), 0.05, 0.5)
	for k in kisten:
		if int(k["r"]) > r: k["r"] = int(k["r"]) - 1; bewegung().tween_property(k["n"], "position:y", BODEN + int(k["r"]) * H, 0.18)
	for i in SPALTEN:                                                    # so hoch ist jede Spalte jetzt
		hoehe[i] = 0
		for k in kisten:
			if i >= int(k["s"]) and i < int(k["s"]) + int(k["b"]): hoehe[i] = maxi(int(hoehe[i]), int(k["r"]) + 1)
