## HUD.gd - Ressourcen, Zeit, Saison, Buttons
extends Control

# Alle Referenzen per get_node_or_null - kompatibel mit programmatischem Aufbau
var _resource_display: HBoxContainer = null
var _time_label: Label = null
var _season_label: Label = null
var _drought_label: Label = null
var _pop_label: Label = null
var _storage_bar: ProgressBar = null
var _water_bar: ProgressBar = null
var _storage_text: Label = null
var _water_text: Label = null
var _beds_text: Label = null
var _science_text: Label = null
# Tempo und Menüs gibt es nur hier. Bei Touch-Steuerung werden die Knöpfe höher (_touch_groesse).
var _speed_buttons: BoxContainer = null
var _extra_buttons: Container = null

func _ready() -> void:
	_resource_display = find_child("ResourceDisplay", true, false)
	_time_label       = find_child("TimeLabel", true, false)
	_season_label     = find_child("SeasonLabel", true, false)
	_drought_label    = find_child("DroughtLabel", true, false)
	_pop_label        = find_child("PopLabel", true, false)
	_storage_bar      = find_child("StorageBar", true, false)
	_water_bar        = find_child("WaterBar", true, false)
	_storage_text     = find_child("StorageTextLabel", true, false)
	_water_text       = find_child("WaterTextLabel", true, false)
	_beds_text        = find_child("BedsTextLabel", true, false)
	_science_text     = find_child("ScienceTextLabel", true, false)
	_speed_buttons    = find_child("SpeedButtons", true, false)
	_extra_buttons    = find_child("ExtraButtons", true, false)
	GameState.hud_update_requested.connect(refresh)
	GameState.state_changed.connect(_on_state_changed)
	TouchControlsSettings.changed.connect(func(_e): _touch_groesse())
	_touch_groesse()
	var pb: Button = find_child("PauseBtn", true, false)
	var b1: Button = find_child("Btn1", true, false)
	var b2: Button = find_child("Btn2", true, false)
	var b3: Button = find_child("Btn3", true, false)
	if pb: pb.pressed.connect(func(): GameState.toggle_pause())
	if b1: b1.pressed.connect(func(): GameState.set_game_speed(1.0))
	if b2: b2.pressed.connect(func(): GameState.set_game_speed(2.0))
	if b3: b3.pressed.connect(func(): GameState.set_game_speed(3.0))
	# Bug-Fix (v13.7, "Frettchenmodus im Nicht-Touch-Modus nicht aktivierbar"):
	# Desktop-Ersatz für die [F]-Taste, siehe scenes/Main.gd (Button-Erzeugung).
	var fp_btn: Button = find_child("FPModeBtn", true, false)
	if fp_btn:
		fp_btn.pressed.connect(func():
			var gc: Node = get_node_or_null("/root/Main/GameScreen")
			if gc == null or not GameState.is_playing(): return
			if bool(gc.call("_is_minigame_active")) or not GameState.placement_mode.is_empty(): return
			gc.call("_toggle_fp_mode")
		)
	MenuManager.open_state_changed.connect(func(offen: bool):
		if offen: close_popups())

# ── v16.25: Knöpfe in drei Gruppen, alle Waren hinter "Mehr" ──────────────────
## Gruppe -> Fenster. Ein neues Fenster nur hier eintragen (HUD und FeatureGate lesen diese Liste).
## Knopfname, Symbol, Text, Fenster (Geschwister von HUD unter UIRoot, mit open()).
const GRUPPEN: Array = [
	{"id": "KOLONIE", "icon": "🏛️", "name": "Kolonie", "items": [
		["DistrictBtn", "🏘️", "Bezirke", "DistrictPanel"], ["ColonyBtn", "🏛️", "Kolonien", "ColonyPanel"],
		["LineBtn", "🚂", "Linien & Züge", "LinePanel"], ["GraveyardBtn", "🪦", "Gedenkstätte", "GraveyardPanel"]]},
	{"id": "WELT", "icon": "🧭", "name": "Welt", "items": [
		["WorldMapBtn", "🧭", "Weltkarte", "WorldMapPanel"], ["ExpeditionBtn", "🗺️", "Expeditionen", "ExpeditionPanel"],
		["NeighborBtn", "🤝", "Nachbarn", "NeighborPanel"]]},
	{"id": "FORTSCHRITT", "icon": "🏆", "name": "Fortschritt", "items": [
		["TechTreeBtn", "🔬", "Forschung", "TechTreePanel"], ["AchievementBtn", "🏆", "Erfolge", "AchievementPanel"]]}]
