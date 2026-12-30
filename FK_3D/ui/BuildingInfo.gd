## BuildingInfo.gd
extends PanelContainer

var _building: BuildingEntity = null
var _game_ctrl: Node = null
var _title_lbl: Label = null
var _status_lbl: Label = null
var _workers_lbl: Label = null
var _worker_minus_btn: Button = null
var _worker_plus_btn: Button = null
var _progress_bar: ProgressBar = null
var _upgrade_btn: Button = null
var _sell_btn: Button = null
var _priority_slider: HSlider = null
var _priority_label: Label = null
var _desc_label: Label = null
var _filter_row: HBoxContainer = null
var _filter_option: OptionButton = null
var _district_label: Label = null
var _more: Control = null
var _more_btn: Button = null
static var _mehr: bool = false      # bleibt beim Wechsel zwischen Gebäuden offen bzw. zu

func _ready() -> void:
	hide()
	set_meta("klein", true); MenuManager.register(self)
	_title_lbl      = get_node_or_null("VBox/TitleRow/TitleLabel")
	_status_lbl     = get_node_or_null("VBox/StatusLabel")
	_workers_lbl    = get_node_or_null("VBox/WorkerRow/WorkersLabel")
	_worker_minus_btn = get_node_or_null("VBox/WorkerRow/WorkerMinusBtn")
	_worker_plus_btn  = get_node_or_null("VBox/WorkerRow/WorkerPlusBtn")
	_progress_bar   = get_node_or_null("VBox/ProgressBar")
	_upgrade_btn    = get_node_or_null("VBox/Buttons/UpgradeBtn")
	_sell_btn       = get_node_or_null("VBox/More/SellBtn")
	_priority_slider = get_node_or_null("VBox/More/PriorityRow/PrioritySlider")
	_priority_label = get_node_or_null("VBox/More/PriorityRow/PriorityLabel")
	_desc_label     = get_node_or_null("VBox/More/DescLabel")
	_filter_row     = get_node_or_null("VBox/More/FilterRow")
	_filter_option  = get_node_or_null("VBox/More/FilterRow/FilterOption")
	_district_label = get_node_or_null("VBox/More/DistrictLabel")
	_more = get_node_or_null("VBox/More")
	_more_btn = get_node_or_null("VBox/Buttons/MoreBtn")
	# v16.26: ins Gebäude gehen (stellt das eigene Frettchen vor die Tür, hinein läuft man selbst)
	var reihe: Node = get_node_or_null("VBox/Buttons")
	if reihe != null:
		_geh_btn = UITheme.btn("🚪 Hinlaufen und reingehen"); _geh_btn.name = "GehBtn"; _geh_btn.visible = false
		reihe.get_parent().add_child(_geh_btn); reihe.get_parent().move_child(_geh_btn, reihe.get_index())
		_geh_btn.pressed.connect(func(): if _innen() != null: _innen().hinlaufen(_building))
	if reihe != null:
		_handel_btn = UITheme.btn("🤝 Schenken und tauschen"); _handel_btn.name = "HandelBtn"; _handel_btn.visible = false
		reihe.get_parent().add_child(_handel_btn); reihe.get_parent().move_child(_handel_btn, reihe.get_index())
		_handel_btn.pressed.connect(func(): if _building != null: get_tree().call_group("handel", "oeffnen", _building.colony_id))
	if _more_btn: _more_btn.toggled.connect(func(on: bool): _mehr = on; _refresh())
	var close: Button = get_node_or_null("VBox/TitleRow/CloseBtn")
	if close: close.pressed.connect(func(): GameState.building_deselected.emit())
	if _sell_btn:    _sell_btn.pressed.connect(_on_sell)
	if _upgrade_btn: _upgrade_btn.pressed.connect(_on_upgrade)
	if _priority_slider: _priority_slider.value_changed.connect(func(v): if _building: Auftraege.tun("vorrang", [_building.tile_x, _building.tile_y, int(v)]))
	if _worker_minus_btn: _worker_minus_btn.pressed.connect(_on_worker_minus)
	if _worker_plus_btn:  _worker_plus_btn.pressed.connect(_on_worker_plus)
	if _filter_option: _filter_option.item_selected.connect(_on_filter_selected)

