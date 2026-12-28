class_name NetzAnfrage
extends PanelContainer
## Kleine Karte beim Gastgeber: Ein Gast möchte mitspielen. Hält das Spiel nicht an. Dieselbe Antwort geht auch im Pausenmenü (NetzPanel).

var _netz: Mehrspieler = null
var _text: Label = null
var _wer: int = 0

func _init(netz: Mehrspieler) -> void:
	_netz = netz; name = "NetzAnfrage"; theme_type_variation = "Dialog"; hide()

func _ready() -> void:
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 8); add_child(vb)
	_text = UITheme.lbl("", "Heading"); _text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(_text)
	var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 8); vb.add_child(z)
	var ja := UITheme.btn("Mitspielen lassen", "PrimaryButton", Vector2(0, 44)); ja.name = "Ja"; ja.pressed.connect(func(): _netz.erlauben(_wer, true)); z.add_child(ja)
	var nein := UITheme.btn("Nur zuschauen", "", Vector2(0, 44)); nein.name = "Nein"; nein.pressed.connect(func(): _netz.erlauben(_wer, false)); z.add_child(nein)
	_netz.geaendert.connect(zeigen); GameState.fp_mode_changed.connect(func(_an): zeigen()); GameState.state_changed.connect(func(_s): zeigen())
	resized.connect(_mitte); get_viewport().size_changed.connect(_mitte)

## Oben in der Mitte, unter der Bauleiste, die mit Touch oben liegt
func _mitte() -> void:
	position = Vector2((get_parent_control().size.x - size.x) * 0.5, 118.0)

func zeigen() -> void:
	_wer = 0
	if _netz.rolle == "gastgeber" and GameState.is_playing() and not bool(_netz.gc.get("_fp_mode")):
		for n in _netz.spieler:
			if _wer == 0 and _netz.spieler[n]["bittet"]: _wer = n
	visible = _wer != 0
	if visible: _text.text = "%s möchte mitspielen" % _netz.spieler[_wer]["name"]; reset_size(); _mitte(); move_to_front()
