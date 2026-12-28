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
var _zusehen: Button = null
var _bitten: Button = null
var _eigene: Button = null
var _wahl: HBoxContainer = null
var _server: CheckButton = null                   # an = über den eigenen Server, aus = Heimnetz
var _server_box: VBoxContainer = null
var _server_zeile: HBoxContainer = null
var _server_text: Label = null
var _server_feld: LineEdit = null
var _direkt: Control = null                       # was nur ohne Server gebraucht wird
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
	var c := ConfigFile.new(); c.load(DATEI)
	c.set_value("netz", "name", _name.text.strip_edges()); c.set_value("netz", "ueber_server", _server.button_pressed); c.set_value("netz", "server", kurz(_server_feld.text))
	if _adresse != null: c.set_value("netz", "adresse", _adresse.text.strip_edges())
	c.save(DATEI)

func _vorbelegen() -> void:
	var c := ConfigFile.new(); c.load(DATEI)
	var adr: String = str(c.get_value("netz", "adresse", "")).left(200); var server: String = str(c.get_value("netz", "server", "")).left(200)
	if server == "" and adr.contains(".ts.net"): server = adr; adr = ""      # früher einmal von Hand eingetippt: ab jetzt reicht der Schalter
	_name.text = str(c.get_value("netz", "name", "")).left(16); _server_feld.text = kurz(server)
	if _adresse != null: _adresse.text = adr
	_server.set_pressed_no_signal(bool(c.get_value("netz", "ueber_server", server != ""))); _server_zeigen()

## "https://name.ts.net/raum" -> "name.ts.net", so steht sie auch da
static func kurz(a: String) -> String:
	return a.strip_edges().trim_prefix("https://").trim_prefix("wss://").trim_suffix("/").trim_suffix("/raum")

## Schalter für den eigenen Server. Die Adresse steht nur auf diesem Gerät, nie im Spiel: Das Projekt ist öffentlich.
func _server_bauen(vb: Container) -> void:
	_server = CheckButton.new(); _server.name = "UeberServer"; _server.text = "Server über Tailscale"; _server.custom_minimum_size = Vector2(0, 44)
	_server.tooltip_text = "An: über den eigenen Server spielen, auch von unterwegs. Tailscale muss auf beiden Geräten an sein.\nAus: nur im Heimnetz oder auf diesem Computer."
	_server.toggled.connect(func(_an): _server_zeigen()); vb.add_child(_server)
	_server_zeile = HBoxContainer.new(); vb.add_child(_server_zeile)
	_server_text = UITheme.lbl("", "Muted"); _server_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _server_text.clip_text = true; _server_zeile.add_child(_server_text)
	var aendern := UITheme.btn("Ändern", "GhostButton", Vector2(0, 40)); aendern.name = "ServerAendern"; _server_zeile.add_child(aendern)
	aendern.pressed.connect(func(): _server_zeile.hide(); _server_box.show(); _server_feld.grab_focus())
	_server_box = VBoxContainer.new(); vb.add_child(_server_box)
	_server_feld = _feld(_server_box, "Adresse des Servers (nur einmal nötig)", "name.ts.net", 200)