func set_game_controller(gc: Node) -> void:
	_game_ctrl = gc

func show_building(b: BuildingEntity, gc: Node) -> void:
	_building = b; _game_ctrl = gc; show(); _refresh()

func _process(_dt: float) -> void:
	if visible and _building != null:
		_refresh()
		# immer direkt über der Bauleiste (deren Höhe wechselt beim Auf- und Zuklappen)
		offset_bottom = UITheme.free_bottom(self) - get_viewport_rect().size.y - 8.0
		offset_top = minf(offset_top, offset_bottom - 1.0)
		if size.y > get_combined_minimum_size().y: offset_top = offset_bottom - get_combined_minimum_size().y

func _refresh() -> void:
	if _building == null: return
	for k in [_upgrade_btn, _sell_btn, _more_btn]:
		if k != null: (k as Control).visible = true
	if _more: _more.visible = _mehr
	if _more_btn:
		_more_btn.set_pressed_no_signal(_mehr)
		_more_btn.text = "Weniger" if _mehr else "Mehr …"
	if _geh_btn:
		var am_haus: bool = InteriorData.AM_HAUS.has(_building.aussehen) and not _building.is_under_construction
		_geh_btn.visible = InteriorData.betretbar(_building) or am_haus
		if _geh_btn.visible and _innen() != null:
			_geh_btn.disabled = not am_haus and not _innen().hat_tuer(_building)
			_geh_btn.text = "Kein Platz für eine Tür" if _geh_btn.disabled else ("🐾 Hinlaufen und mitarbeiten" if am_haus else "🚪 Hinlaufen und reingehen")
			_geh_btn.tooltip_text = "Mindestens eine Seite muss frei sein: kein Gebäude, kein Wasser, kein höherer Boden." if _geh_btn.disabled else ""
	if _title_lbl and _building.btype == "TOWN_HALL":
		_title_lbl.text = _building.icon + (" Baum mit goldener Krone" if _building.level > BuildingData.STUFE_MAX else " Baum der " + BuildingData.zeitalter(_building.level).replace("Goldene ", "Goldenen "))
	elif _title_lbl: _title_lbl.text = "%s %s%s" % [_building.icon, _building.name, (" · Stufe %d" % _building.level if BuildingData.GROESSE.has(_building.id) else "")]
	if _status_lbl:
		if _building.is_under_construction:
			# Feature (v11.0): solange noch Baumaterial fehlt, gibt es noch
			# gar keinen "echten" Baufortschritt (siehe GameController.
			# _process_construction()) - die Status-Zeile zeigt das jetzt
			# klar an, statt einfach bei 0% zu verharren.
			var verb: String = "Ausbau auf Stufe %d" % _building.ziel_stufe if _building.is_rebuild else "Im Bau"
			if not _building.is_fully_supplied():
				_status_lbl.text = _baum_text() if _building.btype == "TOWN_HALL" else "Wartet auf Material: %s" % _missing_str(_building)
			else:
				_status_lbl.text = "%s... %d%%" % [verb, int(_building.construction_progress / maxf(1.0, _building.construction_work_needed) * 100.0)]
		elif _building.btype == "FARMHOUSE":
			# Feature (v14.5, Timberborn-Feld-System): zeigt Lagerfüllstand
			# UND Feld-Aufschlüsselung in einem - macht sofort sichtbar, ob
			# gerade z.B. "keine Felder zugewiesen" oder "alle wachsen noch"
			# der Grund für Stillstand ist, statt dass das wie ein Bug wirkt.
			var stored2: int = int(_building.get_local_storage_total())
			var cap2: int = int(_building.local_storage_capacity)
			var status3: String = "Aktiv" if _building.is_active else "Inaktiv"
			var st: Dictionary = FarmSys.get_district_stats(int(_building.district_id))
			var fstr: String = "keine Felder zugewiesen ⚠️" if int(st.get("total",0)) == 0 \
				else "%d Felder (🟫%d 🌱%d 🌾%d)" % [int(st.get("total",0)), int(st.get("empty",0)), int(st.get("growing",0)), int(st.get("ready",0))]
			_status_lbl.text = "%s | Lager: %d/%d | %s" % [status3, stored2, cap2, fstr]
		elif _building.local_storage_capacity > 0.0:
			# Feature (v11.0): Lager-Füllstand des Gebäudes selbst (siehe
			# Anfrage: "muss irgendwie am Herstellungsgebäude angezeigt
			# werden, weil die Resourcen dort gelagert werden").
			var stored: int = int(_building.get_local_storage_total())
			var cap: int = int(_building.local_storage_capacity)
			var status: String = "Aktiv" if _building.is_active else "Inaktiv"
			_status_lbl.text = "%s | Lager: %d/%d" % [status, stored, cap]
		elif _building.btype == "HOUSING":
			# Feature (v11.1, Betten): zeigt belegte/freie Schlafplätze direkt
			# am Wohnhaus an.
			_status_lbl.text = "🛏️ Betten: %d/%d belegt" % [_building.residents.size(), _building.max_residents]
		elif _building.collects_resource == "WATER":
			# Feature (v13.7, Fix zum gemeldeten Wasser-Bug): zeigt jetzt direkt
			# an, wie gut die Wasserversorgung am Standort ist, statt dass die
			# Ursache für "0 Wasser trotz Arbeiter" unsichtbar bleibt.
			var status2: String = "Aktiv" if _building.is_active else "Inaktiv"
			# v14.6: gleiche Basis wie die Produktion (BuildingEntity._collect)
			var lvl: float = minf(1.0, WaterSys.get_water_volume_near(_building.tile_x, _building.tile_y, _building.collection_radius) / 3.0)
			var hint: String = ""
			if lvl < 0.15:
				hint = "  ⚠️ Kaum Wasser in der Nähe - näher an See/Fluss bauen oder Damm errichten hilft!"
			elif lvl < 0.5:
				hint = "  💧 Fördermenge mittelmässig (weiter weg vom Wasser)"
			_status_lbl.text = "%s | Tank: %d/%d%s" % [status2, int(ResourceSys.water), int(ResourceSys.water_capacity), hint]
			if _building.water_rate > 0.0:
				_status_lbl.text = "Fördert %d 💧 pro Minute | Tank: %d/%d%s" % [roundi(_building.water_rate * 60.0), int(ResourceSys.water), int(ResourceSys.water_capacity), hint]
				if ResourceSys.water < 1.0: _status_lbl.text += "\nDie Frettchen trinken gerade alles sofort weg."
			elif _building.max_workers > 0 and _building.get_effective_worker_cap() == 0:
				_status_lbl.text = "Niemand eingeteilt: Mit + ein Frettchen hinschicken.\n" + _status_lbl.text
		else:
			_status_lbl.text = "Aktiv" if _building.is_active else "Inaktiv"
	if _status_lbl and not _building.is_under_construction:
		var pr: Dictionary = _building.get_problem()
		if not pr.is_empty(): _status_lbl.text = "%s %s\n%s" % [str(pr["icon"]), str(pr["text"]), _status_lbl.text]
	if _workers_lbl:
		_workers_lbl.text = "Arbeiter: %d/%d" % [_building.assigned_workers.size(), _building.get_effective_worker_cap()] if _building.max_workers > 0 else ""
		if not _building.assigned_workers.is_empty() and not _building.is_under_construction:
			_workers_lbl.text += "  ·  Laune %+d %%" % int(round((_building.get_worker_mood() - 1.0) * 100.0))
			var fest: float = PopMgr.fest_tempo(_building.colony_id)
			if fest > 0.0: _workers_lbl.text += "  ·  Fest +%d %%" % roundi(fest * 100.0)
			_workers_lbl.tooltip_text = "Glückliche Frettchen arbeiten schneller (80 % bis 120 %)."
			_workers_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	if _worker_minus_btn or _worker_plus_btn:
		var show_controls: bool = _building.max_workers > 0 and not _building.is_under_construction
		if _worker_minus_btn:
			_worker_minus_btn.visible = show_controls
			_worker_minus_btn.disabled = _building.get_effective_worker_cap() <= 0
		if _worker_plus_btn:
			_worker_plus_btn.visible = show_controls
			_worker_plus_btn.disabled = _building.get_effective_worker_cap() >= _building.max_workers
	if _progress_bar:
		if _building.is_under_construction:
			_progress_bar.value = _building.construction_progress / maxf(1.0, _building.construction_work_needed) * 100.0; _progress_bar.show()
		elif _building.produces != "" or not _building.recipes.is_empty():
			var ct: float = float(BuildingData.PRODUCTION_CHAINS.get(_building.produces,{}).get("time",5.0))
			_progress_bar.value = _building.production_progress / ct * 100.0; _progress_bar.show()
		else: _progress_bar.hide()
	if _upgrade_btn:
		var auf: int = _building.naechste_stufe()
		_upgrade_btn.visible = BuildingData.hat_stufen(_building.id) and not _building.is_under_construction
		if auf == 0: _upgrade_btn.text = "Ganz ausgebaut" if _building.btype != "TOWN_HALL" else "Goldene Krone 👑"
		elif _building.btype == "TOWN_HALL": _upgrade_btn.text = "Wachsen lassen\n%s" % _costs_str(BuildingData.ausbau_kosten(_building.id, auf))
		elif auf > TechTreeSys.get_epoch() and not GameState.dev_all_buildings: _upgrade_btn.text = "Stufe %d erst in der\n%s" % [auf, BuildingData.ZEITALTER[auf - 1]]
		else: _upgrade_btn.text = "Ausbauen auf Stufe %d\n%s" % [auf, _costs_str(BuildingData.ausbau_kosten(_building.id, auf))]
		_upgrade_btn.disabled = BuildingSys.ausbau_hindernis(_building) != ""
		_upgrade_btn.tooltip_text = "" if auf == 0 else BuildingSys.ausbau_hindernis(_building) if _upgrade_btn.disabled and _building.btype == "TOWN_HALL" else "Stufe %d: %s\n%s" % [auf, BuildingData.ausbau_text(_building.id, auf), _costs_str(BuildingData.ausbau_kosten(_building.id, auf))]
	if _sell_btn:
		# Feature (v11.0): Erstattung basiert jetzt auf tatsächlich
		# angeliefertem Material (delivered_resources), nicht mehr auf den
		# vollen Baukosten - siehe BuildingSystem.sell().
		var rd: Dictionary = {}
		var src: Dictionary = _building.delivered_resources if _building.is_under_construction else _building.costs
		for r in src: rd[r] = int(float(src[r]) * 0.7)
		_sell_btn.text = "Ausbau abbrechen" if _building.is_rebuild else "Verkaufen (%s)" % _costs_str(rd)
		_sell_btn.tooltip_text = "Das angelieferte Material kommt zurück ins Lager." if _building.is_rebuild else ""
	if _priority_slider and _building.max_workers > 0:
		_priority_slider.show(); if _priority_label: _priority_label.show()
		_priority_slider.set_value_no_signal(float(_building.work_priority))
		if _priority_label: _priority_label.text = "Priorität: %d" % _building.work_priority
	elif _priority_slider:
		_priority_slider.hide(); if _priority_label: _priority_label.hide()
	# Feature (v11.1, Logistik-Feinschliff): Filter-Auswahl nur für fertige
	# Lagerhäuser sichtbar (Verkaufsbuden, Decos etc. haben keinen Sinn dafür).
	if _filter_row:
		var show_filter: bool = _building.btype == "STORAGE" \
			and _building.storage_capacity > 0.0 and not _building.is_under_construction
		_filter_row.visible = show_filter
		if show_filter and _filter_option:
			var idx: int = 0
			if _building.storage_filter != "":
				idx = BuildingData.STORAGE_FILTER_OPTIONS.find(_building.storage_filter) + 1
			_filter_option.select(maxi(0, idx))
	if _desc_label:
		var desc: String = BuildingTooltip.description(_building.id)
		var weiter: int = _building.naechste_stufe()
		if weiter > 0: desc += "\n\nNächste Stufe (%s): %s." % [BuildingData.zeitalter(weiter), BuildingData.ausbau_text(_building.id, weiter)]
		if _building.btype == "TOWN_HALL" and weiter > 0 and not _building.is_rebuild and BuildingSys.ausbau_hindernis(_building) != "": desc += "\n" + BuildingSys.ausbau_hindernis(_building)
		_desc_label.text = desc; _desc_label.visible = desc != ""
	# Feature (v11.11, Distrikt-System): zeigt den Bezirk dieses Gebäudes,
	# eingefärbt in der jeweiligen Bezirksfarbe (siehe DistrictSystem.gd).
	if _district_label:
		var did: int = int(_building.district_id)
		var dname: String = DistrictSys.get_district_name(did)
		_district_label.text = "🏘️ %s" % dname
		var col: Array = ((DistrictSys.districts.get(did, {}) as Dictionary).get("color", [0.7,0.7,0.7]) as Array)
		if col.size() == 3:
			_district_label.add_theme_color_override("font_color", Color(float(col[0]), float(col[1]), float(col[2])))
		_district_label.visible = true
	_fremd_pruefen()

