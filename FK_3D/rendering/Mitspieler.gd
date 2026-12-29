class_name Mitspieler
extends Node3D
## Das Frettchen eines anderen Spielers, mit Namen darüber. Bewegt sich weich zu der Stelle, die zuletzt gemeldet wurde.

var _figur: Node3D = null
var _anim: AnimationPlayer = null
var _neu: bool = true
var _haus: Vector2i = Mehrspieler.DRAUSSEN
var _yaw: float = 0.0
var _blick: float = 0.0
var _schild: Label3D = null
var _tut: Label3D = null                         # was er gerade arbeitet, klein unter dem Namen
var _clip: String = ""
## Bewegung zu jeder Arbeit (WorkGame.SPIELE), Werkzeug dazu aus FerretTools
const BEWEGUNG: Dictionary = {"WOOD": "Chop", "STONE": "Mine", "IRON": "Mine", "COAL": "Shovel", "BERRIES": "Pick", "WATER": "Pump", "PUMP": "Pump", "SLUICE": "Pump",
	"BUILD": "Hammer", "MACHINES": "Hammer", "PLANKS": "Saw", "TOOLS": "Forge", "STEW": "Stir", "BREAD": "Stir", "COOKED_MEAT": "Stir", "SCIENCE": "Stir", "DYNAMITE": "Stir", "BATH": "Stir",
	"FOOD": "Stack", "PACK": "Stack", "SHUNT": "Stack", "WHEAT": "Shovel", "IRON_BARS": "Shovel", "STEEL": "Shovel", "MEAT": "Shoot", "BEETE": "Water", "SEED": "Plant",
	"PLAN": "Read", "STAMP": "Read", "STARS": "Scout", "SCOUT": "Scout", "DANCE": "Dance", "SPOT": "Dance", "RINGS": "Dance", "HIDE": "Sweep", "CRADLE": "Sweep", "CANDLE": "Sweep", "POLISH": "Sweep"}

## nr: Nummer der Farbe (FerretLook.SPIELER)
func einrichten(wer: String, nr: int) -> void:
	_figur = WorldRenderer3D.FERRET_SCENE.instantiate() as Node3D
	_figur.scale = Vector3.ONE * WorldRenderer3D.FERRET_MODEL_SCALE; add_child(_figur)
	_anim = _figur.find_child("AnimationPlayer", true, false) as AnimationPlayer
	FerretAnimUtil.ensure_loops(_anim)
	FerretLook.anziehen(_figur, FerretLook.spieler(nr))
	var l := Label3D.new(); l.name = "Name"; l.text = wer; l.font = UITheme.font_title(); l.font_size = 48; l.pixel_size = 0.0065; l.outline_size = 14
	l.modulate = (FerretLook.spieler(nr)["farbe"] as Color).lightened(0.25); l.outline_modulate = UITheme.C_PANEL_DEEP
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.position.y = 1.55; l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; add_child(l); _schild = l
	var t := Label3D.new(); t.name = "Tut"; t.font = UITheme.font_title(); t.font_size = 30; t.pixel_size = 0.0065; t.outline_size = 10; t.modulate = UITheme.C_TEXT; t.outline_modulate = UITheme.C_PANEL_DEEP
	t.billboard = BaseMaterial3D.BILLBOARD_ENABLED; t.no_depth_test = true; t.vertical_alignment = VERTICAL_ALIGNMENT_TOP; l.add_child(t); _tut = t
	visible = false

## raum: der geladene Innenraum, wenn der Mitspieler genau dort drin ist, sonst null
func zeigen(s: Dictionary, dt: float, raum: Node3D = null) -> void:
	var haus: Vector2i = s["haus"]
	visible = bool(s["sichtbar"]) and (haus == Mehrspieler.DRAUSSEN or raum != null)
	if not visible: _neu = true; return
	_groesse(1.0)
	if haus != _haus: _haus = haus; _neu = true; _ebene(self, 1 if haus == Mehrspieler.DRAUSSEN else InteriorRoom.EBENE)
	var ziel: Vector3 = s["pos"] + (raum.global_position if raum != null else Vector3.ZERO)
	if _neu or global_position.distance_to(ziel) > 8.0: global_position = ziel; _yaw = float(s["yaw"]); _blick = _yaw + PI; rotation.y = _blick; _neu = false
	_schild_groesse()
	var vorher: Vector3 = global_position
	global_position = global_position.lerp(ziel, 1.0 - exp(-10.0 * dt))
	var weg := Vector2(global_position.x - vorher.x, global_position.z - vorher.z)
	var tempo: float = weg.length() / maxf(dt, 0.001)
	if tempo > 0.5: _blick = weg.angle_to(Vector2(0.0, 1.0)); _yaw = float(s["yaw"])        # läuft: schaut dahin, wo es hinläuft
	elif absf(angle_difference(_yaw, float(s["yaw"]))) > 0.05: _yaw = float(s["yaw"]); _blick = _yaw + PI      # steht und sieht sich um
	rotation.y = lerp_angle(rotation.y, _blick, 1.0 - exp(-10.0 * dt))
	var tut: String = str(s["tut"])
	_bewegen("Run" if tempo > 0.5 else str(BEWEGUNG.get(tut, "Idle")), haus == Mehrspieler.DRAUSSEN and not tut in ["BERRIES", "WOOD", "STONE"])
	_schreiben(str(WorkGame.TAETIGKEIT.get(tut, "")))

## Fährt im Zug mit: sitzt fest auf seinem Platz
const AUF_WAGEN: float = 0.6                     # kleiner, sonst ragt es aus Wagen und Führerhaus
const IN_LOK: float = 0.4
func im_zug(pos: Vector3, yaw: float, lok: bool) -> void:
	if _haus != Mehrspieler.DRAUSSEN: _haus = Mehrspieler.DRAUSSEN; _ebene(self, 1)
	visible = true; _neu = true; global_position = pos; rotation.y = yaw
	_groesse(IN_LOK if lok else AUF_WAGEN); _schild_groesse(); _bewegen("Read" if lok else "Idle", false, false); _schreiben("")

func _groesse(g: float) -> void:
	_figur.scale = Vector3.ONE * WorldRenderer3D.FERRET_MODEL_SCALE * g; _schild.position.y = 1.55 * g + (0.1 if g < 1.0 else 0.0)

func _schreiben(t: String) -> void:
	if _tut.text != t: _tut.text = t

func _schild_groesse() -> void:
	var k: Camera3D = get_viewport().get_camera_3d()          # aus der Kolonie-Ansicht wäre der Name sonst winzig
	if k != null: _schild.scale = Vector3.ONE * (maxf(1.0, k.size / 9.0) if k.projection == Camera3D.PROJECTION_ORTHOGONAL else clampf(k.global_position.distance_to(global_position) / 6.0, 0.6, 3.0))

## platz: Werkbank, Amboss und Co. gehören dazu. Drinnen stehen die echten schon da.
func _bewegen(clip: String, platz: bool, werkzeug: bool = true) -> void:
	if _anim == null or not _anim.has_animation(clip): clip = "Idle"
	if _anim != null and _anim.current_animation != clip: _anim.play(clip, 0.18)
	var neu: String = clip + str(platz) + str(werkzeug)
	if neu != _clip: _clip = neu; FerretTools.setzen(_figur, clip if werkzeug else "", "", platz); _ebene(_figur, 1 if _haus == Mehrspieler.DRAUSSEN else InteriorRoom.EBENE)

static func _ebene(n: Node, e: int) -> void:
	if n is VisualInstance3D: DoorPortal.auf_ebene(n as VisualInstance3D, e)
	for c in n.get_children(): _ebene(c, e)
