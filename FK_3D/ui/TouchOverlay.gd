## TouchOverlay.gd - Knöpfe für die Bedienung mit den Fingern (Handy, Tablet).
## Kolonie-Ansicht: nur, was das normale HUD nicht hat: Zoom, Laufbefehl und Abbrechen. Tempo, Pause und Menüs bleiben an ihrem Platz
## im HUD und werden dort größer (HUD._touch_groesse). Verschieben: ein Finger. Zoomen: zwei Finger (GameController._finger_eingabe).
## Frettchen-Modus: links das Steuerkreuz, rechts Benutzen, Springen, Verlassen und Pause.
## Die Knöpfe werten jeden Finger selbst aus. Godots eigene Knöpfe kennen nur einen Zeiger: Laufen und gleichzeitig springen ging damit nicht.
extends Control

const RAND: float = 14.0
const UNTEN: float = UITheme.TOUCH_UNTEN + 6.0      # am unteren Rand liegt auf dem iPhone der Streifen zum Wechseln der Apps
const ABSTAND: float = 10.0

var _game_ctrl: Node = null
var _knoepfe: Dictionary = {}         # Name -> {"box", "lbl", "an": Callable, "aus": Callable, "fp": bool}
var _finger: Dictionary = {}          # Fingernummer -> Name des gehaltenen Knopfs (-1 = Maus)
var _walk_mode: bool = false          # der nächste Tipp auf die Welt ist ein Laufziel
var _fp: bool = false
var _arbeit: bool = false             # Minispiel läuft

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_knopf("ZoomRein", "+", 56, false, func(): _zoom(true))
	_knopf("ZoomRaus", "−", 56, false, func(): _zoom(false))
	_knopf("Laufen", "🐾", 56, false, func(): _walk_mode = not _walk_mode)
	_knopf("Abbrechen", "✖", 56, false, _abbrechen)
	for t in [["Hoch", "⬆", KEY_W], ["Runter", "⬇", KEY_S], ["Links", "⬅", KEY_A], ["Rechts", "➡", KEY_D], ["Benutzen", "E", KEY_E], ["Springen", "Hopp", KEY_SPACE], ["Verlassen", "✖", KEY_ESCAPE], ["Automatik", "Auto", KEY_T]]:
		var k: Key = t[2]
		_knopf(t[0], t[1], 80 if t[0] == "Benutzen" else 64, true, _taste.bind(k, true), _taste.bind(k, false))
	_knopf("Vormachen", "?", 48, true, _taste.bind(KEY_H, true), _taste.bind(KEY_H, false))
	_knopf("Fassung", "🔄", 48, true, _taste.bind(KEY_G, true), _taste.bind(KEY_G, false))
	_knopf("Pause", "II", 48, true, func(): GameState.toggle_pause())
	TouchControlsSettings.changed.connect(func(_an): _zeigen())
	GameState.state_changed.connect(func(_s): _zeigen())
	GameState.fp_mode_changed.connect(func(an: bool): _fp = an; _walk_mode = false; _loslassen(); _zeigen())
	MenuManager.open_state_changed.connect(func(_offen): _zeigen())
	_zeigen()

func _knopf(n: String, zeichen: String, gross: int, fp: bool, an: Callable, aus: Callable = Callable()) -> void:
	var box := Panel.new(); box.name = n; box.size = Vector2(gross, gross); box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var l := UITheme.lbl(zeichen); l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", roundi(gross * (0.42 if zeichen.length() < 3 else 0.27))); box.add_child(l)
	_knoepfe[n] = {"box": box, "an": an, "aus": aus, "fp": fp}
	_faerben(n)

func _faerben(n: String) -> void:
	var aktiv: bool = _finger.values().has(n) or (n == "Laufen" and _walk_mode)
	var box: Panel = _knoepfe[n]["box"]
	if box.has_meta("aktiv") and box.get_meta("aktiv") == aktiv: return
	box.set_meta("aktiv", aktiv)
	box.add_theme_stylebox_override("panel", UITheme._sb(Color(UITheme.C_ACCENT_LO, 0.95) if aktiv else Color(UITheme.C_PANEL, 0.82), int(box.size.x / 2.0), UITheme.C_BORDER, 1))

# ── Finger ───────────────────────────────────────────────────────────────────
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	var nr: int = -1; var ort: Vector2; var unten: bool
	if e is InputEventScreenTouch:
		nr = (e as InputEventScreenTouch).index; ort = (e as InputEventScreenTouch).position; unten = (e as InputEventScreenTouch).pressed
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		ort = (e as InputEventMouseButton).position; unten = (e as InputEventMouseButton).pressed
		if e.device == InputEvent.DEVICE_ID_EMULATION:      # Godot macht aus dem ersten Finger zusätzlich eine Maus: nur verschlucken
			if knopf_bei(ort) != "": get_viewport().set_input_as_handled()
			return
	elif e is InputEventScreenDrag and _finger.has((e as InputEventScreenDrag).index):
		get_viewport().set_input_as_handled(); return      # Finger liegt auf einem Knopf: weder Blick noch Kamera bewegen
	else: return
	if unten:
		var n: String = knopf_bei(ort)
		if n == "": return
		_finger[nr] = n; (_knoepfe[n]["an"] as Callable).call(); get_viewport().set_input_as_handled()
	elif _finger.has(nr):
		_hoch(nr); get_viewport().set_input_as_handled()

