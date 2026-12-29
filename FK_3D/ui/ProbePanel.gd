class_name ProbePanel
extends Control
## Fenster "Was ist neu?" und Testliste einer Probierwelt (siehe systems/Probe.gd). Nur sichtbar, solange eine Probierwelt läuft.
## Häkchen werden je Änderung gemerkt (user://probe.cfg).

const WEIT: float = 330.0
const DATEI: String = "user://probe.cfg"
const ZEICHEN: Array = ["⬜", "✔", "✖"]          # offen, passt, stimmt nicht

var _probe: Probe = null
var _stand: Dictionary = {}                     # Text des Punktes -> 0..2
var _fenster: Control = null
var _box: PanelContainer = null
var _kopf: Button = null
var _inhalt: VBoxContainer = null
var _rollen: ScrollContainer = null
var _reihen: Array = []
var _fuss: Control = null
var _offen: bool = true
var _fp: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; visible = false
	GameState.fp_mode_changed.connect(func(an: bool): _fp = an; _zeigen())
	GameState.state_changed.connect(func(s: GameState.State):
		if s in [GameState.State.MAIN_MENU, GameState.State.WORLD_CREATION, GameState.State.LOAD_SCREEN]: beenden())

func beenden() -> void:
	Probe.aktiv = null; _probe = null; visible = false
	for k in get_children(): k.queue_free()
	_fenster = null; _box = null; _reihen = []

func starten(p: Probe) -> void:
	beenden(); Probe.aktiv = p; _probe = p; _stand = {}
	var cf := ConfigFile.new()
	if cf.load(DATEI) == OK: _stand = cf.get_value("probe", p.id, {})
	_offen = not TouchControlsSettings.enabled
	_liste_bauen(); _fenster_bauen(); visible = true
	_zeigen(); _fenster.show()

func _text(t: String, art: String = "") -> Label:
	var l: Label = UITheme.lbl(t, art); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _fenster_bauen() -> void:
	_fenster = Control.new(); _fenster.name = "ProbeFenster"; _fenster.visible = false; add_child(_fenster)
	_fenster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _fenster.mouse_filter = Control.MOUSE_FILTER_STOP
	var dunkel := ColorRect.new(); dunkel.color = Color(0.06, 0.04, 0.02, 0.55); dunkel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dunkel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _fenster.add_child(dunkel)
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _fenster.add_child(cc)
	var box: PanelContainer = UITheme.panel("Dialog"); box.custom_minimum_size = Vector2(600, 0); cc.add_child(box)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); box.add_child(v)
	v.add_child(UITheme.dialog_header("Neu: " + _probe.titel(), func(): _fenster.hide()))
	v.add_child(UITheme.lbl("Version %s  ·  Probierwelt" % str(ProjectSettings.get_setting("application/config/version", "")), "Muted"))
	var rolle := ScrollContainer.new(); rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolle.custom_minimum_size = Vector2(0, minf(400.0, get_viewport_rect().size.y - 260.0)); v.add_child(rolle)
	var t := VBoxContainer.new(); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.add_theme_constant_override("separation", 7); rolle.add_child(t)
	t.add_child(UITheme.lbl("Was ist neu?", "Subheading"))
	for s in _probe.neues(): t.add_child(_text("•  " + str(s)))
	t.add_child(UITheme.lbl("Bitte ausprobieren", "Subheading"))
	for p in _probe.liste(): t.add_child(_text("⬜  " + str((p as Dictionary)["text"])))
	t.add_child(_text("Die Liste steht gleich rechts im Bild. Mit \"Hin\" kommst du direkt zur richtigen Stelle.", "Muted"))
	var los: Button = UITheme.btn("Losprobieren", "PrimaryButton", Vector2(0, 48)); los.name = "Los"
	los.pressed.connect(func(): _fenster.hide()); v.add_child(los)
	MenuManager.register(_fenster)