## Oben immer sichtbar; "NAHRUNG" ist die Summe von allem Essbaren.
const HAUPTWAREN: Array = ["WOOD", "STONE", "PLANKS", "TOOLS", "NAHRUNG"]
const ALLE_WAREN: Array = [
	["Rohstoffe", ["WOOD", "STONE", "IRON", "COAL"]],
	["Nahrung", ["BERRIES", "MEAT", "WHEAT", "FOOD", "COOKED_MEAT", "BREAD", "STEW"]],
	["Hergestellt", ["PLANKS", "TOOLS", "IRON_BARS", "STEEL", "MACHINES", "DYNAMITE"]]]

var _gast_menue: Button = null
var _flyout: PanelContainer = null      # Liste der offenen Gruppe, links neben der Spalte
var _gruppe: String = ""                # offene Gruppe oder ""
var _grp_btns: Dictionary = {}          # Gruppen-ID -> Button
var _items: Dictionary = {}             # Knopfname -> {"btn", "gruppe", "panel"}
var _bekannt: Dictionary = {}           # schon gesehene Knöpfe; neu freigeschaltete bekommen einen Punkt
var _neu: Dictionary = {}
var _waren: PanelContainer = null       # Fenster "Alle Waren"
var _waren_btn: Button = null
var _waren_lbl: Dictionary = {}         # Ware -> [Zeile, Zahl]

## Baut Gruppenknöpfe, Liste und Warenfenster. Main ruft das beim Aufbau, bevor _ready läuft.
func build_menus(spalte: Container, leiste: Container, waren_reihe: Control) -> void:
	_flyout = UITheme.panel("FloatPanel"); _flyout.name = "Flyout"; _flyout.visible = false; add_child(_flyout)
	var box := VBoxContainer.new(); box.name = "Box"; box.add_theme_constant_override("separation", 4); _flyout.add_child(box)
	for g in GRUPPEN:
		var gid: String = str(g["id"])
		var gb := _zeile("%s  %s" % [g["icon"], g["name"]], "SegButton"); gb.name = "Grp_" + gid; gb.toggle_mode = true
		gb.pressed.connect(func(): open_group("" if _gruppe == gid else gid))
		spalte.add_child(gb); _grp_btns[gid] = gb
		for it in g["items"]:
			var b := _zeile("%s  %s" % [it[1], it[2]], ""); b.name = it[0]; b.custom_minimum_size.x = 168.0
			var panel: String = it[3]
			b.pressed.connect(func():
				close_popups()
				var p := get_node_or_null("../" + panel)
				if p and p.has_method("open"): p.call("open"))
			box.add_child(b); _items[it[0]] = {"btn": b, "gruppe": gid, "panel": panel}
	var fb := _zeile("Als Frettchen", ""); fb.name = "FPModeBtn"
	fb.tooltip_text = "Frettchen-Modus: selbst durch die Kolonie laufen (F)"
	fb.icon = load("res://assets/icons/ferret_line.svg"); fb.expand_icon = true
	spalte.add_child(fb)
	# Gäste haben keine Tempo-Knöpfe und damit ohne Tastatur auch keinen Pause-Knopf
	_gast_menue = _zeile("Menü", ""); _gast_menue.name = "GastMenueBtn"
	_gast_menue.tooltip_text = "Einstellungen und Hauptmenü. Die Kolonie läuft beim Gastgeber weiter."
	_gast_menue.pressed.connect(func(): GameState.toggle_pause()); _gast_menue.hide(); spalte.add_child(_gast_menue)

	_waren_btn = UITheme.btn("Mehr …", "GhostButton"); _waren_btn.name = "WarenBtn"; _waren_btn.toggle_mode = true
	_waren_btn.add_theme_font_size_override("font_size", 13); _waren_btn.tooltip_text = "Alle Waren anzeigen"
	for st in ["normal", "hover", "pressed", "hover_pressed"]:   # flach, sonst wird die Leiste höher
		var sb := UITheme._sb(Color(1, 1, 1, 0.1 if st != "normal" else 0.0), 8, Color(0, 0, 0, 0), 0, 8, 1)
		_waren_btn.add_theme_stylebox_override(st, sb)
	_waren_btn.pressed.connect(func(): open_goods(not _waren.visible))
	leiste.add_child(_waren_btn); leiste.move_child(_waren_btn, waren_reihe.get_index() + 1)
	waren_reihe.size_flags_horizontal = Control.SIZE_FILL
	var luft := Control.new(); luft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	luft.mouse_filter = Control.MOUSE_FILTER_IGNORE; leiste.add_child(luft); leiste.move_child(luft, _waren_btn.get_index() + 1)
	_waren = UITheme.panel("FloatPanel"); _waren.name = "WarenPanel"; _waren.visible = false; add_child(_waren)
	var sp := HBoxContainer.new(); sp.add_theme_constant_override("separation", 14); _waren.add_child(sp)
	for w in ALLE_WAREN:
		var vb := VBoxContainer.new(); vb.custom_minimum_size.x = 122.0; vb.add_theme_constant_override("separation", 3); sp.add_child(vb)
		vb.add_child(UITheme.lbl(str(w[0]), "Subheading"))
		for res in w[1]:
			var z := HBoxContainer.new(); vb.add_child(z)
			var ic := UITheme.lbl(str(BuildingData.RESOURCE_ICONS.get(res, "?"))); ic.custom_minimum_size.x = 22.0
			ic.add_theme_color_override("font_color", UITheme.RES_COLORS.get(res, UITheme.C_TEXT)); z.add_child(ic)
			var n := UITheme.lbl(BuildingData.res_name(res), "Muted"); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; z.add_child(n)
			var v := UITheme.lbl("0", "Chip"); z.add_child(v)
			_waren_lbl[res] = [z, v]

