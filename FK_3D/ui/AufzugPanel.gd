class_name AufzugPanel
extends PanelContainer
## Aufzug im Frettchenbaum (v16.51): Wohin? Ein Knopf je Etage, die oberste steht oben. Geht auch mit den Tasten 1 bis 5.

signal gewaehlt(etage: int)
var _liste: VBoxContainer = null
var _hier: int = 1

func _ready() -> void:
	name = "AufzugPanel"; theme = UITheme.get_theme(); hide(); MenuManager.register(self)
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH; grow_vertical = Control.GROW_DIRECTION_BOTH
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 8); add_child(vb)
	vb.add_child(UITheme.dialog_header("🛗 Wohin?", hide)); vb.add_child(HSeparator.new())
	_liste = VBoxContainer.new(); _liste.add_theme_constant_override("separation", 8); vb.add_child(_liste)

func zeigen(etagen: int, hier: int) -> void:
	_hier = hier
	for c in _liste.get_children(): _liste.remove_child(c); c.queue_free()
	for k in range(etagen, 0, -1):
		var b: Button = UITheme.btn("%d  ·  %s%s" % [k, BaumRaum.NAMEN[k - 1], "  (du bist hier)" if k == hier else ""], "PrimaryButton" if k != hier else "", Vector2(360, 48))
		b.name = "Etage_%d" % k; b.tooltip_text = str(BaumRaum.WOZU[k - 1]); b.disabled = k == hier; b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(waehlen.bind(k)); _liste.add_child(b)
	show(); reset_size(); set_anchors_and_offsets_preset(Control.PRESET_CENTER)

func waehlen(k: int) -> void:
	if not visible or k == _hier or not _liste.has_node("Etage_%d" % k): return
	hide(); gewaehlt.emit(k)
