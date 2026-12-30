## BuildMenu.gd - Bauleiste am unteren Bildrand (v16.25), mit Touch am oberen (v16.34)
## Unten: Epoche, "Zuletzt gebaut", 7 Kategorien, Suche. Ein Klick auf eine Kategorie öffnet darüber
## eine Reihe Karten, ein zweiter Klick (oder ESC) schließt sie. Neues Gebäude = in KATEGORIEN eintragen
## (tools/Regeln.gd prüft, dass keins fehlt) und mit tools/Vorschaubilder.tscn ein Bild erzeugen.
extends Control

## Einträge: Gebäude-ID oder Werkzeug "MODUS:UNTERART" (siehe GameState.set_placement)
const KATEGORIEN: Array = [
	{"id": "WOHNEN", "name": "Wohnen", "icon": "🏠", "items": ["HOUSE", "GATHERING_PLACE", "TAVERN", "BATHHOUSE", "THEATER", "NURSERY", "GRAVEYARD", "TOWN_HALL"]},
	{"id": "ESSEN", "name": "Essen & Wasser", "icon": "🍎", "items": ["WELL", "BERRY_GATHERER", "HUNTER_HUT", "GARDEN", "FARMHOUSE", "FIELD:SET", "FIELD:CLEAR",
		"COOKHOUSE", "FOOD_STORE", "WATER_PUMP", "WATER_TOWER", "RESERVOIR", "DAM", "IRRIGATION", "AQUEDUCT"]},
	{"id": "ROHSTOFFE", "name": "Rohstoffe", "icon": "🪓", "items": ["LUMBERJACK", "FORESTER", "QUARRY", "IRON_MINE", "COAL_MINE"]},
	{"id": "WERK", "name": "Werkstätten", "icon": "🔨", "items": ["SAWMILL", "WORKSHOP", "WATERWHEEL", "SMELTER", "DYNAMITE_WORKSHOP", "BLAST_FURNACE", "MACHINE_FACTORY"]},
	{"id": "LAGER", "name": "Lager & Bauen", "icon": "📦", "items": ["STORAGE", "CONSTRUCTION_YARD_1"]},
	{"id": "REISEN", "name": "Reisen & Wissen", "icon": "🧭", "items": ["RESEARCH_HUT", "EXPEDITION_CAMP", "DISTRICT_GATE", "OBSERVATORY", "STATION", "DEPOT", "RAIL:PLACE", "RAIL:REMOVE"]},
	{"id": "GESTALTEN", "name": "Gestalten", "icon": "🌷", "items": ["PATH:DIRT", "PATH:STONE", "PATH:PLANKS", "TERRAIN:RAISE", "TERRAIN:DYNAMITE",
		"DECO_FLOWERS", "DECO_BUSH", "DECO_MUSHROOM", "DECO_STONES", "DECO_LANTERN", "STATUE"]},
]
const WERKZEUGE: Dictionary = {
	"FIELD:SET": {"name": "Feld setzen", "icon": "🌾", "hint": "Ziehen zum Malen, nur auf Wiesen"},
	"FIELD:CLEAR": {"name": "Feld entfernen", "icon": "🚫", "hint": "Ziehen zum Entfernen"},
	"RAIL:PLACE": {"name": "Gleis legen", "icon": "🛤️", "hint": "Ziehen zum Malen, nur flach, nicht über Wasser oder Gebirge"},
	"RAIL:REMOVE": {"name": "Gleis entfernen", "icon": "🚫", "hint": "Ziehen zum Entfernen"},
	"PATH:DIRT": {"icon": "👣", "hint": "Ziehen zum Malen"},
	"PATH:STONE": {"icon": "👣", "hint": "Ziehen zum Malen"},
	"PATH:PLANKS": {"icon": "👣", "hint": "Ziehen zum Malen"},
	"TERRAIN:RAISE": {"name": "Erde aufschütten", "icon": "⛰️", "hint": "Hebt das Gelände an. Ziehen zum Malen"},
	"TERRAIN:DYNAMITE": {"name": "Sprengstoff", "icon": "🧨", "hint": "Senkt das Gelände ab. Klick legt, noch ein Klick zündet"},
}
const ZULETZT: String = "ZULETZT"
const MAX_ZULETZT: int = 8
const CFG_PATH: String = "user://bauleiste.cfg"
const MAX_BREITE: float = 1240.0
const KARTE: Vector2 = Vector2(116, 112)

