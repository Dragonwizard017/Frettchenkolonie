## AchievementToast.gd
## Feature (v11.8, Achievement-System): auffälligerer Popup-Effekt für
## freigeschaltete Erfolge, zusätzlich zur unauffälligen Notification-Zeile
## (siehe AchievementSystem._unlock()). Baut strukturell auf NotificationLayer.gd
## auf, aber grösser/prominenter, mittig oben, mit Icon + Name + Fade-In/-Out.
extends Control

const DISPLAY_DURATION := 3.0

func _ready() -> void:
	AchievementSys.achievement_unlocked_toast.connect(func(id: String): _wartend.append(id); set_process(true))
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## v16.29: einer nach dem anderen, und nie mitten in ein laufendes Minispiel hinein
var _wartend: Array = []
var _zeigt: Control = null

func _process(_dt: float) -> void:
	if _wartend.is_empty(): set_process(false); return
	if is_instance_valid(_zeigt): return
	var im: InteriorManager = get_tree().get_first_node_in_group("innen") as InteriorManager
	if im != null and im.arbeitet(): return
	_show_toast(str(_wartend.pop_front()))

func _show_toast(id: String) -> void:
	if not AchievementSys.ACHIEVEMENTS.has(id): return
	var ad: Dictionary = AchievementSys.ACHIEVEMENTS[id]

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UITheme.C_PANEL, 0.97)
	sb.border_color = UITheme.C_ACCENT
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18; sb.content_margin_right = 18
	sb.content_margin_top = 10;  sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 10); panel.add_child(hb)
	var icon_lbl := Label.new()
	icon_lbl.text = str(ad.get("icon", "🏆"))
	icon_lbl.add_theme_font_size_override("font_size", 26)
	hb.add_child(icon_lbl)

	var vb := VBoxContainer.new(); hb.add_child(vb)
	var top_lbl := Label.new()
	top_lbl.text = "Erfolg freigeschaltet!"
	top_lbl.add_theme_font_size_override("font_size", 12)
	top_lbl.add_theme_color_override("font_color", UITheme.C_ACCENT_HI)
	vb.add_child(top_lbl)
	var name_lbl := Label.new()
	name_lbl.text = str(ad.get("name", id))
	name_lbl.add_theme_font_size_override("font_size", 16)
	name_lbl.add_theme_color_override("font_color", UITheme.C_ACCENT_HI)
	vb.add_child(name_lbl)

	add_child(panel); _zeigt = panel
	# Zentriert, etwas oberhalb der Bildschirmmitte - deutlich sichtbar, aber
	# ohne die normale Notification-Zeile darunter zu verdecken (siehe
	# NotificationLayer.gd, das ab y=80 nach unten wächst).
	panel.modulate.a = 0.0
	await get_tree().process_frame
	panel.position = Vector2(get_viewport_rect().size.x * 0.5 - panel.size.x * 0.5, _ziel_y(panel) + 24.0)

	var tw_in := create_tween()
	tw_in.tween_property(panel, "modulate:a", 1.0, 0.3)
	tw_in.parallel().tween_property(panel, "position:y", _ziel_y(panel), 0.3)

	# Bug-Fix (v11.17): Timer als Kind-Node von "panel" statt eines vom
	# SceneTree unabhängigen get_tree().create_timer() - siehe
	# NotificationLayer.gd für die ausführliche Begründung ("Lambda
	# capture at index 0 was freed"-Fehlerklasse).
	var t := Timer.new()
	t.wait_time = DISPLAY_DURATION
	t.one_shot = true
	panel.add_child(t)
	t.timeout.connect(func():
		var tw_out := create_tween()
		tw_out.tween_property(panel, "modulate:a", 0.0, 0.5)
		tw_out.tween_callback(panel.queue_free)
	)
	t.start()

## Zielhöhe: unteres Drittel, aber immer über der Bauleiste.
func _ziel_y(panel: Control) -> float:
	return minf(get_viewport_rect().size.y * 0.64, UITheme.free_bottom(self) - panel.size.y - 16.0)