func _server_zeigen() -> void:
	var an: bool = _server.button_pressed; var da: bool = kurz(_server_feld.text) != ""
	_server_text.text = kurz(_server_feld.text); _server_zeile.visible = an and da; _server_box.visible = an and not da
	if _direkt != null: _direkt.visible = not an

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
	_server_bauen(vb)
	var dv := VBoxContainer.new(); vb.add_child(dv); _direkt = dv
	_adresse = _feld(dv, "Adresse", "", 200)
	_adresse.placeholder_text = "wie diese Webseite" if OS.has_feature("web") else "zum Beispiel 192.168.1.5"
	_hinweis = _text(vb, "", "Chip")
	_los = UITheme.btn("Zusammen spielen", "PrimaryButton", Vector2(0, 50)); _los.name = "BeitretenBtn"; vb.add_child(_los)
	_los.tooltip_text = "Ihr führt die Kolonie gemeinsam: ein Lager, ein Dorf. Dein Freund muss einmal zustimmen."
	_wahl = HBoxContainer.new(); _wahl.add_theme_constant_override("separation", 8); vb.add_child(_wahl)
	_eigene = UITheme.btn("Eigene Kolonie", "", Vector2(0, 44)); _eigene.name = "EigeneBtn"; _eigene.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _wahl.add_child(_eigene)
	_eigene.tooltip_text = "Du gründest auf derselben Karte dein eigenes Dorf, mit eigenem Lager, eigener Forschung und eigenen Aufträgen. Dein Freund muss einmal zustimmen."
	_zusehen = UITheme.btn("Nur zuschauen", "", Vector2(0, 44)); _zusehen.name = "ZuschauenBtn"; _zusehen.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _wahl.add_child(_zusehen)
	_zusehen.tooltip_text = "Du siehst die Kolonie und läufst als Frettchen mit. Mitspielen kannst du später immer noch."
	_los.pressed.connect(_beitreten.bind(Mehrspieler.ZUSAMMEN)); _eigene.pressed.connect(_beitreten.bind(Mehrspieler.EIGENE)); _zusehen.pressed.connect(_beitreten.bind(Mehrspieler.ZUSEHEN)); _code.text_submitted.connect(func(_t): _beitreten())
	_vorbelegen()
	_netz.geaendert.connect(_beitritt_zeigen)

func oeffnen(meldung: String = "") -> void:
	show(); move_to_front(); _vorbelegen(); _beitritt_zeigen(); _hinweis.text = meldung

func _schliessen() -> void:
	if _netz.aktiv(): _netz.verlassen()
	hide()

## Im Browser läuft die Verbindung über dieselbe Adresse wie die Webseite
static func web_adresse() -> String:
	if not OS.has_feature("web"): return ""
	var host: String = str(JavaScriptBridge.eval("location.host", true)); var sicher: bool = str(JavaScriptBridge.eval("location.protocol", true)) == "https:"
	return ("wss://%s/raum" if sicher else "ws://%s/raum") % host

func _beitreten(wunsch: int = Mehrspieler.ZUSAMMEN) -> void:
	if _netz.aktiv(): _netz.verlassen(); return
	if Vermittler.code_saeubern(_code.text) == "": _hinweis.text = "Der Raumcode hat 8 Zeichen."; return
	var adr: String = kurz(_server_feld.text) if _server.button_pressed else _adresse.text.strip_edges()
	if _server.button_pressed and adr == "": _hinweis.text = "Trage einmal die Adresse des Servers ein."; return
	if adr == "": adr = web_adresse()
	if adr == "": _hinweis.text = "Trage die Adresse ein. Dein Freund sieht sie bei sich."; return
	_merken(); _server_zeigen(); _netz.wunsch = wunsch
	if not _netz.beitreten(_name.text, adr, _code.text): _hinweis.text = "Diese Adresse geht nicht."

func _beitritt_zeigen() -> void:
	if not visible: return
	_los.text = "Abbrechen" if _netz.aktiv() else "Zusammen spielen"; _wahl.visible = not _netz.aktiv()
	_hinweis.text = {"verbindet": "Verbinden …", "laedt": "Die Welt kommt an …"}.get(_netz.stand, "")

# ── Raum eröffnen (Pausenmenü) ──────────────────────────────────────────────

