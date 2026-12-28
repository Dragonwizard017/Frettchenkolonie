extends PanelContainer
## Fenster "Schenken und tauschen" mit den Kolonien der Freunde (Mehrspieler, Stufe 5). Geöffnet aus dem Kolonien-Fenster und dem Gebäudefenster.
## Dazu die kleine Karte, die ein neues Angebot zeigt, ohne das Spiel anzuhalten.

var _an: int = -1
var _wer: OptionButton = null
var _wahl: Dictionary = {}                       # "schenk", "gib", "will" -> [Ware, Menge]
var _liste: VBoxContainer = null
var _titel: Label = null
var _karte: PanelContainer = null
var _karte_text: Label = null
var _karte_ja: Button = null
var _karte_nr: int = 0
var _spaeter: Dictionary = {}                    # Angebote, die man sich später ansehen will

func _ready() -> void:
	hide(); add_to_group("handel"); MenuManager.register(self)
	_bauen(); _karte_bauen.call_deferred()
	GameState.hud_update_requested.connect(_auffrischen)
	MenuManager.open_state_changed.connect(func(_offen): _karte_zeigen.call_deferred())
	GameState.state_changed.connect(func(_s): _karte_zeigen()); GameState.fp_mode_changed.connect(func(_a): _karte_zeigen())

func oeffnen(kolonie: int) -> void:
	_an = kolonie; _freunde_fuellen(); show(); _auffrischen()

func _bauen() -> void:
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 8); add_child(vb)
	vb.add_child(UITheme.dialog_header("🤝 Schenken und tauschen", hide))
	var z := HBoxContainer.new(); vb.add_child(z)
	z.add_child(UITheme.lbl("Mit", "Muted"))
	_wer = OptionButton.new(); _wer.name = "Wer"; _wer.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _wer.custom_minimum_size.y = 40; z.add_child(_wer)
	_wer.item_selected.connect(func(i: int): _an = _wer.get_item_id(i); _auffrischen())
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; vb.add_child(sc)
	var in_ := VBoxContainer.new(); in_.size_flags_horizontal = Control.SIZE_EXPAND_FILL; in_.add_theme_constant_override("separation", 8); sc.add_child(in_)
	in_.add_child(UITheme.lbl("Verschenken", "Heading"))
	_zeile(in_, "schenk", "", "WOOD", 1)
	var s := UITheme.btn("🎁 Schenken", "PrimaryButton", Vector2(0, 44)); s.name = "SchenkenBtn"; in_.add_child(s)
	s.pressed.connect(func(): Auftraege.tun("schenken", [_an] + _gewaehlt("schenk")); _auffrischen())
	in_.add_child(HSeparator.new()); in_.add_child(UITheme.lbl("Tauschen", "Heading"))
	_zeile(in_, "gib", "Ich gebe", "WOOD", 1); _zeile(in_, "will", "Ich möchte", "STONE", 1)
	var t := UITheme.btn("🤝 Angebot machen", "", Vector2(0, 44)); t.name = "AngebotBtn"; in_.add_child(t)
	t.pressed.connect(func(): Auftraege.tun("angebot", [_an] + _gewaehlt("gib") + _gewaehlt("will")); _auffrischen())
	in_.add_child(HSeparator.new()); _titel = UITheme.lbl("Offene Angebote", "Heading"); in_.add_child(_titel)
	_liste = VBoxContainer.new(); _liste.name = "Liste"; _liste.add_theme_constant_override("separation", 6); in_.add_child(_liste)

func _zeile(vb: Container, k: String, titel: String, ware: String, menge: int) -> void:
	var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 8); vb.add_child(z)
	if titel != "":
		var l := UITheme.lbl(titel, "Muted"); l.custom_minimum_size.x = 86; z.add_child(l)
	var w := OptionButton.new(); w.name = "Ware_" + k; w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; w.clip_text = true; w.custom_minimum_size.y = 40; z.add_child(w)
	for r in BuildingData.STORAGE_FILTER_OPTIONS: w.add_item(str(r))
	w.select(BuildingData.STORAGE_FILTER_OPTIONS.find(ware))
	var m := OptionButton.new(); m.name = "Menge_" + k; m.custom_minimum_size = Vector2(84, 40); z.add_child(m)
	for n in Handel.MENGEN: m.add_item(str(n))
	m.select(menge); _wahl[k] = [w, m]

func _gewaehlt(k: String) -> Array:
	return [BuildingData.STORAGE_FILTER_OPTIONS[(_wahl[k][0] as OptionButton).selected], Handel.MENGEN[(_wahl[k][1] as OptionButton).selected]]

func _freunde_fuellen() -> void:
	var f: Array = Handel.freunde(); _wer.clear()
	if not f.has(_an): _an = f[0] if not f.is_empty() else -1
	for id in f:
		_wer.add_item(ColonySys.get_name_of(id), id)
		if id == _an: _wer.select(_wer.item_count - 1)

