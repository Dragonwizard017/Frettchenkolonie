class_name WorkHud
extends Control
## Anzeige während der Minispiele am Arbeitsplatz (v16.26): Titel, Zeit, Können, was gerade zu tun ist, am Ende das Ergebnis.

var _titel: Label = null
var _meldung: Label = null
var _hilfe: Label = null
var _zeit: ProgressBar = null
var _guete: ProgressBar = null
var _balken: Control = null
var _spiel: WorkGame = null

func _init() -> void:
	name = "WorkHud"; mouse_filter = Control.MOUSE_FILTER_IGNORE; visible = false
	theme = UITheme.get_theme()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p: PanelContainer = UITheme.panel(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(p)
	p.custom_minimum_size = Vector2(460, 0)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.offset_top = UITheme.U * 2
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", UITheme.U / 2); p.add_child(v)
	_titel = UITheme.lbl("", "Muted"); _meldung = UITheme.lbl("", "PanelTitle")
	for l in [_titel, _meldung]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	_balken = HBoxContainer.new(); _balken.add_theme_constant_override("separation", UITheme.U); v.add_child(_balken)
	_zeit = _reihe("Zeit"); _guete = _reihe("Können")
	_hilfe = UITheme.lbl("", "Muted"); _hilfe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(_hilfe)

func _reihe(text: String) -> ProgressBar:
	_balken.add_child(UITheme.lbl(text, "Muted"))
	var b := ProgressBar.new(); b.show_percentage = false; b.max_value = 1.0; b.step = 0.001; b.custom_minimum_size = Vector2(120, 10)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; _balken.add_child(b)
	return b

## wechsel: Es gibt noch andere Fassungen dieses Spiels ([G])
func zeigen(spiel: WorkGame, ware: String, wechsel: bool = false) -> void:
	_spiel = spiel
	_titel.text = TouchControlsSettings.text("%s %s   ·   [H] %s%s   ·   [ESC] abbrechen" % [WorkRewards.zeichen(ware), spiel.titel(), "selbst spielen" if spiel.vorfuehrung else "vormachen", "   ·   [G] andere Fassung" if wechsel else ""])
	_balken.visible = true; _hilfe.visible = true
	_meldung.add_theme_color_override("font_color", UITheme.C_TEXT)
	stand(); show()

func stand() -> void:
	_meldung.text = _spiel.meldung(); _hilfe.text = TouchControlsSettings.text(_spiel.hilfe())
	_zeit.value = 1.0 - _spiel.verlauf(); _guete.value = _spiel.guete()

func ergebnis(wort: String, zeile: String, gut: bool) -> void:
	_titel.text = wort; _meldung.text = zeile
	_meldung.add_theme_color_override("font_color", UITheme.C_GOOD if gut else UITheme.C_TEXT_MUTED)
	_balken.visible = false; _hilfe.visible = false