func _liste_bauen() -> void:
	_box = UITheme.panel("FloatPanel"); _box.name = "ProbeListe"; add_child(_box)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); _box.add_child(v)
	_kopf = UITheme.btn("", "GhostButton", Vector2(0, 30)); _kopf.focus_mode = Control.FOCUS_NONE
	_kopf.pressed.connect(func(): _offen = not _offen; _zeigen()); v.add_child(_kopf)
	_rollen = ScrollContainer.new(); _rollen.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(_rollen)
	_inhalt = VBoxContainer.new(); _inhalt.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _inhalt.add_theme_constant_override("separation", 6); _rollen.add_child(_inhalt)
	for p in _probe.liste():
		var punkt: Dictionary = p as Dictionary; var text: String = str(punkt["text"])
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); _inhalt.add_child(h)
		var hak: Button = UITheme.btn("", "GhostButton", Vector2(34, 30)); hak.focus_mode = Control.FOCUS_NONE
		hak.tooltip_text = "Klicken: ✔ passt, ✖ stimmt nicht, ⬜ noch offen"
		hak.pressed.connect(func(): _abhaken(text)); h.add_child(hak)
		var l: Label = _text(text, "Chip"); l.custom_minimum_size = Vector2(200, 0); h.add_child(l)
		var knopf: Button = null
		if punkt.has("wo"):
			knopf = UITheme.btn("Hin", "", Vector2(50, 30)); knopf.focus_mode = Control.FOCUS_NONE
			knopf.pressed.connect(func(): _probe.hin(punkt)); h.add_child(knopf)
		_reihen.append({"text": text, "reihe": h, "hak": hak, "label": l, "hin": knopf})
	var f := HBoxContainer.new(); _fuss = f; v.add_child(f)
	var neu: Button = UITheme.btn("Was ist neu?", "GhostButton", Vector2(0, 30)); neu.focus_mode = Control.FOCUS_NONE
	neu.pressed.connect(func(): _fenster.show()); f.add_child(neu)
	var kop: Button = UITheme.btn("Ergebnis kopieren", "GhostButton", Vector2(0, 30)); kop.focus_mode = Control.FOCUS_NONE
	kop.tooltip_text = "Kopiert die Liste mit deinen Häkchen, zum Einfügen im Chat mit der KI"
	kop.pressed.connect(func():
		DisplayServer.clipboard_set(ergebnis()); GameState.notify("Ergebnis kopiert, jetzt im Chat einfügen")); f.add_child(kop)

func _abhaken(text: String) -> void:
	_stand[text] = (int(_stand.get(text, 0)) + 1) % 3
	var cf := ConfigFile.new(); cf.load(DATEI); cf.set_value("probe", _probe.id, _stand); cf.save(DATEI)
	_zeigen()

func ergebnis() -> String:
	var z: PackedStringArray = ["Probierwelt \"%s\", Version %s" % [_probe.titel(), str(ProjectSettings.get_setting("application/config/version", ""))]]
	for r in _reihen: z.append("%s %s" % [["offen:", "passt:", "STIMMT NICHT:"][int(_stand.get(r["text"], 0))], r["text"]])
	return "\n".join(z)

## Im Frettchen-Modus ist die Maus gefangen: dort nur der nächste offene Punkt als Erinnerung
func _zeigen() -> void:
	if _probe == null: return
	var fertig: int = 0; var erster: bool = true
	for r in _reihen:
		var s: int = int(_stand.get(r["text"], 0))
		if s > 0: fertig += 1
		(r["hak"] as Button).text = ZEICHEN[s]; (r["hak"] as Button).visible = not _fp
		(r["label"] as Label).modulate.a = 1.0 if s == 0 else 0.6
		if r["hin"] != null: (r["hin"] as Button).visible = not _fp
		(r["reihe"] as Control).visible = not _fp or (s == 0 and erster)
		if s == 0: erster = false
	_kopf.text = "Testliste  %d/%d%s" % [fertig, _reihen.size(), ("  ·  ✖ zum Abhaken" if TouchControlsSettings.enabled else "  ·  [ESC] zum Abhaken") if _fp else ("  ⬆" if _offen else "  ⬇")]
	_rollen.visible = (_offen or _fp) and not (_fp and erster); _fuss.visible = _offen and not _fp

func _process(_dt: float) -> void:
	if _box == null: return
	if _probe.wasser_voll and GameState.is_playing(): ResourceSys.water = maxf(ResourceSys.water, ResourceSys.water_capacity * 0.6)
	if GameState.is_playing(): _probe.nachschub()
	var innen: InteriorManager = _probe.gc.get("innen") as InteriorManager
	_box.visible = GameState.current_state == GameState.State.PLAYING and not MenuManager.is_any_open() and not (innen != null and innen.arbeitet())
	if not _box.visible: return
	var vp: Vector2 = get_viewport_rect().size
	var spalte: Control = get_node_or_null("../HUD/RightColumn") as Control
	var oben: float = (92.0 if TouchControlsSettings.enabled else 16.0) if _fp or spalte == null else spalte.get_global_rect().end.y + 8.0
	var x: float = vp.x - WEIT - 8.0
	if not _fp and spalte != null and _offen and UITheme.free_bottom(self) - oben - 110.0 < _inhalt.get_combined_minimum_size().y:
		oben = maxf(spalte.get_global_rect().position.y, UITheme.free_top(self) + 8.0); x = spalte.get_global_rect().position.x - WEIT - 8.0      # zu wenig Platz darunter: daneben
	var platz: float = maxf(80.0, (vp.y if _fp else UITheme.free_bottom(self)) - oben - 110.0)
	_rollen.custom_minimum_size.y = minf(platz, _inhalt.get_combined_minimum_size().y)
	var hud: Node = get_node_or_null("../HUD")                          # aufgeklappte Liste (Kolonie, Welt, Waren): daneben ausweichen, sonst fängt die Testliste deren Klicks ab
	var auf: Rect2 = hud.call("popup_rect") if hud != null and not _fp else Rect2()
	if auf.has_area() and auf.intersects(Rect2(x, oben, WEIT, _box.size.y)): x = auf.position.x - WEIT - 8.0
	_box.size = Vector2(WEIT, 0.0); _box.position = Vector2(x, oben)