func _zeile(text: String, art: String) -> Button:
	var b := UITheme.btn(text, art, Vector2(0, 32)); b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 14)
	return b

## Öffnet eine Gruppe (ID aus GRUPPEN); "" schließt sie.
func open_group(id: String) -> void:
	if _flyout == null: return
	if id != _gruppe:      # was in der alten Gruppe neu war, ist jetzt gesehen
		for n in _items: if _items[n]["gruppe"] == _gruppe: _neu.erase(n)
	if id != "" and _waren.visible: open_goods(false)
	_gruppe = id
	_update_gates()

func open_goods(auf: bool) -> void:
	if _waren == null: return
	if auf: open_group("")
	_waren.visible = auf; _waren_btn.set_pressed_no_signal(auf)
	_waren_btn.text = "Weniger" if auf else "Mehr …"
	if auf: _update_resources()

func close_popups() -> void:
	open_group(""); open_goods(false)

func popup_rect() -> Rect2:
	for p in [_flyout, _waren]:
		if p != null and (p as Control).is_visible_in_tree(): return (p as Control).get_global_rect()
	return Rect2()

## Für den Rundgang: klappt die passende Gruppe auf.
func show_button(btn: Control) -> void:
	if _items.has(str(btn.name)): open_group(str(_items[str(btn.name)]["gruppe"]))

func group_button(btn: Control) -> Control:
	return _grp_btns.get(str((_items.get(str(btn.name), {}) as Dictionary).get("gruppe", "")), null)

func _input(event: InputEvent) -> void:
	# Klick daneben schließt; der Klick selbst geht normal weiter
	if not (event is InputEventMouseButton and (event as InputEventMouseButton).pressed): return
	var pos: Vector2 = (event as InputEventMouseButton).position
	if _gruppe != "" and not _flyout.get_global_rect().has_point(pos) and not _extra_buttons.get_global_rect().has_point(pos): open_group("")
	if _waren != null and _waren.visible and not _waren.get_global_rect().has_point(pos) and not _waren_btn.get_global_rect().has_point(pos): open_goods(false)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or (event as InputEventKey).keycode != KEY_ESCAPE or not is_visible_in_tree(): return
	if _gruppe == "" and not (_waren != null and _waren.visible): return
	close_popups(); get_viewport().set_input_as_handled()

func _place_popups() -> void:
	if _waren != null and _waren.visible:
		_waren.reset_size()
		# links außen, damit die Meldungen in der Bildmitte nichts verdecken; neben einer offenen Gebäude-Info unter dem Knopf
		var bi := get_node_or_null("../BuildingInfo") as Control
		var frei: bool = bi == null or not bi.visible or bi.get_global_rect().position.y > 50.0 + _waren.size.y
		_waren.global_position = Vector2(8.0 if frei else minf(_waren_btn.get_global_rect().position.x, get_viewport_rect().size.x - _waren.size.x - 8.0), UITheme.free_top(self) + 8.0)
	if _gruppe != "" and _flyout.visible:
		_flyout.reset_size()
		var gb: Rect2 = (_grp_btns[_gruppe] as Control).get_global_rect()
		var links: float = (_extra_buttons.get_parent() as Control).get_global_rect().position.x
		_flyout.global_position = Vector2(links - _flyout.size.x - 6.0, minf(maxf(gb.position.y - 6.0, UITheme.free_top(self) + 8.0), UITheme.free_bottom(self) - _flyout.size.y - 8.0))

