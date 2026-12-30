extends "res://game/work/StampGame.gd"
## Rathaus ab Stufe 3: Dieselben Stempel, aber manche Anträge haben zwei Wünsche und brauchen beide Stempel, von links nach rechts.
## RatDampf (4) und RatFoto (5) bauen darauf auf.

var zweites: int = -1                            # zweiter Wunsch, -1 = keiner
var _gut: bool = false
var _bleibt: bool = false
var _zeichen2: Node3D = null

func titel() -> String: return "Zwei Wünsche, zwei Stempel"
func hilfe() -> String: return "Stempel wählen, [E] stempeln. Zwei Bilder auf dem Antrag: erst der linke, dann der rechte. Ohne Siegel: zurück"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 14.0, "s": [
	["m", "Zum passenden Stempel gehen, wie du es kennst."],
	["s", "Neu: Manche Anträge haben zwei Bilder. Dann erst den Stempel für das linke, danach den für das rechte."],
	["e", "[E]: stempeln. Fehlt das rote Siegel, gehört das rote Kreuz darauf."]]}

func doppelt() -> float: return 0.50
func _neuer() -> void:
	if _bleibt: _bleibt = false; _gut = false; bild_ = zweites; zweites = -1; _liegt = 0.0; geduld = 1.0; _wort = "Und dazu: " + str(WORUM[bild_]); klang.emit("rustle", 1.7); return
	super._neuer(); _gut = false; zweites = -1
	if gesiegelt and zufall.randf() < doppelt() and gezaehlt < anzahl - 1:
		zweites = (bild_ + zufall.randi_range(1, 2)) % 3; (_antrag.get_child(1) as Node3D).position.x = -0.085; (_antrag.get_child(1) as Node3D).scale = Vector3.ONE * 0.8
		var z: Node3D = teil("Anliegen_%d" % zweites, _antrag); z.position = Vector3(0.085, 0.014, -0.085); z.scale = Vector3.ONE * 0.8

func _aufdruck() -> void: _gut = wahl == passend(); super._aufdruck()
func _weg_damit() -> void:
	if zweites >= 0 and _gut and _antrag != null: _bleibt = true; return
	super._weg_damit()