func _hoch(nr: int) -> void:
	var n: String = _finger[nr]; _finger.erase(nr)
	var aus: Callable = _knoepfe[n]["aus"]
	if aus.is_valid() and not _finger.values().has(n): aus.call()

## Alle Knöpfe loslassen, sonst läuft das Frettchen weiter, wenn unter dem Finger ein Menü aufgeht
func _loslassen() -> void:
	for nr in _finger.keys(): _hoch(nr)

func knopf_bei(ort: Vector2) -> String:
	for n in _knoepfe:
		var box: Panel = _knoepfe[n]["box"]
		if box.is_visible_in_tree() and box.get_global_rect().grow(4.0).has_point(ort): return n
	return ""

# ── Lage und Sichtbarkeit ────────────────────────────────────────────────────
func _zeigen() -> void:
	var spielt: bool = GameState.is_playing() or (GameState.current_state == GameState.State.PAUSED and not _fp)
	visible = TouchControlsSettings.enabled and spielt and not MenuManager.is_big_open()
	if not visible: _loslassen()
	_lage()

func _process(_dt: float) -> void:
	if visible: _lage()

func _lage() -> void:
	var vp: Vector2 = get_viewport_rect().size
	for n in _knoepfe: (_knoepfe[n]["box"] as Control).visible = bool(_knoepfe[n]["fp"]) == _fp
	(_knoepfe["Abbrechen"]["box"] as Control).visible = not _fp and (_walk_mode or not GameState.placement_mode.is_empty())
	if _fp:
		var arbeit: bool = _game_ctrl != null and _game_ctrl.get("innen") != null and (_game_ctrl.get("innen") as InteriorManager).arbeitet()
		if arbeit and not _arbeit: _loslassen()
		_arbeit = arbeit
		for n in ["Hoch", "Runter", "Links", "Rechts", "Springen"]: (_knoepfe[n]["box"] as Control).visible = not arbeit      # im Minispiel wird gewischt
		(_knoepfe["Vormachen"]["box"] as Control).visible = arbeit
		(_knoepfe["Fassung"]["box"] as Control).visible = arbeit and (_game_ctrl.get("innen") as InteriorManager).andere_fassung()
		(_knoepfe["Automatik"]["box"] as Control).visible = RailSys.riding != null and not GameState.gast      # Gäste fahren nur mit
	for n in _knoepfe: _faerben(n)
	if _fp:
		var m := Vector2(RAND + 100.0, vp.y - UNTEN - 100.0)      # Mitte des Steuerkreuzes
		_mitte("Hoch", m + Vector2(0, -66)); _mitte("Runter", m + Vector2(0, 66)); _mitte("Links", m + Vector2(-66, 0)); _mitte("Rechts", m + Vector2(66, 0))
		_mitte("Benutzen", Vector2(vp.x - RAND - 40.0, vp.y - UNTEN - 110.0)); _mitte("Springen", Vector2(vp.x - RAND - 118.0, vp.y - UNTEN - 46.0)); _mitte("Automatik", Vector2(vp.x - RAND - 126.0, vp.y - UNTEN - 124.0))
		_mitte("Verlassen", Vector2(vp.x - RAND - 32.0, RAND + 32.0)); _mitte("Pause", Vector2(vp.x - RAND - 98.0, RAND + 32.0)); _mitte("Vormachen", Vector2(vp.x - RAND - 158.0, RAND + 32.0)); _mitte("Fassung", Vector2(vp.x - RAND - 214.0, RAND + 32.0))
		return
	# Kolonie: eine Reihe rechts unten; reicht die HUD-Spalte so weit herunter, links daneben
	var y: float = UITheme.free_bottom(self) - ABSTAND - 28.0
	var x: float = vp.x - RAND - 28.0
	var spalte := get_node_or_null("../HUD/RightColumn") as Control
	if spalte != null and spalte.get_global_rect().end.y > y - 34.0: x = spalte.get_global_rect().position.x - ABSTAND - 28.0
	for n in ["ZoomRein", "ZoomRaus", "Laufen", "Abbrechen"]:
		if (_knoepfe[n]["box"] as Control).visible: _mitte(n, Vector2(x, y)); x -= 56.0 + ABSTAND

func _mitte(n: String, p: Vector2) -> void:
	var box: Control = _knoepfe[n]["box"]; box.position = p - box.size * 0.5

# ── Aktionen ─────────────────────────────────────────────────────────────────
func _zoom(rein: bool) -> void:
	if _game_ctrl != null: _game_ctrl.call("_touch_zoom_in" if rein else "_touch_zoom_out")

func _abbrechen() -> void:
	_walk_mode = false
	if not GameState.placement_mode.is_empty(): GameState.cancel_placement()

func _taste(k: Key, unten: bool) -> void:
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = unten
	Input.parse_input_event(e)

## Tipp auf die Welt: Ist der Laufbefehl an, läuft das Frettchen dorthin (einmalig). Aufruf aus dem GameController.
func consume_walk_tap(screen_pos: Vector2) -> bool:
	if not _walk_mode: return false
	_walk_mode = false
	if _game_ctrl != null: _game_ctrl.call("_start_player_walk_to_screen", screen_pos)
	return true