func raum_bauen() -> void:
	var alles := VBoxContainer.new(); alles.name = "Alles"; alles.add_theme_constant_override("separation", 8); add_child(alles)
	alles.minimum_size_changed.connect(func(): custom_minimum_size = alles.get_combined_minimum_size())
	resized.connect(func(): alles.size = size)
	_vorher = VBoxContainer.new(); _vorher.name = "Vorher"; _vorher.add_theme_constant_override("separation", 8); alles.add_child(_vorher)
	_text(_vorher, "Bis zu drei Freunde sehen deine Welt live und laufen als Frettchen mit. Wer mitspielen möchte, fragt dich vorher. Das Spiel merkt sich deine Antwort in dieser Welt.")
	_name = _feld(_vorher, "Dein Name", "Frettchen", 16)
	_server_bauen(_vorher)
	_heimnetz = CheckButton.new(); _heimnetz.name = "Heimnetz"; _heimnetz.text = "Geräte im Heimnetz dürfen herein"; _heimnetz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heimnetz.tooltip_text = "Aus: Nur dieser Computer selbst kann verbinden, zum Beispiel über Tailscale."
	_vorher.add_child(_heimnetz); _direkt = _heimnetz
	_los = UITheme.btn("Raum eröffnen", "PrimaryButton", Vector2(0, 48)); _los.name = "EroeffnenBtn"; _los.pressed.connect(_eroeffnen); _vorher.add_child(_los)
	_raum = VBoxContainer.new(); _raum.name = "Raum"; _raum.add_theme_constant_override("separation", 8); alles.add_child(_raum)
	_raum.add_child(UITheme.lbl("Raumcode", "Muted"))
	_code_text = UITheme.lbl("", "Title"); _code_text.name = "Code"; _raum.add_child(_code_text)
	var kopie := UITheme.btn("Code kopieren", "", Vector2(0, 40)); kopie.pressed.connect(func(): DisplayServer.clipboard_set(_code_text.text)); _raum.add_child(kopie)
	_liste = VBoxContainer.new(); _liste.name = "Liste"; _raum.add_child(_liste)
	var ende := UITheme.btn("Raum schließen", "DangerButton", Vector2(0, 44)); ende.name = "SchliessenBtn"; ende.pressed.connect(func(): _netz.verlassen()); _raum.add_child(ende)
	_hinweis = _text(alles, "")
	_bitten = UITheme.btn("Mitspielen? Gastgeber fragen", "PrimaryButton", Vector2(0, 48)); _bitten.name = "BittenBtn"; alles.add_child(_bitten)
	_bitten.pressed.connect(func(): _netz.bitten(); _hinweis.text = "Die Frage ist unterwegs …")
	_eigene = UITheme.btn("Eigene Kolonie? Gastgeber fragen", "", Vector2(0, 48)); _eigene.name = "EigeneBittenBtn"; alles.add_child(_eigene)
	_eigene.pressed.connect(func(): _netz.bitten(Mehrspieler.EIGENE); _hinweis.text = "Die Frage ist unterwegs …")
	_vorbelegen()

func _notification(was: int) -> void:
	if was != NOTIFICATION_VISIBILITY_CHANGED or _vorher == null or not is_visible_in_tree(): return
	if _netz == null:
		_netz = get_tree().root.find_child("Mehrspieler", true, false) as Mehrspieler
		if _netz == null: return
		_netz.geaendert.connect(_raum_zeigen); _netz.beendet.connect(func(g: String): _hinweis.text = g)
	if not _netz.aktiv(): _vorbelegen()
	_raum_zeigen()

func _eroeffnen() -> void:
	var adr: String = kurz(_server_feld.text) if _server.button_pressed else web_adresse()
	if _server.button_pressed and adr == "": _hinweis.text = "Trage einmal die Adresse des Servers ein."; return
	_merken(); _server_zeigen()
	if not _netz.eroeffnen(_name.text, adr, _heimnetz.button_pressed): _hinweis.text = "Das hat nicht geklappt. Läuft auf diesem Computer schon ein Raum?"

static func heim_adressen() -> PackedStringArray:
	var aus := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32)): aus.append(a)
	return aus