## Gebäude eines anderen Spielers: ansehen ja, bedienen nein
func _fremd_pruefen() -> void:
	if _handel_btn != null: _handel_btn.visible = _building != null and ColonySys.fremd(_building.colony_id)
	if _building == null or not ColonySys.fremd(_building.colony_id): return
	for k in [_upgrade_btn, _sell_btn, _worker_minus_btn, _worker_plus_btn, _priority_slider, _priority_label, _filter_row, _more_btn, _more]:
		if k != null: (k as Control).visible = false
	if _title_lbl: _title_lbl.text = "%s %s · %s" % [_building.icon, _building.name, ColonySys.get_name_of(_building.colony_id)]

## Was der Frettchenbaum schon hat und was noch fehlt, je Ware eine Zeile
func _baum_text() -> String:
	var t: PackedStringArray = ["Alle bringen Material zum Baum:"]
	for r in _building.costs:
		var soll: int = int(_building.costs[r]); var da: int = mini(soll, int(_building.delivered_resources.get(r, 0.0)))
		t.append("%s %s %d / %d%s" % [str(BuildingData.RESOURCE_ICONS.get(str(r), "")), BuildingData.res_name(str(r)), da, soll, " ✅" if da >= soll else ""])
	return "\n".join(t)

func _costs_str(costs: Dictionary) -> String:
	var parts: Array = []
	for r in costs: parts.append(str(BuildingData.RESOURCE_ICONS.get(str(r),"?"))+str(costs[r]))
	return " ".join(parts)