var _container: HBoxContainer = null    # die Karten
var _strip: ScrollContainer = null
var _info: Label = null                 # Hinweis neben den Karten (nichts gefunden, noch gesperrt ...)
var _epoch_btn: Button = null
var _suchfeld: LineEdit = null
var _kat_btns: Dictionary = {}          # Kategorie-ID -> Button
var _offen: String = ""                 # offene Kategorie, "" = zu
var _zuletzt: Array = []                # zuletzt gebaute Gebäude-IDs, neueste zuerst

# v15.7: Tooltip beim Hovern über Gebäude (Beschreibung + Produktionsdaten, siehe BuildingTooltip)
var _tip: PanelContainer = null
var _tip_label: RichTextLabel = null
var _tip_timer: Timer = null
var _tip_poll: Timer = null
var _tip_grace_until: int = 0      # msec: nach Rebind kurz nicht prüfen (Layout)
var _tip_btn: Control = null
var _tip_bid: String = ""
const TIP_WIDTH: float = 340.0
const TIP_DELAY: float = 0.25

func _ready() -> void:
	_lade_zuletzt()
	_baue_leiste()
	get_viewport().size_changed.connect(_lage)
	TouchControlsSettings.changed.connect(func(_an): _lage())
	var spalte := get_node_or_null("../HUD/RightColumn") as Control
	if spalte != null: spalte.resized.connect(_lage)
	resized.connect(_hinweis_lage)
	_lage()
	GameState.build_menu_update_requested.connect(refresh)
	GameState.placement_mode_changed.connect(func(_m,_s): refresh())
	GameState.state_changed.connect(_on_state_changed)
	GameState.building_placed.connect(_on_building_placed)
	visibility_changed.connect(_tip_hide)
	call_deferred("_build_tip")

func _baue_leiste() -> void:
	var outer := VBoxContainer.new(); outer.name = "Outer"
	outer.add_theme_constant_override("separation", 6); add_child(outer)
	_strip = ScrollContainer.new(); _strip.name = "Karten"
	_strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_strip.custom_minimum_size = Vector2(0, KARTE.y + 12.0); _strip.visible = false
	_strip.get_h_scroll_bar().custom_minimum_size.y = 8.0   # das Theme gibt der Leiste sonst keine Höhe
	outer.add_child(_strip)
	var reihe := HBoxContainer.new(); reihe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER; _strip.add_child(reihe)
	_container = HBoxContainer.new(); _container.name = "Liste"
	_container.add_theme_constant_override("separation", 6); reihe.add_child(_container)
	_info = UITheme.lbl("", "Muted"); _info.visible = false; reihe.add_child(_info)

	var hdr := HBoxContainer.new(); hdr.name = "Header"
	hdr.add_theme_constant_override("separation", 4); outer.add_child(hdr)
	_epoch_btn = UITheme.btn("Epoche 1", "", Vector2(136, 52)); _epoch_btn.name = "EpochBtn"
	_epoch_btn.add_theme_font_size_override("font_size", 12)
	_epoch_btn.clip_text = true
	_epoch_btn.pressed.connect(_on_epoch_btn_pressed); hdr.add_child(_epoch_btn)
	_kat_knopf(hdr, ZULETZT, "Zuletzt", "🕘", UITheme.C_TEXT)
	for k in KATEGORIEN: _kat_knopf(hdr, str(k["id"]), str(k["name"]), str(k["icon"]), UITheme.CAT_COLORS[k["id"]])
	_suchfeld = LineEdit.new(); _suchfeld.name = "Suche"
	_suchfeld.placeholder_text = "Suchen …"; _suchfeld.clear_button_enabled = true
	_suchfeld.custom_minimum_size = Vector2(130, 0); _suchfeld.add_theme_font_size_override("font_size", 14)
	_suchfeld.tooltip_text = "Name oder Ware eingeben, z. B. Wasser. Enter wählt den ersten Treffer."
	_suchfeld.text_changed.connect(func(_t): refresh())
	_suchfeld.text_submitted.connect(_on_suche_enter)
	hdr.add_child(_suchfeld)

