## GoalPanel.gd (v16.16)
## Kleine Ziele-Liste fuer den Spieleinstieg. Sitzt unter der rechten HUD-Spalte,
## ueberlappt daher weder Bau-Menue noch Tutorial-Box. Waehrend des Tutorials
## und im Pausenmenue ausgeblendet; danach automatisch sichtbar.
extends Control

const WIDTH: float = 236.0
const MARGIN: float = 8.0

var _box: PanelContainer = null
var _toggle: Button = null
var _list: VBoxContainer = null
var _rows: Dictionary = {}          # goal-id -> {"icon": Label, "title": Label, "hint": Label}
var _collapsed: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	GoalSys.goal_completed.connect(func(_id): _refresh())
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
	_toggle.tooltip_text = "Ziele ein- oder ausblenden"
	_toggle.pressed.connect(_toggle_list)
	vb.add_child(_toggle)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	vb.add_child(_list)

	for g in GoalSys.GOALS:
		var gd: Dictionary = g as Dictionary
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_list.add_child(row)

		var ic := UITheme.lbl(str(gd.get("icon", "•")), "Chip")
		ic.custom_minimum_size = Vector2(22, 0)
		ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(ic)

		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 0)
		row.add_child(tv)

		var title := UITheme.lbl(str(gd.get("title", "")), "Chip")
		tv.add_child(title)

		var hint := UITheme.lbl(str(gd.get("hint", "")), "Small")
		tv.add_child(hint)

		var check := UITheme.lbl("☐", "Chip")
		check.custom_minimum_size = Vector2(18, 0)
		check.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(check)

		_rows[str(gd.get("id", ""))] = {"icon": ic, "title": title, "hint": hint, "check": check}

func _toggle_list() -> void:
	_collapsed = not _collapsed
	_list.visible = not _collapsed
	_refresh()
	_place()

func _refresh() -> void:
	if _toggle == null: return
	_toggle.text = "🎯 Ziele  %d/%d  %s" % [GoalSys.get_completed_count(), GoalSys.get_total_count(),
		"▸" if _collapsed else "▾"]
	for g in GoalSys.GOALS:
		var gd: Dictionary = g as Dictionary
		var id: String = str(gd.get("id", ""))
		if not _rows.has(id): continue
		var r: Dictionary = _rows[id] as Dictionary
		var done: bool = GoalSys.is_complete(id)
		(r["icon"] as Label).modulate = Color(1, 1, 1, 1.0 if done else 0.75)
		var title: Label = r["title"] as Label
		var hint: Label = r["hint"] as Label
		var check: Label = r["check"] as Label
		if done:
			title.add_theme_color_override("font_color", UITheme.C_GOOD)
			hint.text = "Erledigt"
			check.text = "✅"
		else:
			title.remove_theme_color_override("font_color")
			hint.text = str(gd.get("hint", ""))
			check.text = "☐"
	_place()

func _place() -> void:
	if _box == null: return
	var vp: Vector2 = get_viewport_rect().size
	var top: float = 300.0
	var col := get_node_or_null("../HUD/RightColumn") as Control
	if col != null:
		top = maxf(300.0, col.get_global_rect().end.y + 8.0)
	# Bei sehr kleinen Hoehen notfalls oben an die TopBar ruecken.
	top = clampf(top, 44.0, maxf(44.0, vp.y - 80.0))
	_box.size = Vector2(WIDTH, 0)
	_box.position = Vector2(vp.x - WIDTH - MARGIN, top)

func _process(_dt: float) -> void:
	var show_it: bool = GameState.current_state == GameState.State.PLAYING \
		and not GameState.tutorial_active and not MenuManager.is_any_open()
	if visible != show_it:
		visible = show_it
	if not show_it: return
	_place()
