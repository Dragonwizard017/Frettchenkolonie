class_name NetzPanel
extends Control
## "Mit Freunden spielen" (v16.36). Zwei Gesichter: im Hauptmenü das Fenster zum Beitreten (beitritt_bauen),
## im Pausenmenü die Seite zum Eröffnen eines Raums (raum_bauen). Die Verbindung selbst macht Mehrspieler.gd.

const DATEI: String = "user://netz.cfg"           # Name und Adresse, nie der Raumcode
var _netz: Mehrspieler = null
var _name: LineEdit = null
var _adresse: LineEdit = null
var _code: LineEdit = null
var _los: Button = null
var _hinweis: Label = null
var _heimnetz: CheckButton = null
var _vorher: VBoxContainer = null
var _raum: VBoxContainer = null
var _code_text: Label = null
var _liste: VBoxContainer = null

func _feld(vb: Container, titel: String, platzhalter: String, laenge: int) -> LineEdit:
	vb.add_child(UITheme.lbl(titel, "Muted"))
	var e := LineEdit.new(); e.placeholder_text = platzhalter; e.max_length = laenge; e.custom_minimum_size = Vector2(0, 44)
	vb.add_child(e)
	return e

func _text(vb: Container, t: String, art: String = "Muted") -> Label:
	var l := UITheme.lbl(t, art); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 280; vb.add_child(l)
	return l

func _merken() -> void:
	var c := ConfigFile.new(); c.set_value("netz", "name", _name.text.strip_edges()); c.set_value("netz", "adresse", _adresse.text.strip_edges()); c.save(DATEI)

func _vorbelegen() -> void:
	var c := ConfigFile.new(); c.load(DATEI)
	_name.text = str(c.get_value("netz", "name", "")).left(16); _adresse.text = str(c.get_value("netz", "adresse", "")).left(200)

# ── Beitreten (Hauptmenü) ───────────────────────────────────────────────────

func beitritt_bauen(netz: Mehrspieler) -> void:
	_netz = netz; hide(); set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dunkel := ColorRect.new(); dunkel.color = Color(0.06, 0.04, 0.02, 0.55); dunkel.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(dunkel)
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(cc)
	var p := UITheme.panel("Dialog"); p.custom_minimum_size = Vector2(460, 0); cc.add_child(p)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 8); p.add_child(vb)
	vb.add_child(UITheme.dialog_header("Mit Freunden spielen", _schliessen))
	_text(vb, "Dein Freund öffnet in seiner Welt das Pausenmenü und dort „Mit Freunden spielen“. Den Raumcode gibst du hier ein.")
	_name = _feld(vb, "Dein Name", "Frettchen", 16)
	_code = _feld(vb, "Raumcode", "ABCD-EFGH", 12)
	_adresse = _feld(vb, "Adresse", "", 200)
	_adresse.placeholder_text = "wie diese Webseite" if OS.has_feature("web") else "zum Beispiel 192.168.1.5"
	_hinweis = _text(vb, "", "Chip")
	_los = UITheme.btn("Beitreten", "PrimaryButton", Vector2(0, 50)); _los.name = "BeitretenBtn"; vb.add_child(_los)
	_los.pressed.connect(_beitreten); _code.text_submitted.connect(func(_t): _beitreten())
	_vorbelegen()
	_netz.geaendert.connect(_beitritt_zeigen)

func oeffnen(meldung: String = "") -> void:
	show(); move_to_front(); _beitritt_zeigen(); _hinweis.text = meldung

func _schliessen() -> void:
	if _netz.aktiv(): _netz.verlassen()
	hide()

## Im Browser läuft die Verbindung über dieselbe Adresse wie die Webseite
static func web_adresse() -> String:
	if not OS.has_feature("web"): return ""
	var host: String = str(JavaScriptBridge.eval("location.host", true)); var sicher: bool = str(JavaScriptBridge.eval("location.protocol", true)) == "https:"
	return ("wss://%s/raum" if sicher else "ws://%s/raum") % host

func _beitreten() -> void:
	if _netz.aktiv(): _netz.verlassen(); return
	if Vermittler.code_saeubern(_code.text) == "": _hinweis.text = "Der Raumcode hat 8 Zeichen."; return
	var adr: String = _adresse.text.strip_edges()
	if adr == "": adr = web_adresse()
	if adr == "": _hinweis.text = "Trage die Adresse ein. Dein Freund sieht sie bei sich."; return
	_merken()
	if not _netz.beitreten(_name.text, adr, _code.text): _hinweis.text = "Diese Adresse geht nicht."

func _beitritt_zeigen() -> void:
	if not visible: return
	_los.text = "Abbrechen" if _netz.aktiv() else "Beitreten"
	_hinweis.text = {"verbindet": "Verbinden …", "laedt": "Die Welt kommt an …"}.get(_netz.stand, "")