func _kat_knopf(hdr: Control, id: String, titel: String, icon: String, farbe: Color) -> void:
	var b := UITheme.btn("", "BuildItem", Vector2(76, 52)); b.name = "Kat_" + id
	b.toggle_mode = true; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.clip_contents = true
	b.tooltip_text = "Zuletzt gebaut" if id == ZULETZT else titel
	var vb := VBoxContainer.new(); vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER; vb.add_theme_constant_override("separation", -2); b.add_child(vb)
	for teil in [[icon, 20, farbe], [titel, 12, UITheme.C_TEXT]]:
		var l := UITheme.lbl(str(teil[0])); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.clip_text = true
		l.add_theme_font_size_override("font_size", int(teil[1])); l.add_theme_color_override("font_color", teil[2])
		vb.add_child(l)
	b.pressed.connect(func(): open_category("" if _offen == id and _suchfeld.text == "" else id))
	hdr.add_child(b); _kat_btns[id] = b

## Unten in der Mitte. Mit Touch oben links unter den Waren, die Karten klappen nach unten auf: Unten wechselt das iPhone die Apps.
func _lage() -> void:
	var oben: bool = TouchControlsSettings.enabled
	_strip.get_parent().move_child(_strip, 1 if oben else 0)
	set_anchors_preset(Control.PRESET_TOP_LEFT if oben else Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_END if oben else Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_END if oben else Control.GROW_DIRECTION_BEGIN
	offset_top = 42.0 if oben else -8.0; offset_bottom = offset_top
	_breite_anpassen()

## "Tippen zum Platzieren" steht unter den Waren, mit Touch unter der Bauleiste
func _hinweis_lage() -> void:
	var h := get_node_or_null("../PlacementHint") as Control
	if h != null: h.offset_top = UITheme.free_top(self) + 10.0; h.offset_bottom = h.offset_top + 26.0

func _breite_anpassen() -> void:
	var oben: bool = TouchControlsSettings.enabled
	var platz: float = get_viewport_rect().size.x - 16.0
	var spalte := get_node_or_null("../HUD/RightColumn") as Control
	if oben: platz -= maxf(176.0, spalte.size.x if spalte != null else 0.0) + 8.0
	var breite: float = minf(platz, MAX_BREITE)
	# große UI-Skalierung = wenig Platz: Knöpfe schmaler, unter den Symbolen kleinere Schrift
	var eng: bool = breite < 1100.0
	_epoch_btn.custom_minimum_size.x = 132.0 if eng else 136.0
	_epoch_btn.add_theme_font_size_override("font_size", 10 if eng else 12)
	_suchfeld.custom_minimum_size.x = 92.0 if eng else 130.0
	for id in _kat_btns:
		var b := _kat_btns[id] as Button
		b.custom_minimum_size.x = 60.0 if eng else 76.0
		(b.get_child(0).get_child(1) as Label).add_theme_font_size_override("font_size", 10 if eng else 12)
	offset_left = 8.0 if oben else -breite * 0.5; offset_right = offset_left + breite

## Öffnet eine Kategorie (ID aus KATEGORIEN oder ZULETZT); "" schließt die Kartenreihe.
func open_category(id: String) -> void:
	_offen = id
	_suchfeld.text = ""; _suchfeld.release_focus()
	_strip.scroll_horizontal = 0
	refresh(true)

func _input(event: InputEvent) -> void:
	# Klick außerhalb beendet die Texteingabe, sonst blieben die Kameratasten gesperrt
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and _suchfeld.has_focus() \
			and not _suchfeld.get_global_rect().has_point((event as InputEventMouseButton).position):
		_suchfeld.release_focus()

func _unhandled_key_input(event: InputEvent) -> void:
	# ESC schließt erst die Kartenreihe; Platzieren abbrechen und Pause macht weiter der GameController
	if not is_visible_in_tree() or not event.is_pressed() or (event as InputEventKey).keycode != KEY_ESCAPE: return
	if not GameState.placement_mode.is_empty() or not _strip.visible: return
	open_category(""); get_viewport().set_input_as_handled()

func _on_suche_enter(_t: String) -> void:
	_suchfeld.release_focus()
	for c in _container.get_children():
		if c is Button and c.name != "Baustufe" and not c.is_queued_for_deletion() and not (c as Button).disabled:
			(c as Button).pressed.emit(); return

# ── Zuletzt gebaut ───────────────────────────────────────────────────────────
func _on_building_placed(b) -> void:
	# nur, was der Spieler selbst setzt (nicht Startgebäude oder das Gründungspaket einer Kolonie)
	if b == null or GameState.placement_mode != "BUILDING" or str(GameState.placement_sub) != str(b.id): return
	_zuletzt.erase(str(b.id)); _zuletzt.push_front(str(b.id))
	if _zuletzt.size() > MAX_ZULETZT: _zuletzt.resize(MAX_ZULETZT)
	var cf := ConfigFile.new(); cf.set_value("bau", "zuletzt", _zuletzt); cf.save(CFG_PATH)
	if _offen == ZULETZT: refresh()

func _lade_zuletzt() -> void:
	var cf := ConfigFile.new()
	if cf.load(CFG_PATH) != OK: return
	var liste: Variant = cf.get_value("bau", "zuletzt", [])
	if liste is Array:
		for id in liste:
			if BuildingData.BUILDINGS.has(str(id)) and _zuletzt.size() < MAX_ZULETZT: _zuletzt.append(str(id))

# ── Epoche ───────────────────────────────────────────────────────────────────
## Versucht, die nächste Epoche freizuschalten.
func _on_epoch_btn_pressed() -> void:
	var next_id: String = TechTreeSys.get_next_epoch_id()
	var baum: BuildingEntity = BuildingSys.hauptbaum()
	if baum == null: return
	if next_id == "" or baum.is_rebuild:                      # schon dabei oder nur noch die Krone übrig: zum Baum springen, dort steht alles
		GameState.building_selected.emit(baum); return
	if not TechTreeSys.epoch_requirement_met(next_id): GameState.notify(BuildingSys.ausbau_hindernis(baum)); return
	Auftraege.tun("epoche", [next_id])
	refresh()

## Text des Epochen-Knopfs: was als Nächstes ansteht (forschen, Baum wachsen lassen, Material, Bau)
func _update_epoch_btn() -> void:
	if _epoch_btn == null: return
	var cur: int = TechTreeSys.get_epoch()
	var next_id: String = TechTreeSys.get_next_epoch_id()
	if next_id == "":
		var alt: BuildingEntity = BuildingSys.hauptbaum()
		_epoch_btn.text = "Goldene Zeit" if alt == null or alt.level > BuildingData.STUFE_MAX else ("👑 Goldene Krone\n%s" % (alt.stand_text() if alt.is_rebuild else "Baum ansehen"))
		_epoch_btn.disabled = alt == null
		_epoch_btn.theme_type_variation = ""
		return
	# Der Aufstieg ist der Ausbau des Frettchenbaums: erst forschen, dann Material sammeln, dann bauen.
	var baum: BuildingEntity = BuildingSys.hauptbaum(); var ziel: String = BuildingData.zeitalter(cur + 1)
	var kann: bool = false
	if baum != null and baum.is_rebuild:
		_epoch_btn.text = "🌳 ➡ %s\n%s" % [ziel, baum.stand_text()]
	elif not TechTreeSys.epoch_requirement_met(next_id):
		_epoch_btn.text = "➡ %s\nForschung: %d/%d" % [ziel, TechTreeSys.get_epoch_unlocked_count(cur), TechTreeSys.get_epoch_unlock_requirement(cur)]
	else:
		_epoch_btn.text = "🌳 Baum\nwachsen lassen"; kann = true
	_epoch_btn.tooltip_text = "Der Frettchenbaum wächst in die %s. Er braucht: %s" % [ziel, _preis_text(BuildingData.ausbau_kosten("TOWN_HALL", cur + 1))]
	_epoch_btn.disabled = false
	_epoch_btn.theme_type_variation = "PrimaryButton" if kann else ""

static func _preis_text(k: Dictionary) -> String:
	return ", ".join(k.keys().map(func(r): return "%d %s" % [int(k[r]), BuildingData.res_name(str(r))]))

# ── Welche Einträge? ─────────────────────────────────────────────────────────
## Freigeschaltet und auf dieser Karte sinnvoll?
func _verfuegbar(e: String, unlocked: Array) -> bool:
	if e.begins_with("FIELD:"): return "FARMHOUSE" in unlocked
	if e.begins_with("RAIL:"): return "STATION" in unlocked or GameState.dev_all_buildings
	if e.contains(":"): return true
	# v16.6: Erkundungsstation nur auf Entdeckerkarten (Nebel) sinnvoll
	if e == "OBSERVATORY" and not ExploreSys.enabled and not GameState.dev_all_buildings: return false
	return e in unlocked

func _name(e: String) -> String:
	if e.begins_with("PATH:"): return str((BuildingData.PATH_TYPES[e.get_slice(":", 1)] as Dictionary)["name"])
	if e == "TERRAIN:DYNAMITE": return "Sprengstoff (%d)" % int(float(ResourceSys.resources.get("DYNAMITE", 0.0)))
	if WERKZEUGE.has(e): return str((WERKZEUGE[e] as Dictionary)["name"])
	return str(BuildingData.get_building(_kennung(e)).get("name", e))

func _kosten(e: String) -> Dictionary:
	if e.begins_with("PATH:"): return (BuildingData.PATH_TYPES[e.get_slice(":", 1)] as Dictionary).get("costs", {}) as Dictionary
	match e:
		"RAIL:PLACE": return RailSys.RAIL_COSTS
		"TERRAIN:RAISE": return {"STONE": 2}
		"TERRAIN:DYNAMITE": return {"DYNAMITE": 1}
	if e.contains(":"): return {}
	return BuildingData.get_building(_kennung(e)).get("costs", {}) as Dictionary

## Auf welcher Stufe wird gerade gebaut? Höchstens so weit wie die Epoche.
func _stufe() -> int: return clampi(GameState.baustufe, 1, TechTreeSys.get_epoch())
func _stufe_von(e: String) -> int: return maxi(_stufe(), BuildingData.start_stufe(e))
func _kennung(e: String) -> String: return BuildingData.kennung(e, _stufe())

## Karte ganz links: ein Klick wählt die nächste Stufe, nach der höchsten geht es wieder von vorn los.
func _stufen_karte() -> Button:
	var btn := UITheme.btn("Neue Gebäude:\nStufe %d\n%s\n(antippen wechselt)" % [_stufe(), BuildingData.ZEITALTER[_stufe() - 1]], "BuildItem", Vector2(KARTE.x, KARTE.y))
	btn.name = "Baustufe"; btn.add_theme_font_size_override("font_size", 12)
	btn.tooltip_text = "Antippen wechselt die Stufe. Höhere Stufen kosten den Bau und alle Ausbauten auf einmal."
	btn.pressed.connect(func(): GameState.baustufe = _stufe() % TechTreeSys.get_epoch() + 1; refresh(true))
	return btn

func _baubar(e: String) -> bool:
	if e.begins_with("TERRAIN:"): return ResourceSys.can_afford(_kosten(e))
	if GameState.dev_all_buildings: return true
	if e.contains(":"): return _kosten(e).is_empty() or ResourceSys.can_afford(_kosten(e))
	return BuildingSys.can_build(_kennung(e))

## Passt der Eintrag zur Suche? Gesucht wird im Namen und in den Waren, die das Gebäude liefert.
func _passt(e: String, suche: String) -> bool:
	var text: String = _name(e)
	if not e.contains(":"):
		var d: Dictionary = BuildingData.BUILDINGS[e] as Dictionary
		var waren: Array = [d.get("produces", ""), d.get("collects_resource", "")]
		waren.append_array(d.get("recipes", []) as Array)
		for w in waren: text += " " + BuildingData.res_name(str(w))
	return text.to_lower().contains(suche)

func _suche() -> String: return _suchfeld.text.strip_edges().to_lower()

## Liefert {"liste": sichtbare Einträge, "info": Hinweistext}
func _inhalt() -> Dictionary:
	var unlocked: Array = TechTreeSys.get_unlocked_buildings()
	var liste: Array = []; var gesperrt: Array = []
	var s: String = _suche()
	if s != "":
		for k in KATEGORIEN:
			for e in k["items"]:
				if not _passt(str(e), s): continue
				if _verfuegbar(str(e), unlocked): liste.append(str(e))
				elif not str(e).contains(":") and (e != "OBSERVATORY" or ExploreSys.enabled): gesperrt.append(_name(str(e)))
		var info: String = ""
		if liste.is_empty() and gesperrt.is_empty(): info = "Nichts gefunden."
		elif not gesperrt.is_empty():
			info = "Noch nicht erforscht:\n" + "\n".join(gesperrt.slice(0, 4)) + ("\n…" if gesperrt.size() > 4 else "")
		return {"liste": liste, "info": info}
	if _offen == ZULETZT:
		for e in _zuletzt:
			if _verfuegbar(str(e), unlocked): liste.append(str(e))
		return {"liste": liste, "info": "Hier erscheinen die Gebäude, die du zuletzt gebaut hast." if liste.is_empty() else ""}
	for k in KATEGORIEN:
		if k["id"] != _offen: continue
		for e in k["items"]:
			if _verfuegbar(str(e), unlocked): liste.append(str(e))
	return {"liste": liste, "info": "Hier ist noch nichts erforscht." if liste.is_empty() else ""}

# ── Aufbau ───────────────────────────────────────────────────────────────────
## v15.8 (Performance): die Karten werden nur neu gebaut, wenn sich ihr Inhalt WIRKLICH ändert -
## erkannt an einer Signatur (Einträge, Auswahl, Bezahlbarkeit der Kosten).
var _last_sig: String = ""

func _menu_signature(inhalt: Dictionary) -> String:
	var parts: PackedStringArray = ["%s:%s" % [GameState.placement_mode, str(GameState.placement_sub)], str(inhalt["info"]), "%d/%d" % [_stufe(), TechTreeSys.get_epoch()]]
	for e in inhalt["liste"]:
		var bits: String = "1" if _baubar(e) else "0"
		var costs: Dictionary = _kosten(e)
		for res in costs: bits += "1" if ResourceSys.has(str(res), float(costs[res])) else "0"
		parts.append(_name(e) + bits)
	return "|".join(parts)

func refresh(force: bool = false) -> void:
	if not is_inside_tree() or _container == null: return
	_update_epoch_btn()
	var s: String = _suche()
	for id in _kat_btns: (_kat_btns[id] as Button).set_pressed_no_signal(s == "" and id == _offen)
	if s == "" and _offen == "":
		if _strip.visible:
			_strip.visible = false; _tip_hide(); _last_sig = ""
			_leeren()
		return
	var inhalt: Dictionary = _inhalt()
	var sig: String = _menu_signature(inhalt)
	if not force and sig == _last_sig and _strip.visible: return
	_last_sig = sig
	# Der Tooltip darf bei einem Neuaufbau NICHT schließen, sondern wird danach an die neue Karte
	# gebunden. Schließen tut ihn nur: Maus weg, Klick, Menü weg.
	var keep_tip: String = _tip_bid if (_tip != null and _tip.visible) else ""
	_leeren()
	if TechTreeSys.get_epoch() > 1 and (inhalt["liste"] as Array).any(func(e): return BuildingData.hat_stufen(str(e))): _container.add_child(_stufen_karte())
	for e in inhalt["liste"]: _container.add_child(_karte(str(e)))
	_info.text = str(inhalt["info"]); _info.visible = _info.text != ""
	_strip.visible = true
	if keep_tip != "": _tip_rebind(keep_tip)

func _leeren() -> void:
	for c in _container.get_children():
		_container.remove_child(c); c.queue_free()

## Karte: Bild des Modells (oder Symbol), Name, Kosten.
func _karte(e: String) -> Button:
	var werkzeug: bool = e.contains(":")
	var an: bool = _baubar(e)
	var btn := UITheme.btn("", "BuildItem", Vector2(maxf(KARTE.x, _kosten(e).size() * 37.0 + 10.0), KARTE.y))
	btn.disabled = not an; btn.toggle_mode = true; btn.clip_contents = true
	var modus: String = e.get_slice(":", 0) if werkzeug else "BUILDING"
	var unterart: String = e.get_slice(":", 1) if werkzeug else e
	btn.set_pressed_no_signal(GameState.placement_mode == modus and str(GameState.placement_sub) == unterart)
	var vb := VBoxContainer.new(); vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	vb.add_theme_constant_override("separation", 0); btn.add_child(vb)
	var pfad: String = "res://assets/build_icons/%s.png" % (e if werkzeug else BuildingData.aussehen(e, _stufe()))
	if not werkzeug and ResourceLoader.exists("res://assets/build_icons/%s_%d.png" % [e, _stufe_von(e)]): pfad = "res://assets/build_icons/%s_%d.png" % [e, _stufe_von(e)]
	elif not werkzeug and not ResourceLoader.exists(pfad): pfad = "res://assets/build_icons/%s.png" % e
	if not werkzeug and ResourceLoader.exists(pfad):
		var bild := TextureRect.new(); bild.texture = load(pfad)
		bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bild.size_flags_vertical = Control.SIZE_EXPAND_FILL; bild.mouse_filter = Control.MOUSE_FILTER_IGNORE; vb.add_child(bild)
	else:
		var sym := UITheme.lbl(str((WERKZEUGE[e] if werkzeug else BuildingData.BUILDINGS[e])["icon"]))
		sym.add_theme_font_size_override("font_size", 34); sym.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sym.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; sym.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if e.begins_with("PATH:"): sym.add_theme_color_override("font_color", ((BuildingData.PATH_TYPES[unterart] as Dictionary)["color"] as Color).lightened(0.25))
		vb.add_child(sym)
	var tl := UITheme.lbl(_name(e)); tl.add_theme_font_size_override("font_size", 12 if tl.text.length() < 16 else 11)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tl.clip_text = true
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; tl.mouse_filter = Control.MOUSE_FILTER_IGNORE; vb.add_child(tl)
	var rt := RichTextLabel.new(); rt.bbcode_enabled = true; rt.fit_content = true
	rt.scroll_active = false; rt.autowrap_mode = TextServer.AUTOWRAP_OFF; rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rt.add_theme_font_size_override("normal_font_size", 11)
	rt.text = "[center]" + _costs_rich(_kosten(e)) + "[/center]"; vb.add_child(rt)
	if not an: btn.modulate = Color(1, 1, 1, 0.6)
	btn.pressed.connect(func(): GameState.set_placement(modus, unterart); refresh(true))
	btn.pressed.connect(_tip_hide)     # Klick (Platzieren) schließt den Tooltip
	if werkzeug:
		btn.tooltip_text = "%s\n%s" % [_name(e), str((WERKZEUGE[e] as Dictionary)["hint"])]
	else:
		btn.set_meta("bid", e)
		btn.mouse_entered.connect(func(): _tip_request(btn, e))
		btn.mouse_exited.connect(func(): _tip_exit(btn))
	return btn

## Kostenzeile mit BBCode: getönte Icons, nicht bezahlbare Beträge in Rot.
func _costs_rich(costs: Dictionary) -> String:
	var parts: Array = []
	var icons: Dictionary = BuildingData.RESOURCE_ICONS
	for res in costs:
		var r: String = str(res)
		var need: float = float(costs[res])
		var col: Color = UITheme.RES_COLORS.get(r, UITheme.C_TEXT_MUTED)
		var amount_col: Color = UITheme.C_TEXT_MUTED if ResourceSys.has(r, need) else UITheme.C_DANGER
		parts.append("[color=%s]%s[/color] [color=%s]%s[/color]" % [UITheme.hex(col), str(icons.get(r, "?")), UITheme.hex(amount_col), str(costs[res])])
	return "  ".join(parts) if not parts.is_empty() else "[color=#b8a98c]kostenlos[/color]"

func _on_state_changed(state: GameState.State) -> void:
	visible = (state == GameState.State.PLAYING)


# ── Tooltip (v15.7) ──────────────────────────────────────────────────────────────────────────
func _build_tip() -> void:
	var host: Node = get_parent()
	if host == null or _tip != null: return
	_tip_timer = Timer.new(); _tip_timer.one_shot = true; _tip_timer.wait_time = TIP_DELAY
	_tip_timer.timeout.connect(_tip_show)
	add_child(_tip_timer)
	# Wächter: solange der Tooltip offen ist, prüft er alle 0.1 s, ob die Maus noch über dem Eintrag ist
	_tip_poll = Timer.new(); _tip_poll.wait_time = 0.1; _tip_poll.one_shot = false
	_tip_poll.timeout.connect(_tip_check)
	add_child(_tip_poll)
	_tip = UITheme.panel("FloatPanel")
	_tip.name = "BuildingTooltip"
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.z_index = 80
	_tip.visible = false
	_tip.custom_minimum_size = Vector2(TIP_WIDTH, 0)
	_tip.size = Vector2(TIP_WIDTH, 10)
	var mg := MarginContainer.new(); mg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]: mg.add_theme_constant_override("margin_" + side, 8)
	for side2 in ["top", "bottom"]: mg.add_theme_constant_override("margin_" + side2, 6)
	_tip.add_child(mg)
	_tip_label = RichTextLabel.new()
	_tip_label.bbcode_enabled = true; _tip_label.fit_content = true; _tip_label.scroll_active = false
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_label.custom_minimum_size = Vector2(TIP_WIDTH - 32.0, 0)
	_tip_label.add_theme_font_size_override("normal_font_size", 13)
	mg.add_child(_tip_label)
	host.add_child(_tip)

