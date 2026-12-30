extends "res://game/work/StewGame.gd"
## Eintopf ab Stufe 3: Derselbe Kessel, dieselben Zutaten, aber der Topf ist größer. Über der Zutat steht, wie viele davon hinein sollen.

var rest: int = 1                                # so viele fehlen noch von der gesuchten Zutat
var _sperre: float = 0.0
var _zahl: Label3D = null

func titel() -> String: return "Der große Topf"
func hilfe() -> String: return "Unten: Zutat wählen, [E] so oft, wie die Zahl zeigt. Oben: Löffel bewegen und rühren"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 4, "t": 17.0, "s": [
	["s", "Kochen wie bisher. Neu: Über der hüpfenden Zutat steht, wie viele davon in den Topf sollen."],
	["e", "Unten die Zutat wählen und [E] genau so oft drücken, wie die Zahl zeigt."],
	["m", "Dann nach oben und kräftig rühren, sonst brennt es an."]]}
func meldung() -> String: return "Als Nächstes: %d × %s" % [rest, ZUTATEN[gesucht][1]] if ruehren >= 1.0 and hitze <= 0.75 else super.meldung()

func aufbauen() -> void:
	super.aufbauen(); dauer = 36.0; anzahl = maxi(2, roundi(8.0 * kurz)); rest = zufall.randi_range(2, 3)
	_zahl = schrift("", 0.17, Color("fff3d6"), Vector3.ZERO); _zahl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _zahl.no_depth_test = true; _zahl.outline_size = 26; _zahl.outline_modulate = Color("3a2417")

func schritt(dt: float) -> void:
	_sperre -= dt; super.schritt(dt); _zahl.visible = ruehren >= 1.0; _zahl.text = str(rest); _zahl.position = _platz(gesucht) + Vector3(0, 0.25, 0.02); _zahl.modulate = Color("ffd76a") if wahl == gesucht else Color("fff3d6")

func _hinein(i: int) -> void:
	if _sperre > 0.0: return
	_sperre = 0.10
	if i != gesucht: super._hinein(i); return
	if rest <= 1: super._hinein(i); rest = zufall.randi_range(1, 3); return
	rest -= 1; var n: Node3D = teil(str(ZUTATEN[i][0])); n.position = _platz(i); klang.emit("rustle", 1.5); werfen(n, Vector3(0, -0.04, 0), 0.35, 0.4, _platsch.bind(n))

func _platsch(n: Node3D) -> void: klang.emit("splash", 1.3); _drin.append(n)

func zug() -> Array:
	if ruehren < 1.0 or hitze > 0.55: return [Vector2(cos(zeit * 7.0), 0.4 + 0.5 * sin(zeit * 7.0)), false]
	return [Vector2(gesucht / 2.0 - 1.0, -0.8), wahl == gesucht and _sperre <= 0.0 and fmod(zeit, 0.30) < 0.05]