func _auffrischen() -> void:
	_karte_zeigen()
	if not visible: return
	var f: Array = Handel.freunde()
	if f.is_empty(): hide(); return
	if f.size() != _wer.item_count: _freunde_fuellen()
	for k in _wahl:                                                      # hinter jeder Ware steht, wie viel da ist
		var o: OptionButton = _wahl[k][0]
		if o.get_popup().visible: continue
		for i in o.item_count:
			var r: String = BuildingData.STORAGE_FILTER_OPTIONS[i]
			o.set_item_text(i, "%s %s (%s %d)" % [BuildingData.RESOURCE_ICONS.get(r, ""), BuildingData.res_name(r), "dort" if k == "will" else "da:", Handel.bestand(_an if k == "will" else ColonySys.active_id, r)])
	for c in _liste.get_children(): _liste.remove_child(c); c.queue_free()
	for nr in Handel.angebote:
		var a: Dictionary = Handel.angebote[nr]; var von_mir: bool = not ColonySys.fremd(a["von"])
		if not von_mir and ColonySys.fremd(a["an"]): continue
		var l := UITheme.lbl(("Du bietest %s: %s gegen %s" % [ColonySys.get_name_of(a["an"]), Handel.wort(a["gibt"], a["gib"]), Handel.wort(a["wills"], a["will"])]) if von_mir
			else "%s gibt %s und möchte %s" % [ColonySys.get_name_of(a["von"]), Handel.wort(a["gibt"], a["gib"]), Handel.wort(a["wills"], a["will"])])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _liste.add_child(l)
		var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 8); _liste.add_child(z)
		if not von_mir:
			var ja := UITheme.btn("Annehmen", "PrimaryButton", Vector2(0, 40)); ja.name = "Ja%d" % nr; ja.tooltip_text = Handel.hindernis(nr); ja.disabled = ja.tooltip_text != ""; z.add_child(ja)
			ja.pressed.connect(func(): Auftraege.tun("angebot_ja", [nr]); _auffrischen())
			if ja.disabled:
				var g := UITheme.lbl(ja.tooltip_text, "Muted"); g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _liste.add_child(g)
		var nein := UITheme.btn("Zurückziehen" if von_mir else "Ablehnen", "", Vector2(0, 40)); nein.name = "Weg%d" % nr; z.add_child(nein)
		nein.pressed.connect(func(): Auftraege.tun("angebot_weg", [nr]); _auffrischen())
	_titel.text = "Offene Angebote" if _liste.get_child_count() > 0 else "Keine offenen Angebote"

# ── Karte bei einem neuen Angebot ───────────────────────────────────────────

func _karte_bauen() -> void:
	_karte = PanelContainer.new(); _karte.name = "AngebotKarte"; _karte.theme_type_variation = "Dialog"; _karte.hide(); get_parent().add_child(_karte)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 8); _karte.add_child(vb)
	_karte_text = UITheme.lbl("", "Heading"); _karte_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(_karte_text)
	var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 8); vb.add_child(z)
	_karte_ja = UITheme.btn("Annehmen", "PrimaryButton", Vector2(0, 44)); _karte_ja.name = "Ja"; z.add_child(_karte_ja)
	_karte_ja.pressed.connect(func(): Auftraege.tun("angebot_ja", [_karte_nr]); _weglegen())
	var nein := UITheme.btn("Ablehnen", "", Vector2(0, 44)); nein.name = "Nein"; z.add_child(nein); nein.pressed.connect(func(): Auftraege.tun("angebot_weg", [_karte_nr]); _weglegen())
	var sp := UITheme.btn("Später", "GhostButton", Vector2(0, 44)); sp.name = "Spaeter"; z.add_child(sp); sp.pressed.connect(_weglegen)
	_karte.resized.connect(_karte_mitte); get_viewport().size_changed.connect(_karte_mitte)

func _weglegen() -> void: _spaeter[_karte_nr] = true; _karte_zeigen()
func _karte_mitte() -> void: _karte.position = Vector2(((get_parent() as Control).size.x - _karte.size.x) * 0.5, 118.0)

func _karte_zeigen() -> void:
	if _karte == null: return
	_karte_nr = 0
	var gc: Node = get_tree().root.find_child("GameScreen", true, false); var frage: Control = get_parent().get_node_or_null("NetzAnfrage") as Control
	if GameState.is_playing() and not (GameState.gast and not GameState.gast_baut) and not MenuManager.is_any_open() and not (gc != null and bool(gc.get("_fp_mode"))) and not (frage != null and frage.visible):
		for nr in Handel.angebote:
			if _karte_nr == 0 and not _spaeter.has(nr) and not ColonySys.fremd(Handel.angebote[nr]["an"]): _karte_nr = nr
	for nr in _spaeter.keys():
		if not Handel.angebote.has(nr): _spaeter.erase(nr)
	_karte.visible = _karte_nr != 0
	if _karte_nr == 0: return
	var a: Dictionary = Handel.angebote[_karte_nr]; var warum: String = Handel.hindernis(_karte_nr)
	_karte_text.text = "%s gibt dir %s\nund möchte dafür %s%s" % [ColonySys.get_name_of(a["von"]), Handel.wort(a["gibt"], a["gib"]), Handel.wort(a["wills"], a["will"]), "\n" + warum if warum != "" else ""]
	_karte_ja.disabled = warum != ""; _karte.reset_size(); _karte_mitte()
