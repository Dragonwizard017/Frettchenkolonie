## GoalPanel.gd (v16.16, Kapitel seit v16.22)
## Freddys aktuelle Aufträge unter der rechten HUD-Spalte. Während Tutorial, Menüs und Frettchenmodus
## ausgeblendet; nach dem Finale verschwindet die Liste (freies Spiel).
extends Control

const WIDTH: float = 290.0
const MARGIN: float = 8.0

var _box: PanelContainer = null
var _toggle: Button = null
var _list: VBoxContainer = null
var _rows: Dictionary = {}          # goal-id -> {"title": Label, "hint": Label, "check": Label, "goal": Dictionary}
var _collapsed: bool = false
var _built_for: String = ""         # Kapitel + Kartenart, für die die Zeilen gebaut sind
var _fp: bool = false
var _tick: float = 0.0
var _karte: Control = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	GoalSys.goal_completed.connect(func(_id): _refresh())
	GoalSys.chapter_started.connect(func(_i): _refresh())
	GameState.fp_mode_changed.connect(func(on: bool): _fp = on)
	_refresh()

func _build_ui() -> void:
	_box = UITheme.panel("FloatPanel")
	_box.name = "GoalBox"
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	_box.add_child(vb)
	_toggle = UITheme.btn("", "GhostButton", Vector2(0, 28))
	_toggle.focus_mode = Control.FOCUS_NONE
	_toggle.tooltip_text = "Aufträge ein- oder ausblenden"
	_toggle.clip_text = true
	_toggle.add_theme_font_size_override("font_size", 14)
	_toggle.icon = load("res://assets/icons/freddy.svg")
	_toggle.expand_icon = true
	_toggle.pressed.connect(func():
		_collapsed = not _collapsed
		_list.visible = not _collapsed
		_refresh())
	vb.add_child(_toggle)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	vb.add_child(_list)

func _build_rows() -> void:
	for c in _list.get_children(): _list.remove_child(c); c.queue_free()
	_rows = {}
	for g in GoalSys.current_goals():
		var gd: Dictionary = g as Dictionary
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_list.add_child(row)
		var ic := UITheme.lbl(str(gd.get("icon", "")), "Chip")
		ic.custom_minimum_size = Vector2(22, 0)
		ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(ic)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 0)
		row.add_child(tv)
		var title := UITheme.lbl(str(gd.get("title", "")), "Chip"); tv.add_child(title)
		var hint := UITheme.lbl("", "Small"); hint.clip_text = true; hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; tv.add_child(hint)
		hint.tooltip_text = str(gd.get("hint", "")); hint.mouse_filter = Control.MOUSE_FILTER_PASS
		var check := UITheme.lbl("⬜", "Chip")
		check.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(check)
		_rows[str(gd["id"])] = {"title": title, "hint": hint, "check": check, "goal": gd}

func _refresh() -> void:
	if _toggle == null: return
	var key: String = "%d/%s" % [GoalSys.chapter, str(ExploreSys.enabled)]
	if key != _built_for:
		_built_for = key; _build_rows()
	_toggle.text = "%s  %d/%d" % [GoalSys.chapter_title(), GoalSys.get_completed_count(), GoalSys.get_total_count()]
	for id in _rows:
		var r: Dictionary = _rows[id] as Dictionary
		var gd: Dictionary = r["goal"] as Dictionary
		var done: bool = GoalSys.is_complete(str(id))
		var title: Label = r["title"] as Label
		var hint: Label = r["hint"] as Label
		(r["check"] as Label).text = "✅" if done else "⬜"
		if done:
			title.add_theme_color_override("font_color", UITheme.C_GOOD)
			hint.visible = false
		else:
			title.remove_theme_color_override("font_color")
			hint.visible = true
			var p: String = GoalSys.progress_text(gd)
			hint.text = str(gd.get("hint", "")) if p == "" else "%s · %s" % [p, str(gd.get("hint", ""))]
	_place()

func _place() -> void:
	if _box == null: return
	var vp: Vector2 = get_viewport_rect().size
	var top: float = 200.0
	var col := get_node_or_null("../HUD/RightColumn") as Control
	if col != null: top = col.get_global_rect().end.y + 8.0
	_box.size = Vector2(WIDTH, 0)
	# Bei kleinen Höhen nach oben rücken, statt unten aus dem Bild zu laufen.
	var platz: float = maxf(44.0, UITheme.free_bottom(self) - _box.size.y - MARGIN - (76.0 if TouchControlsSettings.enabled else 0.0))      # Platz für die runden Knöpfe
	var x: float = vp.x - WIDTH - MARGIN
	# Reicht der Platz unter der HUD-Spalte nicht, links daneben statt darüber
	if col != null and top > platz: x = col.get_global_rect().position.x - WIDTH - MARGIN
	_box.position = Vector2(x, clampf(top, 44.0, platz))
	# Offene Liste aus dem HUD geht vor (läge sonst darunter und bekäme keine Klicks)
	var hud := get_node_or_null("../HUD")
	_box.visible = hud == null or not (hud.call("popup_rect") as Rect2).intersects(_box.get_global_rect())

func _process(dt: float) -> void:
	var show_it: bool = GameState.current_state == GameState.State.PLAYING and Probe.aktiv == null and not GoalSys.finished \
		and not GameState.tutorial_active and not _fp and not MenuManager.is_any_open()
	if show_it and _karte == null: _karte = get_node_or_null("../UnlockExplainer") as Control
	if _karte != null and _karte.visible: show_it = false                # die Karte zu neuen Gebäuden steht an derselben Stelle
	if visible != show_it: visible = show_it
	if not show_it: return
	_tick += dt
	if _tick >= 0.5: _tick = 0.0; _refresh()
	else: _place()