# ── Raum eröffnen (Pausenmenü) ──────────────────────────────────────────────

func raum_bauen() -> void:
	var alles := VBoxContainer.new(); alles.name = "Alles"; alles.add_theme_constant_override("separation", 8); add_child(alles)
	alles.minimum_size_changed.connect(func(): custom_minimum_size = alles.get_combined_minimum_size())
	resized.connect(func(): alles.size = size)
	_vorher = VBoxContainer.new(); _vorher.name = "Vorher"; _vorher.add_theme_constant_override("separation", 8); alles.add_child(_vorher)
	_text(_vorher, "Bis zu drei Freunde sehen deine Welt live und laufen als Frettchen mit. Bauen können sie noch nicht.")
	_name = _feld(_vorher, "Dein Name", "Frettchen", 16)
	_heimnetz = CheckButton.new(); _heimnetz.name = "Heimnetz"; _heimnetz.text = "Geräte im Heimnetz dürfen herein"; _heimnetz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heimnetz.tooltip_text = "Aus: Nur dieser Computer selbst kann verbinden, zum Beispiel über Tailscale."
	_vorher.add_child(_heimnetz)
	_adresse = _feld(_vorher, "Eigener Server (sonst leer lassen)", "", 200)
	_los = UITheme.btn("Raum eröffnen", "PrimaryButton", Vector2(0, 48)); _los.name = "EroeffnenBtn"; _los.pressed.connect(_eroeffnen); _vorher.add_child(_los)
	_raum = VBoxContainer.new(); _raum.name = "Raum"; _raum.add_theme_constant_override("separation", 8); alles.add_child(_raum)
	_raum.add_child(UITheme.lbl("Raumcode", "Muted"))
	_code_text = UITheme.lbl("", "Title"); _code_text.name = "Code"; _raum.add_child(_code_text)
	var kopie := UITheme.btn("Code kopieren", "", Vector2(0, 40)); kopie.pressed.connect(func(): DisplayServer.clipboard_set(_code_text.text)); _raum.add_child(kopie)
	_liste = VBoxContainer.new(); _liste.name = "Liste"; _raum.add_child(_liste)
	var ende := UITheme.btn("Raum schließen", "DangerButton", Vector2(0, 44)); ende.name = "SchliessenBtn"; ende.pressed.connect(func(): _netz.verlassen()); _raum.add_child(ende)
	_hinweis = _text(alles, "")
	_vorbelegen()

func _notification(was: int) -> void:
	if was != NOTIFICATION_VISIBILITY_CHANGED or _vorher == null or not is_visible_in_tree(): return
	if _netz == null:
		_netz = get_tree().root.find_child("Mehrspieler", true, false) as Mehrspieler
		if _netz == null: return
		_netz.geaendert.connect(_raum_zeigen); _netz.beendet.connect(func(g: String): _hinweis.text = g)
	_raum_zeigen()

func _eroeffnen() -> void:
	var adr: String = _adresse.text.strip_edges()
	if adr == "" and OS.has_feature("web"): adr = web_adresse()
	_merken()
	if not _netz.eroeffnen(_name.text, adr, _heimnetz.button_pressed): _hinweis.text = "Das hat nicht geklappt. Läuft auf diesem Computer schon ein Raum?"

static func heim_adressen() -> PackedStringArray:
	var aus := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32)): aus.append(a)
	return aus

func _raum_zeigen() -> void:
	var gast: bool = GameState.gast
	_vorher.visible = not _netz.aktiv(); _raum.visible = _netz.rolle == "gastgeber" and _netz.stand == "drin"
	if gast: _hinweis.text = "Du bist zu Besuch. Zurück geht es mit „Zum Hauptmenü“."; return
	_hinweis.text = "Verbinden …" if _netz.stand == "verbindet" else ""
	if not _raum.visible: return
	_code_text.text = _netz.code.insert(4, "-")
	if _netz.vermittler != null:
		_hinweis.text = "Adresse zum Eintippen: " + " oder ".join(heim_adressen()) if _heimnetz.button_pressed else "Nur dieser Computer kann verbinden. Für andere Geräte den Schalter für das Heimnetz benutzen."
	for k in _liste.get_children(): k.queue_free()
	for n in _netz.spieler:
		var z := HBoxContainer.new(); _liste.add_child(z)
		var l := UITheme.lbl(str(_netz.spieler[n]["name"]) + ("" if n == 0 or _netz.spieler[n]["bereit"] else " (lädt)")); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; z.add_child(l)
		if n != 0:
			var b := UITheme.btn("Entfernen", "GhostButton", Vector2(0, 40)); b.pressed.connect(_netz.entfernen.bind(n)); z.add_child(b)
