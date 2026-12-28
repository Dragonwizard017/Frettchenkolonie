class_name Mitspieler
extends Node3D
## Das Frettchen eines anderen Spielers, mit Namen darüber. Bewegt sich weich zu der Stelle, die zuletzt gemeldet wurde.

const FARBEN: Array = ["f2a93b", "71b6e8", "8cc16a", "e5708c"]      # je Spielernummer, 0 = Gastgeber
var _figur: Node3D = null
var _anim: AnimationPlayer = null
var _neu: bool = true
var _yaw: float = 0.0
var _blick: float = 0.0
var _schild: Label3D = null

func einrichten(wer: String, nr: int) -> void:
	_figur = WorldRenderer3D.FERRET_SCENE.instantiate() as Node3D
	_figur.scale = Vector3.ONE * WorldRenderer3D.FERRET_MODEL_SCALE; add_child(_figur)
	_anim = _figur.find_child("AnimationPlayer", true, false) as AnimationPlayer
	FerretAnimUtil.ensure_loops(_anim)
	FerretLook.anziehen(_figur, {"fell": posmod(nr, 3), "teile": ["Halstuch"], "farbe": Color(FARBEN[posmod(nr, FARBEN.size())])})
	var l := Label3D.new(); l.name = "Name"; l.text = wer; l.font = UITheme.font_title(); l.font_size = 48; l.pixel_size = 0.0065; l.outline_size = 14
	l.modulate = Color(FARBEN[posmod(nr, FARBEN.size())]).lightened(0.25); l.outline_modulate = UITheme.C_PANEL_DEEP
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.position.y = 1.55; add_child(l); _schild = l
	visible = false

func zeigen(s: Dictionary, dt: float) -> void:
	visible = bool(s["sichtbar"])
	if not visible: _neu = true; return
	var ziel: Vector3 = s["pos"]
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