func _tip_request(btn: Control, bid: String) -> void:
	if _tip == null or TouchControlsSettings.enabled: return   # Touch: kein Hover
	_tip_btn = btn; _tip_bid = bid
	_tip_timer.start()

func _tip_hide() -> void:
	if _tip_timer != null: _tip_timer.stop()
	if _tip_poll != null: _tip_poll.stop()
	_tip_btn = null
	if _tip != null: _tip.visible = false

## Nur für Tests: feste Mausposition statt der echten (headless gibt es keinen Mauszeiger).
var debug_mouse: Vector2 = Vector2(-1, -1)

func _mouse_pos() -> Vector2:
	return debug_mouse if debug_mouse.x >= 0.0 else get_global_mouse_position()

func _mouse_over(c: Control) -> bool:
	return c != null and is_instance_valid(c) and c.is_inside_tree() and c.get_global_rect().has_point(_mouse_pos())

## mouse_exited kann auch feuern, wenn der Eintrag nur neu gebaut wird (Maus noch drüber) -> dann ignorieren.
func _tip_exit(btn: Control) -> void:
	if btn == _tip_btn and (_mouse_over(btn) or Time.get_ticks_msec() < _tip_grace_until): return
	_tip_hide()

func _tip_check() -> void:
	if _tip == null or not _tip.visible: return
	# Ein gerade neu gebauter Eintrag ist erst nach dem nächsten Layout-Durchlauf positioniert (Größe 0):
	# bis dahin nicht urteilen, sonst schließt der Wächter den Tooltip zufällig direkt nach dem Neuaufbau.
	if _tip_btn != null and is_instance_valid(_tip_btn) and (_tip_btn.size.x < 1.0 or Time.get_ticks_msec() < _tip_grace_until):
		return
	if _tip_btn == null or not _mouse_over(_tip_btn):
		_tip_hide()
	else:
		_tip_place()

