## ExpeditionPanel.gd
extends PanelContainer

func _ready() -> void:
	hide()
	MenuManager.register(self)
	GameState.expedition_returned.connect(func(_r: Dictionary): if visible: _refresh())

func open() -> void:
	show()
	_refresh()

func _refresh() -> void:
	# Build UI on demand - no @onready needed
	for c in get_children(): c.queue_free()

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	add_child(vb)

	vb.add_child(UITheme.dialog_header("🗺️ Expeditionen", hide))

	vb.add_child(_sep())

	if ExpeditionSys.active_expeditions.is_empty():
		var lbl := Label.new(); lbl.text = "Keine aktiven Expeditionen."
		lbl.add_theme_color_override("font_color", UITheme.C_TEXT_MUTED)
		vb.add_child(lbl)
	else:
		for expd in ExpeditionSys.active_expeditions:
			var row := HBoxContainer.new(); vb.add_child(row)
			var lbl := Label.new()
			var d_elapsed: float = float(expd.get("days_elapsed") if expd is Dictionary else expd.days_elapsed)
			var d_total:   float = float(expd.get("days_total")   if expd is Dictionary else expd.days_total)
			var ename: String    = str(expd.get("exp_name")       if expd is Dictionary else expd.exp_name)
			lbl.text = "%s  %.1f/%.0f Tage" % [ename, d_elapsed, d_total]
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(lbl)
			var bar := ProgressBar.new(); bar.value = d_elapsed/maxf(1.0,d_total)*100.0
			bar.custom_minimum_size = Vector2(80,0); row.add_child(bar)

	vb.add_child(_sep())

	var ctrl_row := HBoxContainer.new(); vb.add_child(ctrl_row)
	ctrl_row.add_child(_lbl("Frettchen:"))
	var fspin := SpinBox.new(); fspin.min_value=1; fspin.max_value=4; fspin.value=2
	ctrl_row.add_child(fspin)
	ctrl_row.add_child(_lbl("  Tage:"))
	var dspin := SpinBox.new(); dspin.min_value=ExpeditionSys.MIN_DAYS; dspin.max_value=ExpeditionSys.MAX_DAYS; dspin.value=2
	ctrl_row.add_child(dspin)

	var info := UITheme.lbl("Kostet 2 Werkzeuge. Mehr Frettchen tragen mehr heim, längere Reisen finden Besseres." + (" Ab 3 Tagen suchen sie nach Nachbardörfern im Nebel." if ExploreSys.enabled else ""), "Small")
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(info)
	if not ExpeditionSys.can_send():
		vb.add_child(UITheme.lbl("Du brauchst zuerst ein Expeditionslager.", "Muted"))
	var send_btn := UITheme.btn("", "PrimaryButton")
	send_btn.text = "Expedition starten"
	send_btn.disabled = not ExpeditionSys.can_send()
	send_btn.pressed.connect(func():
		Auftraege.tun("expedition", [int(fspin.value), int(dspin.value)])
		_refresh()
	)
	vb.add_child(send_btn)

func _lbl(text: String) -> Label:
	var l := Label.new(); l.text = text; return l

func _sep() -> HSeparator:
	return HSeparator.new()
