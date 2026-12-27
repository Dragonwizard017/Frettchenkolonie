## StoryPanel.gd (v16.22)
## Freddy meldet sich: kurze Karte am unteren Rand zum Start eines Kapitels, großes Fenster zum Finale.
## Das Kapitel-Fenster pausiert nichts und blockiert keine Klicks daneben; das Finale hält die Zeit an.
extends Control

const FREDDY: String = "res://assets/icons/freddy.svg"
var _card: PanelContainer = null
var _title: Label = null
var _text: Label = null
var _finale: Control = null
var _finale_stats: Label = null
var _pending: int = -1       # Kapitel, das nach Tutorial/Menü gezeigt werden soll
var _pending_finale: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_card()
	_build_finale()
	GoalSys.chapter_started.connect(func(i: int): _pending = i)
	GoalSys.finale_reached.connect(func(): _pending_finale = true)
	GameState.state_changed.connect(func(s: GameState.State):
		visible = s == GameState.State.PLAYING or s == GameState.State.PAUSED
		if s in [GameState.State.MAIN_MENU, GameState.State.WORLD_CREATION, GameState.State.LOAD_SCREEN, GameState.State.GAME_OVER]:
			_pending = -1; _pending_finale = false; _card.hide(); _finale.hide())

func _portrait(px: float) -> TextureRect:
	var t := TextureRect.new(); t.texture = load(FREDDY)
	t.custom_minimum_size = Vector2(px, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _build_card() -> void:
	_card = UITheme.panel("Dialog"); _card.name = "ChapterCard"
	_card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_card.anchor_left = 0.5; _card.anchor_right = 0.5; _card.anchor_top = 1.0; _card.anchor_bottom = 1.0
	_card.offset_left = -250; _card.offset_right = 330; _card.offset_bottom = -24; _card.offset_top = -25
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.visible = false
	add_child(_card)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 16); _card.add_child(hb)
	hb.add_child(_portrait(84))
	var vb := VBoxContainer.new(); vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_child(vb)
	_title = UITheme.lbl("", "PanelTitle"); vb.add_child(_title)
	_text = UITheme.lbl(""); _text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(380, 0); vb.add_child(_text)
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_END; vb.add_child(row)
	var ok := UITheme.btn("Los geht's!", "PrimaryButton"); ok.name = "OkBtn"
	ok.pressed.connect(func(): _card.hide()); row.add_child(ok)

func _build_finale() -> void:
	_finale = Control.new(); _finale.name = "Finale"
	_finale.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_finale.mouse_filter = Control.MOUSE_FILTER_STOP
	_finale.visible = false
	add_child(_finale)
	var dim := ColorRect.new(); dim.color = Color(0.06, 0.04, 0.02, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; _finale.add_child(dim)
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _finale.add_child(cc)
	var box := UITheme.panel("Dialog"); box.custom_minimum_size = Vector2(560, 0); cc.add_child(box)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 14); box.add_child(vb)
	vb.add_child(_portrait(128))
	var t := UITheme.lbl("Das große Frettchenfest!", "Title"); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 36); vb.add_child(t)
	var msg := UITheme.lbl("Aus fünf Frettchen und einem Bauhof ist eine richtige Heimat geworden. Danke, dass du auf uns aufgepasst hast! Heute wird getanzt, und morgen bauen wir weiter, wenn du magst.")
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.custom_minimum_size = Vector2(500, 0); vb.add_child(msg)
	_finale_stats = UITheme.lbl("", "Muted"); _finale_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_finale_stats)
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 12); vb.add_child(row)
	var go := UITheme.btn("Weiterspielen", "PrimaryButton", Vector2(200, 0)); go.name = "ContinueBtn"
	go.pressed.connect(_close_finale)
	row.add_child(go)

## Während des Finales tanzen alle (die Clips laufen auch, wenn die Spielzeit steht).
const DANCE: Array = ["Jump_Joy", "Dance", "Pet"]
func _dance() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	for i in PopMgr.ferrets.size():
		var fe: FerretEntity = PopMgr.ferrets[i]
		fe.react_clip = str(DANCE[(int(now / 1.4) + i) % DANCE.size()])
		fe.react_until = now + 1.0

func _process(_dt: float) -> void:
	if _finale.visible: _dance()
	if GameState.current_state != GameState.State.PLAYING or GameState.tutorial_active: return
	if MenuManager.is_any_open(): return
	if Probe.aktiv != null: _pending = -1; _pending_finale = false   # Probierwelt: Freddy stört nicht beim Testen
	if _pending_finale:
		_pending_finale = false; _open_finale()
	elif _pending >= 0 and not _finale.visible:
		_open_chapter(_pending); _pending = -1

func _open_chapter(i: int) -> void:
	var ch: Dictionary = GoalSys.CHAPTERS[i] as Dictionary
	_title.text = "Kapitel %d: %s" % [i + 1, str(ch["title"])]
	_text.text = str(ch["text"])
	_card.show()
	UISounds.play("done")

func _open_finale() -> void:
	_card.hide()
	var born: int = AchievementSys.lifetime_births
	_finale_stats.text = "%d Tage  ·  %d Frettchen  ·  %d Geburten  ·  %d Waren per Zug  ·  %d Gebäude" % [
		DayNight.day_count + 1, PopMgr.get_count(), born, int(GoalSys.freight_total()), BuildingSys.buildings.size()]
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	move_to_front()   # auch über Meldungen und Erfolgs-Karten
	_finale.show()
	UISounds.play("done")
	_pause(true)

func _close_finale() -> void:
	_finale.hide()
	for f in PopMgr.ferrets: (f as FerretEntity).react_until = 0.0
	_pause(false)
	GameState.notify("Freies Spiel: Baue, was dir Spaß macht!", Color(0.9, 0.66, 0.25))

func _pause(on: bool) -> void:
	var gc: Node = get_tree().root.find_child("GameScreen", true, false)
	if gc != null and gc.has_method("set_simulation_paused"): gc.call("set_simulation_paused", on)