## Feature (v11.0): zeigt, was an einer Baustelle noch fehlt, z.B. "🪵15 🪨0"
## - macht sichtbar, worauf Bau-/Lagerfrettchen gerade warten.
func _missing_str(b: BuildingEntity) -> String:
	var parts: Array = []
	for r in b.costs:
		var missing: float = b.get_missing_amount(str(r))
		if missing > 0.01:
			parts.append(str(BuildingData.RESOURCE_ICONS.get(str(r),"?"))+str(int(ceil(missing))))
	return " ".join(parts) if not parts.is_empty() else "-"

var _geh_btn: Button = null
var _handel_btn: Button = null
func _innen() -> InteriorManager:
	return get_tree().get_first_node_in_group("innenraeume") as InteriorManager

func _on_sell() -> void:
	var abbruch: bool = _building != null and _building.is_rebuild
	if _game_ctrl and _game_ctrl.has_method("sell_selected_building"): _game_ctrl.call("sell_selected_building")
	if not abbruch: hide()

func _on_upgrade() -> void:
	if _game_ctrl and _game_ctrl.has_method("upgrade_selected_building"): _game_ctrl.call("upgrade_selected_building")

func _on_worker_minus() -> void:
	if _building == null: return
	_stellen(-1)

func _on_worker_plus() -> void:
	if _building == null: return
	_stellen(1)

func _stellen(um: int) -> void:
	Auftraege.tun("stellen", [_building.tile_x, _building.tile_y, um])

## Feature (v11.1, Logistik-Feinschliff): Index 0 = "Alles" (kein Filter),
## Index 1..n = BuildingData.STORAGE_FILTER_OPTIONS[Index-1].
func _on_filter_selected(idx: int) -> void:
	if _building == null: return
	Auftraege.tun("filter", [_building.tile_x, _building.tile_y, "" if idx <= 0 else str(BuildingData.STORAGE_FILTER_OPTIONS[idx - 1])])