func _raum_zeigen() -> void:
	var gast: bool = GameState.gast; var ich: Dictionary = _netz.spieler.get(_netz.nr, {}) if gast else {}
	_bitten.visible = gast and not ich.is_empty() and not ich["baut"] and not ich["bittet"]
	_eigene.visible = gast and not ich.is_empty() and not ich["bittet"] and ich["team"] == 0
	_vorher.visible = not _netz.aktiv(); _raum.visible = _netz.rolle == "gastgeber" and _netz.stand == "drin"
	if gast:
		var lage: String = "Du schaust zu."
		if ich.get("bittet", false) and ich["eigen"]: lage = "Der Gastgeber muss deiner eigenen Kolonie noch zustimmen."
		elif ich.get("baut", false) and ich["team"] > 0: lage = "Du führst deine eigene Kolonie. Bist du nicht im Raum, ruht sie, und niemand hungert."
		elif ich.get("baut", false): lage = "Du spielst mit: Lager, Forschung und Gebäude gehören euch gemeinsam."
		elif ich.get("bittet", false): lage = "Der Gastgeber muss noch zustimmen, dass du mitspielst."
		lage += {"gleich": " Eure Welten sind gleich.", "ausgebessert": " Kleine Abweichungen wurden gerade ausgebessert.", "neu geladen": " Deine Welt wurde neu geladen."}.get(_netz.abgleich, "")
		_hinweis.text = lage + " Zurück geht es mit „Zum Hauptmenü“."; return
	_hinweis.text = "Verbinden …" if _netz.stand == "verbindet" else ""
	if not _raum.visible: return
	_code_text.text = _netz.code.insert(4, "-")
	if _netz.vermittler != null:
		_hinweis.text = "Adresse zum Eintippen: " + " oder ".join(heim_adressen()) if _heimnetz.button_pressed else "Nur dieser Computer kann verbinden. Für andere Geräte den Schalter für das Heimnetz benutzen."
	for k in _liste.get_children(): k.queue_free()
	for n in _netz.spieler:
		var z := HBoxContainer.new(); _liste.add_child(z)
		var l := UITheme.lbl(str(_netz.spieler[n]["name"]) + ("" if n == 0 or _netz.spieler[n]["bereit"] else " (lädt)")); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; z.add_child(l)
		l.add_theme_color_override("font_color", (FerretLook.spieler(int(_netz.spieler[n]["farbe"]))["farbe"] as Color).lightened(0.25))
		if n == 0: continue
		if _netz.spieler[n]["bittet"]:
			l.text += " möchte eine eigene Kolonie" if _netz.spieler[n]["eigen"] else " möchte mitspielen"; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var ja := UITheme.btn("Ja", "PrimaryButton", Vector2(56, 40)); ja.pressed.connect(_netz.erlauben.bind(n, true)); z.add_child(ja)
			var nein := UITheme.btn("Nein", "", Vector2(56, 40)); nein.pressed.connect(_netz.erlauben.bind(n, false)); z.add_child(nein)
			continue
		var s := CheckButton.new(); s.name = "Baut%d" % n; s.text = "eigene Kolonie" if _netz.spieler[n]["team"] > 0 else "spielt mit"; s.custom_minimum_size = Vector2(0, 40); s.set_pressed_no_signal(_netz.spieler[n]["baut"])
		s.tooltip_text = "An: führt die eigene Kolonie, in deinen kann nichts verändert werden.\nAus: schaut nur zu, die Kolonie ruht." if _netz.spieler[n]["team"] > 0 else "An: baut, verkauft, forscht und verwaltet Züge in deinen Kolonien, bezahlt aus deinem Lager.\nAus: schaut nur zu."
		s.toggled.connect(func(an): _netz.erlauben(n, an)); z.add_child(s)
		var b := UITheme.btn("Entfernen", "GhostButton", Vector2(0, 40)); b.pressed.connect(_netz.entfernen.bind(n)); z.add_child(b)
