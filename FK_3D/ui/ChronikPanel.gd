class_name ChronikPanel
extends PanelContainer
## Chronik der Kolonie (v16.51), liegt in der Sternenkuppel des Frettchenbaums. Einträge kommen aus GoalSys.merken().

var _zahlen: Label = null
var _liste: VBoxContainer = null

func _ready() -> void:
	name = "ChronikPanel"; theme = UITheme.get_theme(); hide(); MenuManager.register(self)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -290; offset_right = 290; offset_top = -290; offset_bottom = 290
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 8); add_child(vb)
	vb.add_child(UITheme.dialog_header("📖 Chronik der Kolonie", hide)); vb.add_child(HSeparator.new())
	_zahlen = UITheme.lbl("", "Muted"); _zahlen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; vb.add_child(_zahlen)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; vb.add_child(sc)
	_liste = VBoxContainer.new(); _liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _liste.add_theme_constant_override("separation", 6); sc.add_child(_liste)

func zeigen() -> void:
	_zahlen.text = "Tag %d  ·  %d Frettchen  ·  %d Geburten  ·  %d Gebäude  ·  %d Winter und %d Dürren überstanden" % [DayNight.day_count + 1, PopMgr.get_count(),
		AchievementSys.lifetime_births, BuildingSys.buildings.size(), GoalSys.winters_survived, GoalSys.droughts_survived]
	for c in _liste.get_children(): _liste.remove_child(c); c.queue_free()
	for i in range(GoalSys.chronik.size() - 1, -1, -1):
		var e: Array = GoalSys.chronik[i]; _zeile("Tag %d" % int(e[0]), "%s %s" % [e[1], e[2]])
	_zeile("Tag 1", "🏕️ Fünf Frettchen lassen sich unter einem kleinen Baum nieder")
	show()

func _zeile(tag: String, satz: String) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); _liste.add_child(h)
	var a: Label = UITheme.lbl(tag, "Muted"); a.custom_minimum_size = Vector2(72, 0); h.add_child(a)
	var b: Label = UITheme.lbl(satz); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; h.add_child(b)
