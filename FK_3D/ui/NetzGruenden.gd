class_name NetzGruenden
extends PanelContainer
## Karte beim Gast, der eine eigene Kolonie bekommt: Platz antippen (GameController._handle_click), prüfen, gründen.

var _netz: Mehrspieler = null
var _text: Label = null
var _los: Button = null
var _ort: Vector2i = Vector2i(-1, -1)
var _gezeigt: Array = []

func _init(netz: Mehrspieler) -> void:
	_netz = netz; name = "NetzGruenden"; theme_type_variation = "Dialog"; hide()

func _ready() -> void:
	add_to_group("gruenden")
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 8); add_child(vb)
	_text = UITheme.lbl("", "Heading"); _text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _text.custom_minimum_size.x = 400; vb.add_child(_text)
	var z := HBoxContainer.new(); z.alignment = BoxContainer.ALIGNMENT_CENTER; z.add_theme_constant_override("separation", 8); vb.add_child(z)
	var zeig := UITheme.btn("Guten Platz zeigen", "", Vector2(0, 44)); zeig.name = "ZeigenBtn"; zeig.pressed.connect(vorschlagen); z.add_child(zeig)
	_los = UITheme.btn("Hier gründen", "PrimaryButton", Vector2(0, 44)); _los.name = "GruendenBtn"; z.add_child(_los)
	_los.pressed.connect(func(): _los.disabled = true; Auftraege.tun("gruenden", [_ort.x, _ort.y]))
	resized.connect(_mitte); get_viewport().size_changed.connect(_mitte)
	GameState.fp_mode_changed.connect(func(_an): zeigen()); GameState.state_changed.connect(func(_s): zeigen())

func _mitte() -> void:
	position = Vector2((get_parent_control().size.x - size.x) * 0.5, 56.0)

func zeigen() -> void:
	var an: bool = GameState.gast_gruendet and GameState.is_playing() and not bool(_netz.gc.get("_fp_mode"))
	if not GameState.gast_gruendet and _ort.x >= 0: _ort = Vector2i(-1, -1); (_netz.gc.get("renderer") as WorldRenderer3D).clear_ghost()
	if an and not visible: waehlen(_ort)
	visible = an

## Kachel ausgesucht (oder keine)
func waehlen(k: Vector2i) -> void:
	_ort = k; var r: WorldRenderer3D = _netz.gc.get("renderer")
	var warum: String = str(_netz.gc.call("platz_gruenden", k.x, k.y)) if k.x >= 0 else ""
	_los.disabled = k.x < 0 or warum != ""
	_text.text = "Tippe auf einen Platz für deinen Frettchenbaum" if k.x < 0 else (warum if warum != "" else "Soll dein Frettchenbaum hier stehen?")
	if k.x >= 0: r.update_ghost(k.x, k.y, "TOWN_HALL")
	else: r.clear_ghost()
	reset_size(); _mitte()

## Der Gastgeber hat abgelehnt, zum Beispiel weil dort inzwischen etwas steht
func nochmal() -> void: waehlen(_ort)

func vorschlagen() -> void:
	var k: Vector2i = _netz.gc.call("guter_platz", _gezeigt)
	if k.x < 0 and not _gezeigt.is_empty(): _gezeigt = []; k = _netz.gc.call("guter_platz", _gezeigt)
	if k.x < 0: _text.text = "Auf dieser Karte ist kein Platz mehr für ein weiteres Dorf. Du kannst mit den anderen zusammen spielen."; reset_size(); _mitte(); return
	_gezeigt.append(k); _netz.gc.call("hinschauen", k); waehlen(k)
