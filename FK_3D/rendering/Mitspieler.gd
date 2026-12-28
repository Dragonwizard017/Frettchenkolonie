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

## nr: Spielernummer, von ihr hängt die Farbe ab (FerretLook.SPIELER)
func einrichten(wer: String, nr: int) -> void:
	_figur = WorldRenderer3D.FERRET_SCENE.instantiate() as Node3D
	_figur.scale = Vector3.ONE * WorldRenderer3D.FERRET_MODEL_SCALE; add_child(_figur)
	_anim = _figur.find_child("AnimationPlayer", true, false) as AnimationPlayer
	FerretAnimUtil.ensure_loops(_anim)
	FerretLook.anziehen(_figur, FerretLook.spieler(nr))
	var l := Label3D.new(); l.name = "Name"; l.text = wer; l.font = UITheme.font_title(); l.font_size = 48; l.pixel_size = 0.0065; l.outline_size = 14
	l.modulate = (FerretLook.spieler(nr)["farbe"] as Color).lightened(0.25); l.outline_modulate = UITheme.C_PANEL_DEEP
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.position.y = 1.55; add_child(l); _schild = l
	visible = false

## raum: der geladene Innenraum, wenn der Mitspieler genau dort drin ist, sonst null
func zeigen(s: Dictionary, dt: float, raum: Node3D = null) -> void:
	var haus: Vector2i = s["haus"]
	visible = bool(s["sichtbar"]) and (haus == Mehrspieler.DRAUSSEN or raum != null)
	if not visible: _neu = true; return
	if haus != _haus: _haus = haus; _neu = true; _ebene(self, 1 if haus == Mehrspieler.DRAUSSEN else InteriorRoom.EBENE)
	var ziel: Vector3 = s["pos"] + (raum.global_position if raum != null else Vector3.ZERO)
	if _neu or global_position.distance_to(ziel) > 8.0: global_position = ziel; _yaw = float(s["yaw"]); _blick = _yaw + PI; rotation.y = _blick; _neu = false
	var k: Camera3D = get_viewport().get_camera_3d()          # aus der Kolonie-Ansicht wäre der Name sonst winzig
	if k != null: _schild.scale = Vector3.ONE * (maxf(1.0, k.size / 9.0) if k.projection == Camera3D.PROJECTION_ORTHOGONAL else clampf(k.global_position.distance_to(global_position) / 6.0, 0.6, 3.0))
	var vorher: Vector3 = global_position
	global_position = global_position.lerp(ziel, 1.0 - exp(-10.0 * dt))
	var weg := Vector2(global_position.x - vorher.x, global_position.z - vorher.z)
	var tempo: float = weg.length() / maxf(dt, 0.001)
	if tempo > 0.5: _blick = weg.angle_to(Vector2(0.0, 1.0)); _yaw = float(s["yaw"])        # läuft: schaut dahin, wo es hinläuft
	elif absf(angle_difference(_yaw, float(s["yaw"]))) > 0.05: _yaw = float(s["yaw"]); _blick = _yaw + PI      # steht und sieht sich um
	rotation.y = lerp_angle(rotation.y, _blick, 1.0 - exp(-10.0 * dt))
	var clip: String = "Run" if tempo > 0.5 else "Idle"
	if _anim != null and _anim.has_animation(clip) and _anim.current_animation != clip: _anim.play(clip, 0.18)

static func _ebene(n: Node, e: int) -> void:
	if n is VisualInstance3D: (n as VisualInstance3D).layers = e
	for c in n.get_children(): _ebene(c, e)