## v16.21: Knöpfe erscheinen erst, wenn es dahinter etwas zu tun gibt (siehe FeatureGate).
## Eine Gruppe ohne sichtbaren Knopf bleibt ganz weg.
func _update_gates() -> void:
	if _flyout == null: return
	_gast_menue.visible = GameState.gast
	var offen: Dictionary = {}; var frisch: Dictionary = {}
	var erster_lauf: bool = _bekannt.is_empty()
	var zeigt_alles: bool = GameState.tutorial_shows_all or GameState.dev_all_buildings
	for n in _items:
		var it: Dictionary = _items[n]
		var auf: bool = FeatureGate.is_open(str(it["panel"]))
		if auf:
			offen[it["gruppe"]] = true
			if not zeigt_alles and GameState.is_playing():
				if not _bekannt.has(n) and not erster_lauf: _neu[n] = true
				_bekannt[n] = true
			if _neu.has(n): frisch[it["gruppe"]] = true
		var b := it["btn"] as Button
		b.visible = auf and it["gruppe"] == _gruppe
		_markiere(b, _neu.has(n))
	if GameState.gast and not GameState.gast_baut: offen.clear()   # Gäste sehen nur zu, solange der Gastgeber nichts anderes erlaubt
	if _gruppe != "" and not offen.has(_gruppe): _gruppe = ""
	for g in _grp_btns:
		var gb := _grp_btns[g] as Button
		gb.visible = offen.has(g); gb.set_pressed_no_signal(g == _gruppe)
		_markiere(gb, frisch.has(g) and g != _gruppe)
	_flyout.visible = _gruppe != ""
	_place_popups()

## Punkt hinter dem Text: hier ist etwas neu dazugekommen.
func _markiere(b: Button, neu: bool) -> void:
	if neu == b.text.ends_with("  •"): return
	b.text = b.text + "  •" if neu else b.text.trim_suffix("  •")

func _process(_dt: float) -> void:
	_sync_speed_buttons()
	_update_gates()
	if not GameState.is_playing(): return
	if _time_label:
		_time_label.text = "%s %s  ·  Tag %d" % [DayNight.icon, DayNight.display_time, DayNight.day_count + 1]
	if _drought_label:
		if DroughtSys.phase != "WET":
			_drought_label.text = DroughtSys.display_text
			_drought_label.modulate = DroughtSys.hud_color
			_drought_label.show()
		else:
			_drought_label.hide()
	if _season_label:
		_season_label.text = "%s %s · noch %d T." % [SeasonSys.get_season_icon(), SeasonSys.get_season_name(), SeasonSys.days_left()]

func refresh() -> void:
	if not is_inside_tree(): return
	_update_resources()
	_update_bars()
	if _pop_label:
		var pop_active: int = PopMgr.get_count(ColonySys.active_id)
		_pop_label.text = ("👥 %d" % pop_active) if ColonySys.player_count() <= 1 \
			else "🏛️ %s  👥 %d" % [ColonySys.get_name_of(ColonySys.active_id), pop_active]

## v15.8 (Performance-Fix): die Ressourcen-Pillen wurden jede Sekunde neu erzeugt (~30 ms). Jetzt bleiben
## sie bestehen; aktualisiert werden nur Text, Farbe und Sichtbarkeit.
var _chips: Dictionary = {}      # res -> {"chip": PanelContainer, "val": Label}

func _menge(res: String) -> float:
	if res != "NAHRUNG": return float(ResourceSys.resources.get(res, 0.0))
	var s: float = 0.0
	for o in PopMgr.EAT_OPTIONS: s += float(ResourceSys.resources.get(o["r"], 0.0))
	return s