## Nach dem Menü-Neuaufbau: Tooltip an den neuen Eintrag derselben Gebäude-ID hängen (Kosten-Farben aktuell).
func _tip_rebind(bid: String) -> void:
	for c in _container.get_children():
		if c.is_queued_for_deletion(): continue
		if c.has_meta("bid") and str(c.get_meta("bid")) == bid:
			_tip_btn = c as Control
			_tip_bid = bid
			_tip_grace_until = Time.get_ticks_msec() + 250
			_tip_label.text = BuildingTooltip.build(_kennung(bid))
			_tip.reset_size()
			call_deferred("_tip_place")
			return
	_tip_hide()

func _tip_show() -> void:
	if _tip == null or _tip_btn == null or not is_instance_valid(_tip_btn) or _tip_bid == "": return
	_tip_label.text = BuildingTooltip.build(_kennung(_tip_bid))
	_tip.visible = true
	_tip.reset_size()
	if _tip_poll != null: _tip_poll.start()
	call_deferred("_tip_place")

## Über der Karte, nie aus dem Bildschirm heraus.
func _tip_place() -> void:
	if _tip == null or _tip_btn == null or not is_instance_valid(_tip_btn): return
	var vp: Vector2 = get_viewport_rect().size
	var br: Rect2 = _tip_btn.get_global_rect()
	var x: float = clampf(br.get_center().x - _tip.size.x * 0.5, 8.0, maxf(8.0, vp.x - _tip.size.x - 8.0))
	_tip.global_position = Vector2(x, maxf(44.0, get_global_rect().position.y - _tip.size.y - 8.0))