func _update_resources() -> void:
	if _resource_display == null: return
	for res in HAUPTWAREN:
		var val: float = _menge(res)
		if not _chips.has(res) or not is_instance_valid((_chips[res] as Dictionary)["chip"]):
			# einmalig anlegen (v15.0: jede Ressource als "Pille" mit getöntem Icon + Wert)
			var chip := UITheme.panel("ChipPanel")
			chip.tooltip_text = BuildingData.res_name(str(res)) if res != "NAHRUNG" else "Nahrung: alles Essbare zusammen. Einzeln unter 'Mehr'."
			var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 4)
			chip.add_child(hb)
			var ic := Label.new(); ic.text = str(BuildingData.RESOURCE_ICONS.get("FOOD" if res == "NAHRUNG" else res, "?"))
			ic.add_theme_font_size_override("font_size", 14)
			ic.add_theme_color_override("font_color", UITheme.RES_COLORS.get("FOOD" if res == "NAHRUNG" else res, UITheme.C_TEXT))
			hb.add_child(ic)
			var vl := UITheme.lbl("0", "Chip")
			hb.add_child(vl)
			_resource_display.add_child(chip)
			_chips[res] = {"chip": chip, "val": vl}
		_zahl((_chips[res] as Dictionary)["val"] as Label, val)
	if _waren != null and _waren.visible:
		for res in _waren_lbl:
			var v: float = _menge(res)
			_zahl(_waren_lbl[res][1] as Label, v)
			(_waren_lbl[res][0] as Control).modulate.a = 1.0 if v >= 1.0 else 0.5

func _zahl(l: Label, val: float) -> void:
	l.text = str(int(val))
	if val < 1.0: l.add_theme_color_override("font_color", UITheme.C_TEXT_DIM)
	else: l.remove_theme_color_override("font_color")

## v15.0: zeigt die aktive Geschwindigkeit (bzw. Pause) in den Segment-Knöpfen an.
func _sync_speed_buttons() -> void:
	if _speed_buttons == null or not _speed_buttons.is_visible_in_tree(): return
	var paused: bool = GameState.game_speed <= 0.0 or GameState.current_state == GameState.State.PAUSED
	var want: String = "PauseBtn" if paused else ("Btn3" if GameState.game_speed >= 2.5 else ("Btn2" if GameState.game_speed >= 1.5 else "Btn1"))
	for c in _speed_buttons.get_children():
		var bb: Button = c as Button
		if bb: bb.set_pressed_no_signal(bb.name == want)

func _update_bars() -> void:
	if _storage_bar:
		var stored: float = ResourceSys.get_total_stored()
		var cap: float = maxf(1.0, ResourceSys.storage_capacity)
		_storage_bar.value = stored / cap * 100.0
		_storage_bar.tooltip_text = "Lager: %d/%d" % [int(stored), int(cap)]
	if _storage_text:
		_storage_text.text = "📦 %d/%d" % [int(ResourceSys.get_total_stored()), int(ResourceSys.storage_capacity)]
	if _water_bar:
		var wc: float = maxf(1.0, ResourceSys.water_capacity)
		_water_bar.value = ResourceSys.water / wc * 100.0
		_water_bar.tooltip_text = "Wasser: %d/%d" % [int(ResourceSys.water), int(wc)]
	# Bug-Fix (v11.0): "Wassertand wird nicht angezeigt" - garantiert
	# sichtbares Text-Label statt sich ausschliesslich auf die schmale,
	# beschriftungslose ProgressBar zu verlassen.
	if _water_text:
		_water_text.text = "💧 %d/%d" % [int(ResourceSys.water), int(ResourceSys.water_capacity)]
	# Feature (v11.1, Betten): zeigt belegte/gesamte Schlafplätze der Kolonie.
	# Färbung warnt, sobald mehr Frettchen als Betten da sind (Obdachlose).
	if _beds_text:
		var total_beds: int = BuildingSys.get_total_beds(ColonySys.active_id)
		var occ_beds: int = BuildingSys.get_occupied_beds(ColonySys.active_id)
		_beds_text.text = "🛏️ %d/%d" % [occ_beds, total_beds]
		var homeless: int = PopMgr.get_count(ColonySys.active_id) - total_beds
		_beds_text.add_theme_color_override("font_color",
			Color(0.95, 0.35, 0.25) if homeless > 0 else Color(0.85, 0.65, 1.0))
	# Feature (Tech Tree): zeigt den aktuellen Wissenspunkte-Bestand.
	if _science_text:
		_science_text.text = "🔬 %d" % int(ResourceSys.science)

func _on_state_changed(state: GameState.State) -> void:
	visible = (state == GameState.State.PLAYING or state == GameState.State.PAUSED)
	if not visible: close_popups(); _bekannt.clear(); _neu.clear()   # nächste Welt fängt ohne Punkte an

func _touch_groesse() -> void:
	var touch: bool = TouchControlsSettings.enabled
	for b in _grp_btns.values() + _items.values().map(func(i): return i["btn"]) + [find_child("FPModeBtn", true, false), _gast_menue]:
		if b != null: (b as Control).custom_minimum_size.y = 44.0 if touch else 32.0
	if _speed_buttons:
		for b in _speed_buttons.get_children(): (b as Control).custom_minimum_size.y = 42.0 if touch else 26.0
