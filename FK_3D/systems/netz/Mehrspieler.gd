class_name Mehrspieler
extends Node
## Mehrspieler, Stufe 4: Gäste sehen die Welt des Gastgebers live und laufen als Frettchen mit. Wer mitspielen darf, baut auch mit.
## Der Gastgeber merkt sich jeden in seinem Spielstand (bekannte): Beim nächsten Mal hat er dasselbe Recht, dieselbe Farbe und denselben Platz.
## Oder er bekommt eine eigene Kolonie auf derselben Karte ("team" ab 1, siehe ColonySystem). Ist er nicht da, ruht sie.
## Hängt am GameController.
##
## Der Gastgeber rechnet alles, der Gast rechnet nichts selbst (GameController._gast_process) (GameState.gast) und verändert nichts selbst.
##   einmal            ganze Welt wie ein Spielstand, in Stücken
##   8 x je Sekunde    Uhrzeit, Frettchen, Züge, Mitspieler (_takt_bauen)
##   1 x je Sekunde    was sich geändert hat (_aenderungen): Lager, Forschung, Gebäude, Kacheln ...
##   sofort            was ein Auftrag verändert hat (eilig)
##   reihum, 1 x je Minute   Prüfsummen von allem (_abgleich_schicken). Stimmt beim Gast etwas nicht, holt er nur diesen Teil neu
## Vom Gast kommen nur seine eigene Position, POS_BYTES fest, und Wünsche (_wunsch_pruefen). Die prüft und führt Auftraege.gd aus.
## Sicherheit: empfangen wird nur mit bytes_to_var (keine Objekte, kein Code). Größen sind begrenzt. Nie load() mit empfangenen Pfaden.

signal geaendert                                  # Zustand oder Mitspieler, für die Anzeige
signal beendet(grund: String)                     # Verbindung ist weg
signal welt_da(daten: Dictionary)                 # Gast: ganze Welt ist angekommen

enum { P_WELT = 1, P_TAKT = 2, P_NEU = 3, P_ANTWORT = 4, P_POS = 6, P_BEREIT = 7, P_WUNSCH = 8, P_ANMELDEN = 9, P_BITTE = 10, P_ABGLEICH = 11, P_FEHLT = 12 }
const POS_BYTES: int = 27                         # Art, Ort, Blick, sichtbar, Kachel des Hauses, Arbeit, Zug
const ARBEIT_MIN: int = 4000                      # so lange (ms) muss ein Gast sichtbar gearbeitet haben, bevor es etwas gibt
const ARBEIT_WEIT: float = 9.0                    # so nah muss er draußen dran sein
const SCHLUESSEL: int = 16                        # Bytes, daran erkennt der Gastgeber einen Gast wieder
const MAX_BEKANNTE: int = 50
const STUMM: int = 4000                           # ms ohne Nachricht, dann darf derselbe Schlüssel den alten Platz übernehmen
const STAND: int = 8                              # Gastgeber und Gast brauchen denselben (der Vermittler prüft das nicht)
const MAX_WUNSCH: int = 4000                      # Bytes je Nachricht
const WUNSCH_TEMPO: float = 40.0                  # Wünsche je Sekunde und Gast, das Dreifache auf einmal
const TAKT: float = 0.125
const SCHRITTE: int = 64                          # in so vielen Häppchen: 0 Blöcke, 1 Gebäude, 2 Frettchen, ab 3 die Spalten der Karte
const MAX_FEHLT: int = 8000                       # Bytes
const STUECK: int = 30000
const MAX_WELT: int = 48 * 1024 * 1024            # ausgepackt
const MAX_TAKT: int = 2 * 1024 * 1024
const MAX_WARTEND: int = 600
const MAX_KARTE: int = 200
const WERTE: int = 18                             # Zahlen je Frettchen im Takt

var rolle: String = ""                            # "" | "gastgeber" | "gast"
var stand: String = "aus"                         # aus | verbindet | laedt | drin
var code: String = ""
var nr: int = 0
var mein_name: String = "Frettchen"
var spieler: Dictionary = {}                      # Nr -> {"name", "pos", "yaw", "sichtbar", "bereit", "haus"}; 0 = Gastgeber. haus = Kachel des Gebäudes, in dem
                                                  # er gerade ist, pos zählt dann ab der Tür des Raums. DRAUSSEN = nicht drinnen.
                                                  # "farbe" (FerretLook.SPIELER), "baut" = darf mitbauen, "bittet" = wartet auf Antwort,
                                                  # "eigen" = und zwar auf eine eigene Kolonie, "team" = 0 spielt beim Gastgeber mit, ab 1 eigene Kolonie
const DRAUSSEN := Vector2i(-1, -1)
var bekannte: Dictionary = {}                     # Gastgeber, liegt im Spielstand: Prüfsumme des Schlüssels -> {"name", "baut", "farbe", "team", "x", "z"}
var schluessel: String = ""                       # Gast: eigener Schlüssel (hex), bleibt auf diesem Gerät
enum { ZUSEHEN, ZUSAMMEN, EIGENE }
var wunsch: int = ZUSAMMEN                        # Gast: worum er beim Beitreten bittet
var vermittler: Vermittler = null                 # nur wenn er in diesem Spiel läuft

var war_gast: bool = false                        # für die Anzeige, nachdem die Verbindung weg ist
var gc: Node = null
var _ws: WebSocketPeer = null
var _seit: int = 0
var _t_takt: float = 0.0
var _t_neu: float = 0.0
var _anfrage: NetzAnfrage = null
var _karte: NetzGruenden = null
var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
var runde: float = 60.0                           # Sekunden, bis alles einmal verglichen ist (der Test stellt es kürzer)
var abweichungen: int = 0                         # Gast: wie oft etwas nicht gestimmt hat, seit er dabei ist
var abgleich: String = ""                         # Gast: "" | "gleich" | "ausgebessert" | "neu geladen", für die Anzeige
var _t_abgleich: float = 0.0
var _schritt: int = 0
var _daneben: Dictionary = {}                     # Gast: Schritt -> wie oft hintereinander etwas nicht gestimmt hat
var _runde_gut: bool = true
var _baut_auf: bool = false                       # Gast: Welt ist angekommen und wird gerade aufgebaut
var _t_laden: int = 0                             # Gast: wann zuletzt die ganze Welt neu angefordert wurde
var _figuren: Dictionary = {}                     # Nr -> Mitspieler
# Gastgeber
var _nummern: Dictionary = {}                     # Frettchen (instance id) -> kurze Nummer
var _naechste: int = 1
var _bekannt: Dictionary = {}                     # Block -> Prüfzahl des zuletzt verschickten Stands
var _haus: Dictionary = {}
var _leute: Dictionary = {}
var _kacheln: Array = []
var _spalte: int = 0
var _teil: int = 0
var _raus: Dictionary = {}                        # Gast -> wartende Stücke der Welt
var _eile: bool = false
var _t_eile: float = 0.0
var _eil_kacheln: Dictionary = {}
# Gast
var _wuensche: Array = []
var _t_wunsch: float = 0.0
var _stuecke: Array = []
var _roh: int = 0
var _wartend: Array = []
var _frettchen: Dictionary = {}                   # Nummer -> FerretEntity
var _ziel: Dictionary = {}                        # Nummer -> Vector2
var _zuege: Dictionary = {}                       # Zug -> [vorher, nachher, Zeit]
var _takt_alt: Dictionary = {}                    # letzter Takt, während die Welt noch lädt

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	gc = get_parent()
	GameState.an_team = _an_team
	GameState.state_changed.connect(func(s: GameState.State):
		if s == GameState.State.MAIN_MENU and stand in ["drin", "laedt"]: verlassen())

func aktiv() -> bool: return stand != "aus"
func mein_name_oder() -> String: return mein_name if mein_name != "" else "Ein Freund"

# ── Verbinden ───────────────────────────────────────────────────────────────

## "192.168.1.5", "pc:8070", "name.ts.net" oder eine ganze Adresse mit ws:// bzw. wss://
static func adresse_bauen(t: String) -> String:
	t = t.strip_edges().replace(" ", "")
	if t == "" or t.length() > 200: return ""
	if t.begins_with("ws://") or t.begins_with("wss://"): return t
	if t.begins_with("http://"): return "ws://" + t.trim_prefix("http://")
	if t.begins_with("https://"): return "wss://" + t.trim_prefix("https://")
	if t.contains(":") or t.contains("/"): return "ws://" + t
	if t.is_valid_ip_address() or not t.contains(".") or t.ends_with(".local"): return "ws://%s:%d" % [t, Vermittler.PORT]
	return "wss://%s/raum" % t

## adresse "" = der Vermittler läuft in diesem Spiel. im_netz: auch Geräte im Heimnetz dürfen sich verbinden.
func eroeffnen(name_: String, adresse: String = "", im_netz: bool = false, port: int = Vermittler.PORT) -> bool:
	verlassen()
	if adresse == "":
		if OS.has_feature("web"): return false
		vermittler = Vermittler.new(); vermittler.name = "Vermittler"; vermittler.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(vermittler)
		if not vermittler.starten(port, "*" if im_netz else "127.0.0.1"):
			vermittler.queue_free(); vermittler = null; return false
		adresse = "ws://127.0.0.1:%d" % port
	mein_name = Vermittler.name_saeubern(name_)
	return _verbinden("gastgeber", adresse_bauen(adresse))

func beitreten(name_: String, adresse: String, raum: String) -> bool:
	verlassen()
	code = Vermittler.code_saeubern(raum); mein_name = Vermittler.name_saeubern(name_)
	if code == "": return false
	if schluessel == "": schluessel = _schluessel_laden()
	return _verbinden("gast", adresse_bauen(adresse))

func _verbinden(als: String, url: String) -> bool:
	if url == "": return false
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 4 * 1024 * 1024; _ws.outbound_buffer_size = 4 * 1024 * 1024; _ws.max_queued_packets = 4096
	if _ws.connect_to_url(url) != OK: _ws = null; _aufraeumen(); return false
	rolle = als; war_gast = als == "gast"; stand = "verbindet"; _seit = Time.get_ticks_msec(); geaendert.emit()
	return true

func verlassen(grund: String = "") -> void:
	if _ws != null: _ws.close(1000); _ws.poll(); _ws = null
	var war: bool = stand != "aus"
	_aufraeumen()
	if war: geaendert.emit(); beendet.emit(grund)

func _aufraeumen() -> void:
	if rolle == "gastgeber": alle_merken()
	if vermittler != null: vermittler.beenden(); vermittler.queue_free(); vermittler = null
	if GameState.gast: _sperren(false)
	ColonySys.wach = {}                                          # ohne Raum ruhen die Kolonien der Freunde
	rolle = ""; stand = "aus"; code = ""; nr = 0; _faerben(-1)
	for f in _figuren.values(): (f as Node).queue_free()
	for d in [_figuren, spieler, _nummern, _bekannt, _haus, _leute, _raus, _frettchen, _ziel, _zuege, _takt_alt]: (d as Dictionary).clear()
	_wuensche = []; _eile = false; _eil_kacheln = {}; _daneben = {}; _schritt = 0; _t_abgleich = 0.0; _runde_gut = true; abgleich = ""; abweichungen = 0; _t_laden = 0; _baut_auf = false
	_stuecke = []; _wartend = []; _kacheln = []; _spalte = 0; _naechste = 1; _roh = 0

func entfernen(gast: int) -> void:
	if rolle == "gastgeber" and spieler.has(gast): spieler[gast]["baut"] = false; _merken(gast)      # wer hinausgeworfen wurde, muss wieder fragen
	if rolle == "gastgeber" and _ws != null: _ws.send_text(JSON.stringify({"t": "raus", "nr": gast}))

func _process(dt: float) -> void:
	if _ws == null: return
	_ws.poll()
	match _ws.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			if Time.get_ticks_msec() - _seit > 10000: verlassen("Keine Verbindung. Stimmt die Adresse?")
			return
		WebSocketPeer.STATE_CLOSED:
			var c: int = _ws.get_close_code(); var g: String = _ws.get_close_reason()
			verlassen(g if c >= 4000 and g != "" else ("Die Verbindung ist abgebrochen." if stand in ["drin", "laedt"] else "Keine Verbindung. Stimmt die Adresse?"))
			return
		WebSocketPeer.STATE_CLOSING: return
	if stand == "verbindet" and _seit > 0:
		_seit = 0
		var an: Dictionary = {"v": Vermittler.FASSUNG, "rolle": rolle}
		if rolle == "gast": an["raum"] = code; an["name"] = mein_name
		_ws.send_text(JSON.stringify(an))
	while _ws != null and _ws.get_available_packet_count() > 0:
		var b: PackedByteArray = _ws.get_packet()
		if _ws.was_string_packet(): _text(b)
		elif rolle == "gastgeber": _vom_gast(b)
		else: _vom_gastgeber(b)
	if _ws == null: return
	if rolle == "gastgeber" and stand == "drin": _gastgeber(dt)
	elif rolle == "gast": _gast(dt)

func _text(b: PackedByteArray) -> void:
	var d: Dictionary = Vermittler._json(b)
	var n: int = int(d["nr"]) if d.get("nr") is float else 0
	match d.get("t"):
		"raum":
			if rolle != "gastgeber": return
			code = Vermittler.code_saeubern(str(d.get("code", ""))); stand = "drin"
			spieler = {0: _neuer_spieler(mein_name)}; spieler[0]["baut"] = true; _faerben(0)
			if _anfrage == null: _anfrage = NetzAnfrage.new(self); gc.get_node("GameUI/UIRoot").add_child(_anfrage)
		"drin":
			if rolle != "gast": return
			nr = n; stand = "laedt"
			var an := PackedByteArray([P_ANMELDEN]); an.append_array(schluessel.hex_decode()); an.append(wunsch); an.append_array(version.left(16).to_ascii_buffer()); _ws.send(an)
		"kommt":
			if rolle != "gastgeber" or n < 1 or n > Vermittler.MAX_GAESTE: return
			spieler[n] = _neuer_spieler(Vermittler.name_saeubern(str(d.get("name", ""))))
			spieler[n]["farbe"] = _freie_farbe(n, 1)                      # die Welt bekommt er, sobald er sich angemeldet hat (_anmelden)
		"geht":
			if rolle != "gastgeber" or not spieler.has(n): return
			if not spieler[n].has("raus_um"): GameState.notify("%s ist gegangen." % spieler[n]["name"])
			_merken(n); spieler.erase(n); _raus.erase(n); _figur_weg(n)
	geaendert.emit()

## Das eigene Frettchen trägt die Farbe, in der es auch die anderen sehen. -1 = nicht im Raum, normales Aussehen
func _faerben(n: int) -> void:
	if FerretLook.spieler_nr == n: return
	FerretLook.spieler_nr = n
	PlayerAccessories.equipment_changed.emit()          # Figur und Vorschaubild ziehen sich neu an

static func _neuer_spieler(n: String) -> Dictionary:
	return {"name": n, "pos": Vector3.ZERO, "yaw": 0.0, "sichtbar": false, "haus": DRAUSSEN, "bereit": false, "guthaben": WUNSCH_TEMPO * 3.0,
		"farbe": 0, "baut": false, "bittet": false, "eigen": false, "team": 0, "wer": "", "seit": Time.get_ticks_msec(), "zuletzt": Time.get_ticks_msec(), "gebeten": 0, "platz": Vector3.INF, "welt": false, "tut": "", "tut_seit": 0, "zug": -1}

# ── Anmelden, Rechte, Wiederkommen (Gastgeber) ──────────────────────────────

## Zufallszahl dieses Geräts, ohne Namen oder Angaben zum Gerät. Liegt neben Name und Adresse (NetzPanel.DATEI).
static func _schluessel_laden() -> String:
	var c := ConfigFile.new(); c.load(NetzPanel.DATEI)
	var k: String = str(c.get_value("netz", "schluessel", ""))
	if k.length() != SCHLUESSEL * 2 or not k.is_valid_hex_number():
		k = Crypto.new().generate_random_bytes(SCHLUESSEL).hex_encode(); c.set_value("netz", "schluessel", k); c.save(NetzPanel.DATEI)
	return k

func _freie_farbe(fuer: int, wunsch: int) -> int:
	var weg: Array = []
	for n in spieler:
		if n != fuer: weg.append(int(spieler[n]["farbe"]))
	if wunsch > 0 and wunsch < FerretLook.SPIELER.size() and not weg.has(wunsch): return wunsch
	for i in range(1, FerretLook.SPIELER.size()):
		if not weg.has(i): return i
	return 1

# ── Spielversion ────────────────────────────────────────────────────────────

static func version_saeubern(b: PackedByteArray) -> String:
	var aus: String = ""
	for z in b.slice(0, 16):
		if (z >= 48 and z <= 57) or z == 46: aus += char(z)
	return aus

## Ist a älter als b? Verglichen wird Zahl für Zahl, 16.9 ist älter als 16.10.
static func aelter(a: String, b: String) -> bool:
	var x: PackedStringArray = a.split("."); var y: PackedStringArray = b.split(".")
	for i in maxi(x.size(), y.size()):
		var p: int = int(x[i]) if i < x.size() else 0; var q: int = int(y[i]) if i < y.size() else 0
		if p != q: return p < q
	return false

## Was der Gast liest, wenn die Versionen nicht passen. dort = Version des Gastgebers, "" = er schickt noch keine
func versions_text(dort: String) -> String:
	if dort == version: return "Ihr braucht beide dieselbe Spielversion."
	if dort == "": return "Dein Freund hat eine ältere Spielversion als du (%s). Dort muss das Spiel aktualisiert werden." % version
	if aelter(version, dort): return "Dein Spiel ist zu alt: Du hast Version %s, dein Freund %s. Bitte aktualisiere dein Spiel." % [version, dort]
	return "Dein Freund hat noch Version %s, du hast %s. Dort muss das Spiel aktualisiert werden." % [dort, version]

## Gastgeber: Dieser Gast kommt nicht herein. Er bekommt statt der Welt nur unsere Version und verabschiedet sich, sonst nach 3 s wir ihn.
func _falsche_version(n: int, seine: String) -> void:
	var s: Dictionary = spieler[n]
	if s.has("raus_um"): return
	s["raus_um"] = Time.get_ticks_msec() + 3000
	var b: PackedByteArray = packen(P_WELT, {"fassung": STAND, "version": version})
	var kopf := PackedByteArray(); kopf.resize(9); kopf[0] = P_WELT; kopf.encode_u16(1, 0); kopf.encode_u16(3, 1); kopf.encode_u32(5, b.decode_u32(1))
	kopf.append_array(b.slice(5)); _schicken(n, kopf)
	var wer: String = "bei dir" if seine != "" and aelter(version, seine) else "bei %s" % s["name"]
	GameState.notify("%s kann nicht beitreten: andere Spielversion (%s, du hast %s). Aktualisiert das Spiel %s." % [s["name"], seine if seine != "" else "älter", version, wer], UITheme.C_DANGER)

func _anmelden(n: int, key: PackedByteArray, will: int) -> void:
	var s: Dictionary = spieler[n]; var bittet: bool = will != ZUSEHEN
	if s["welt"]: return
	s["welt"] = true
	var wer: String = key.hex_encode().sha256_text()             # im Spielstand steht nur die Prüfsumme
	for m in spieler.keys():
		if m == n or spieler[m]["wer"] != wer: continue
		if Time.get_ticks_msec() - int(spieler[m]["zuletzt"]) < STUMM: wer = ""; break      # zweites Spiel auf demselben Gerät: gilt als neuer Gast
		s["platz"] = spieler[m]["platz"]; _merken(m); spieler[m]["wer"] = ""                # seine alte Verbindung hängt noch
		spieler[m]["farbe"] = s["farbe"]; _figur_weg(m)                                    # und gibt die Farbe frei
		_ws.send_text(JSON.stringify({"t": "raus", "nr": m}))
	s["wer"] = wer
	var alt: Dictionary = bekannte.get(wer, {}) if wer != "" else {}
	s["team"] = int(alt.get("team", 0))
	if will == ZUSAMMEN and ColonySys.team_ids(s["team"]).is_empty(): s["team"] = 0      # hatte noch nichts gegründet und will jetzt doch zusammen spielen
	if alt.is_empty(): s["bittet"] = bittet
	else:
		s["baut"] = alt["baut"]; s["bittet"] = bittet and (not alt["baut"] or (will == EIGENE and s["team"] == 0)); s["platz"] = Vector3(alt["x"], 0.0, alt["z"]) if alt.has("x") else Vector3.INF
	s["eigen"] = s["bittet"] and will == EIGENE and s["team"] == 0
	s["farbe"] = _freie_farbe(n, int(alt.get("farbe", s["farbe"]))); _figur_weg(n)
	_welt_schicken(n)
	GameState.notify(("%s ist wieder da." if not alt.is_empty() else "%s ist dabei.") % s["name"])
	if s["bittet"]: _bitte_melden(n)
	geaendert.emit()

func _bitte_melden(n: int) -> void:
	spieler[n]["gebeten"] = Time.get_ticks_msec()
	if gc.get("_fp_mode"): GameState.notify("%s möchte %s. Antworten kannst du in der Kolonie-Ansicht." % [spieler[n]["name"], "eine eigene Kolonie gründen" if spieler[n]["eigen"] else "mitspielen"])

## Antwort des Gastgebers, auch später jederzeit umschaltbar
func erlauben(n: int, an: bool) -> void:
	if rolle != "gastgeber" or n == 0 or not spieler.has(n): return
	var s: Dictionary = spieler[n]
	var eigen: bool = s["bittet"] and s["eigen"]
	if s["bittet"] and not an:
		_schicken(n, packen(P_ANTWORT, {"fertig": [], "texte": [["Der Gastgeber möchte gerade keine weitere Kolonie." if eigen else "Der Gastgeber möchte, dass du erst einmal zuschaust.", Color(0.85, 0.55, 0.15)]]}))
	if eigen and an and s["team"] == 0: s["team"] = _freies_team()
	s["baut"] = an or (eigen and s["baut"]); s["bittet"] = false; s["eigen"] = false; _merken(n); geaendert.emit()

func _freies_team() -> int:
	var t: int = 0
	for e in bekannte.values() + spieler.values() + ColonySys.colonies.values(): t = maxi(t, int((e as Dictionary).get("team", 0)))
	return t + 1

## Meldung aus der Kolonie eines Freundes (GameState.notify): nur an ihn
func _an_team(t: int, text: String, farbe: Color) -> void:
	if rolle != "gastgeber" or _ws == null: return
	for n in spieler:
		if n != 0 and spieler[n]["team"] == t and spieler[n]["bereit"]: _schicken(n, packen(P_ANTWORT, {"fertig": [], "texte": [[text, farbe]]}))

func _wache_stellen() -> void:
	var wach: Dictionary = {}
	for n in spieler:
		if spieler[n]["team"] > 0 and spieler[n]["bereit"] and spieler[n]["baut"]: wach[spieler[n]["team"]] = true
	ColonySys.wach = wach

func _merken(n: int) -> void:
	var s: Dictionary = spieler.get(n, {})
	if n == 0 or s.is_empty() or s["wer"] == "": return
	var e: Dictionary = {"name": s["name"], "baut": s["baut"], "farbe": s["farbe"], "team": s["team"]}
	if (s["platz"] as Vector3).is_finite(): e["x"] = snappedf(s["platz"].x, 0.1); e["z"] = snappedf(s["platz"].z, 0.1)
	bekannte.erase(s["wer"]); bekannte[s["wer"]] = e                # zuletzt gesehen steht hinten
	while bekannte.size() > MAX_BEKANNTE:
		var ohne: Array = bekannte.keys().filter(func(k): return int(bekannte[k].get("team", 0)) == 0)      # wer eine Kolonie hat, wird zuletzt vergessen
		bekannte.erase(ohne[0] if not ohne.is_empty() else bekannte.keys()[0])

func alle_merken() -> void:
	for n in spieler: _merken(n)

## Für den Spielstand (SaveSystem)
func serialize() -> Dictionary:
	if rolle == "gastgeber": alle_merken()
	return bekannte.duplicate(true)

func deserialize(d: Variant) -> void:
	bekannte = {}
	if not d is Dictionary: return
	for k in d:
		var e: Variant = d[k]
		if not k is String or (k as String).length() != 64 or not e is Dictionary or not e.get("baut") is bool or bekannte.size() >= MAX_BEKANNTE: continue
		var neu: Dictionary = {"name": Vermittler.name_saeubern(str(e.get("name", ""))), "baut": e["baut"], "farbe": clampi(int(e.get("farbe", 1)), 1, FerretLook.SPIELER.size() - 1), "team": maxi(0, int(e.get("team", 0)))}
		if (e.get("x") is float or e.get("x") is int) and (e.get("z") is float or e.get("z") is int) and is_finite(e["x"]) and is_finite(e["z"]): neu["x"] = float(e["x"]); neu["z"] = float(e["z"])
		bekannte[k] = neu

# ── Packen ──────────────────────────────────────────────────────────────────

static func packen(art: int, d: Variant) -> PackedByteArray:
	var roh: PackedByteArray = var_to_bytes(d)
	var aus := PackedByteArray(); aus.resize(5); aus[0] = art; aus.encode_u32(1, roh.size())
	aus.append_array(roh.compress(FileAccess.COMPRESSION_ZSTD))
	return aus

## Ohne Objekte. {} wenn etwas nicht stimmt. grenze = größte erlaubte Größe ausgepackt.
static func auspacken(roh: int, b: PackedByteArray, grenze: int) -> Dictionary:
	if roh < 4 or roh > grenze or b.is_empty(): return {}
	var d: PackedByteArray = b.decompress(roh, FileAccess.COMPRESSION_ZSTD)
	if d.size() != roh: return {}
	var v: Variant = bytes_to_var(d)
	return v if v is Dictionary else {}

func _schicken(an: int, b: PackedByteArray) -> void:
	var mit := PackedByteArray([an]); mit.append_array(b)
	_ws.send(mit)

## Größer als eine Nachricht: in Stücke teilen, der Vermittler nimmt höchstens 64 KB
func _alle(b: PackedByteArray) -> void:
	if b.size() <= STUECK * 2: _schicken(0, b); return
	push_warning("Mehrspieler: Nachricht zu groß (%d KB), übersprungen" % (b.size() / 1024))

# ── Gastgeber ───────────────────────────────────────────────────────────────

func _vom_gast(b: PackedByteArray) -> void:
	if b.size() < 2 or not spieler.has(int(b[0])) or b[0] == 0: return
	var s: Dictionary = spieler[int(b[0])]
	s["zuletzt"] = Time.get_ticks_msec()
	if s.has("raus_um"): return
	if b[1] == P_ANMELDEN and b.size() >= SCHLUESSEL + 3 and b.size() <= SCHLUESSEL + 19 and not s["welt"]:
		var seine: String = version_saeubern(b.slice(SCHLUESSEL + 3))
		if seine != version: _falsche_version(int(b[0]), seine); return
	if b[1] == P_FEHLT: _ausbessern(int(b[0]), b.slice(2)); return
	if b[1] == P_ANMELDEN and b.size() >= SCHLUESSEL + 3 and b.size() <= SCHLUESSEL + 19: _anmelden(int(b[0]), b.slice(2, 2 + SCHLUESSEL), clampi(b[2 + SCHLUESSEL], 0, 2)); return
	if b[1] == P_BITTE and b.size() == 3:
		var eigen: bool = b[2] == EIGENE
		if s["welt"] and (s["team"] == 0 if eigen else not s["baut"]) and not s["bittet"] and Time.get_ticks_msec() - int(s["gebeten"]) > 10000: s["bittet"] = true; s["eigen"] = eigen; _bitte_melden(int(b[0])); geaendert.emit()
		return
	if b[1] == P_BEREIT and b.size() == 2: s["bereit"] = true; geaendert.emit(); return
	if b[1] == P_WUNSCH: _wunsch_pruefen(int(b[0]), b.slice(2)); return
	if b[1] != P_POS or b.size() != POS_BYTES + 1: return
	var p := Vector3(b.decode_float(2), b.decode_float(6), b.decode_float(10)); var y: float = b.decode_float(14)
	if not p.is_finite() or not is_finite(y): return
	var r: WorldRenderer3D = gc.get("renderer")
	var rand := Vector3(r.world_w * WorldRenderer3D.TILE_SIZE, 100.0, r.world_h * WorldRenderer3D.TILE_SIZE)
	var haus := Vector2i(b.decode_s16(19), b.decode_s16(21))
	if haus != DRAUSSEN and not haus_da(haus): return
	var tut: String = arbeit_name(b[23]); s["zug"] = b.decode_s32(24)
	if tut != s["tut"]: s["tut"] = tut; s["tut_seit"] = Time.get_ticks_msec()
	s["haus"] = haus
	s["pos"] = p.clamp(Vector3(0.0, -20.0, 0.0), rand) if haus == DRAUSSEN else p.clamp(Vector3(-40, -10, -40), Vector3(40, 20, 40)); s["yaw"] = wrapf(y, -PI, PI); s["sichtbar"] = b[18] == 1
	if haus == DRAUSSEN and s["sichtbar"] and s["bereit"]: s["platz"] = s["pos"]

## Arbeit als Zahl für unterwegs, 0 = keine
static var _arbeiten: Array = []
static func arbeit_zahl(w: String) -> int:
	if _arbeiten.is_empty(): _arbeiten = WorkGame.SPIELE.keys(); _arbeiten.sort()
	return _arbeiten.find(w) + 1
static func arbeit_name(z: int) -> String:
	arbeit_zahl("")
	return str(_arbeiten[z - 1]) if z >= 1 and z <= _arbeiten.size() else ""

## Arbeitet noch jemand am selben Ort? Dann gibt es für beide etwas mehr (WorkRewards.ZUSAMMEN).
func zusammen(n: int) -> bool:
	if not spieler.has(n): return false
	var s: Dictionary = spieler[n]
	return spieler.keys().any(func(m): return m != n and spieler[m]["tut"] != "" and spieler[m]["haus"] == s["haus"] and (s["haus"] != DRAUSSEN or (spieler[m]["pos"] as Vector3).distance_to(s["pos"]) < ARBEIT_WEIT))

## War der Gast wirklich lange genug mit dieser Arbeit an diesem Ort? Jede Runde zählt nur einmal.
func _hat_gearbeitet(gast: int, w: Array) -> bool:
	var s: Dictionary = spieler[gast]; var ort := Vector2i(w[0], w[1])
	if s["tut"] == "" or s["tut"] != w[2] or Time.get_ticks_msec() - int(s["tut_seit"]) < ARBEIT_MIN: return false
	if s["haus"] != DRAUSSEN:
		if s["haus"] != ort: return false
	else:
		var z: Vector3 = (gc.get("renderer") as WorldRenderer3D).tile_to_world3d(ort.x, ort.y) if Rect2i(0, 0, (gc.get("world_gen") as WorldGenerator).w, (gc.get("world_gen") as WorldGenerator).h).has_point(ort) else Vector3.INF
		if not z.is_finite() or Vector2(z.x, z.z).distance_to(Vector2(s["pos"].x, s["pos"].z)) > ARBEIT_WEIT: return false
	s["tut_seit"] = Time.get_ticks_msec()
	return true

func nummer_von(f: FerretEntity) -> int:
	var n: Variant = _frettchen.find_key(f)
	return n if n is int else -1
func frettchen_nummer(n: int) -> FerretEntity:
	for f in PopMgr.ferrets:
		if _nummern.get((f as FerretEntity).get_instance_id(), -1) == n: return f
	return null

func haus_da(k: Vector2i) -> bool:
	var world: Array = gc.get("world")
	return k.x >= 0 and k.y >= 0 and k.x < world.size() and k.y < (world[k.x] as Array).size() and world[k.x][k.y].get("building") != null

## Wünsche eines Gastes: [Kolonie, [[Art, Angabe, ...], ...]]. Was nicht genau passt, wird verworfen, ohne etwas zu verändern.
func _wunsch_pruefen(gast: int, b: PackedByteArray) -> void:
	var s: Dictionary = spieler[gast]
	if not s["bereit"] or b.size() < 8 or b.size() > MAX_WUNSCH or gc.get("world_gen") == null: return
	var v: Variant = bytes_to_var(b)
	if not v is Array or (v as Array).size() != 2 or not v[0] is int or not v[1] is Array: return
	var fertig: Array = []; var meldungen: Array = []; var arbeit: Variant = null
	for w in v[1]:
		if float(s["guthaben"]) < 1.0: break
		s["guthaben"] -= 1.0
		if not w is Array or (w as Array).is_empty(): continue
		if not s["baut"]: meldungen = [["Du schaust gerade nur zu.", Color(0.85, 0.55, 0.15)]]; break
		if w[0] is String and w[0] == "gruenden":
			if Auftraege.gueltig(w[0], (w as Array).slice(1)) and _gruenden(gast, w[1], w[2], meldungen): fertig.append(w[0])
			continue
		if ColonySys.team_von(v[0]) != s["team"]: continue                    # jeder nur in seiner Kolonie
		if w[0] is String and w[0] == "arbeit":
			arbeit = {}
			if not Auftraege.gueltig(w[0], (w as Array).slice(1)) or not _hat_gearbeitet(gast, (w as Array).slice(1)): continue
			var zu_zweit: bool = zusammen(gast)
			Auftraege.wer = s["name"]; WorkRewards.gemeinsam = WorkRewards.ZUSAMMEN if zu_zweit else 1.0
			if Auftraege.da.fuer(v[0], w[0], (w as Array).slice(1), meldungen): fertig.append(w[0]); arbeit = Auftraege.ergebnis.merged({"gemeinsam": zu_zweit})
			WorkRewards.gemeinsam = 1.0
			continue
		if Auftraege.da.fuer(v[0], w[0], (w as Array).slice(1), meldungen): fertig.append(w[0])
	if not fertig.is_empty(): GameState.hud_update_requested.emit()
	if fertig.is_empty() and meldungen.is_empty() and arbeit == null: return
	var a: Dictionary = {"fertig": fertig, "texte": meldungen}
	if arbeit != null: a["arbeit"] = arbeit
	_schicken(gast, packen(P_ANTWORT, a))

func _gruenden(gast: int, x: int, y: int, meldungen: Array) -> bool:
	var s: Dictionary = spieler[gast]
	if s["team"] == 0 or not ColonySys.team_ids(s["team"]).is_empty(): return false
	var warum: String = gc.call("platz_gruenden", x, y)
	if warum == "" and int(gc.call("gruenden_fuer", s["team"], ("Dorf von " + str(s["name"])).left(Auftraege.MAX_TEXT), x, y)) >= 0:
		_wache_stellen(); eilig(Vector2i(x, y)); _merken(gast)
		meldungen.append(["🏛️ Deine Kolonie ist gegründet! Fünf Frettchen sind schon eingezogen.", Color(0.45, 0.85, 0.5)])
		GameState.notify("🏛️ %s hat eine eigene Kolonie gegründet!" % s["name"], Color(0.45, 0.85, 0.5))
		return true
	meldungen.append([warum if warum != "" else "Hier geht es leider nicht.", Color(0.85, 0.55, 0.15)])
	return false

## Nach einem Auftrag: das Ergebnis soll nicht erst mit der nächsten Runde bei den Gästen ankommen
func eilig(kachel: Vector2i) -> void:
	if rolle != "gastgeber" or spieler.size() < 2: return
	_eile = true
	if kachel.x >= 0: _eil_kacheln[kachel] = true

func _eiliges_schicken() -> void:
	var d: Dictionary = {}; var world: Array = gc.get("world"); var l: Array = []
	_bloecke_pruefen(d); _haeuser_pruefen(d)
	for k in _eil_kacheln:
		for x in range(maxi(0, k.x - 1), mini(world.size(), k.x + 2)):      # Sprengen und Aufschütten verändern auch die Nachbarn
			for y in range(maxi(0, k.y - 1), mini((world[x] as Array).size(), k.y + 2)):
				if _kacheln.size() != world.size() or _kacheln[x] == null: continue
				var t: Dictionary = _kachel(world[x][y]); var h: int = t.hash()
				if (_kacheln[x] as PackedInt64Array)[y] != h: _kacheln[x][y] = h; l.append([x, y, t])
	if not l.is_empty(): d["kacheln"] = l
	_eil_kacheln = {}; _eile = false
	if not d.is_empty(): _in_teilen(d)

func _gastgeber(dt: float) -> void:
	if gc.get("world_gen") == null: return
	spieler[0].merge(_ich(), true); _wache_stellen()
	for n in spieler.keys():
		if spieler[n].has("raus_um") and Time.get_ticks_msec() > int(spieler[n]["raus_um"]): spieler[n]["raus_um"] = Time.get_ticks_msec() + 3000; _ws.send_text(JSON.stringify({"t": "raus", "nr": n}))
	for n in spieler.keys():                                     # alte Spielfassung, die sich nicht anmeldet: Mit der Welt merkt sie selbst, dass es nicht passt
		if n != 0 and not spieler[n]["welt"] and Time.get_ticks_msec() - int(spieler[n]["seit"]) > 5000: spieler[n]["welt"] = true; _welt_schicken(n)
	for n in spieler: spieler[n]["guthaben"] = minf(WUNSCH_TEMPO * 3.0, float(spieler[n]["guthaben"]) + WUNSCH_TEMPO * dt)
	for g in _raus.keys():                                       # die Welt nach und nach, damit die Leitung frei bleibt
		while not (_raus[g] as Array).is_empty() and _ws.get_current_outbound_buffered_amount() < 400000: _schicken(g, (_raus[g] as Array).pop_front())
		if (_raus[g] as Array).is_empty(): _raus.erase(g)
	_figuren_zeigen(dt)
	_t_takt += dt; _t_neu += dt
	if spieler.size() < 2:                                       # allein: nur ein Lebenszeichen für den Vermittler
		if _t_neu > 5.0: _t_neu = 0.0; _schicken(0, PackedByteArray([0]))
		return
	if _t_takt >= TAKT: _t_takt = fmod(_t_takt, TAKT); _alle(packen(P_TAKT, _takt_bauen()))
	_t_eile += dt
	if _eile and _t_eile >= 0.2: _t_eile = 0.0; _eiliges_schicken()
	if _t_neu >= 0.25:                                           # in vier Häppchen, sonst ruckelt eine große Welt einmal je Sekunde
		_t_neu = 0.0; _teil = (_teil + 1) % 4
		var d: Dictionary = _aenderungen(false, _teil)
		if not d.is_empty(): _in_teilen(d)
	_t_abgleich += dt
	if _t_abgleich >= runde / SCHRITTE: _t_abgleich = 0.0; _abgleich_schicken(_schritt); _schritt = (_schritt + 1) % SCHRITTE

# ── Weltenabgleich ──────────────────────────────────────────────────────────
# Gastgeber und Gast rechnen aus ihrer eigenen Welt dieselben Prüfsummen. Was abweicht, fordert der Gast einzeln an (P_FEHLT). Hilft das zweimal
# hintereinander nicht, lädt er die ganze Welt neu, und wenn auch das nichts ändert, lässt er diesen Teil in Ruhe.

## Reihenfolge und Zahlenart egal: Nach dem Übertragen und Laden sieht dasselbe manchmal anders aus
static func summe(v: Variant) -> int:
	match typeof(v):
		TYPE_DICTIONARY:
			var s: int = 17
			for k in v:
				if v[k] is bool and not v[k]: continue                 # nein und nicht angegeben ist dasselbe
				s = (s + hash([str(k), summe(v[k])])) & 0xffffffff
			return s
		TYPE_ARRAY: return hash((v as Array).map(summe))
		TYPE_INT, TYPE_FLOAT: return hash(roundi(float(v) * 100.0))
		TYPE_BOOL: return hash(int(v) * 100)
	return hash(v)

## Dasselbe für eine Spalte der Karte, ohne Umwege: Davon gibt es tausende Kacheln
func _spalten_summe(spalte: Array) -> int:
	var l: Array = []
	for t in spalte:
		var k: Dictionary = _kachel(t); var rn: Variant = k["resource_node"]; var weg: Variant = k["path"]
		l.append_array([k["biome"], roundi(float(k["height"]) * 100.0), k["ruin"], roundi(float(k["water_level"]) * 100.0), k["is_water_source"], str(weg.get("type", "")) if weg is Dictionary else "",
			str(rn.get("type", "")) if rn is Dictionary else "", roundi(float(rn["amount"]) * 10.0) if rn is Dictionary else 0, bool(rn.get("depleted", false)) if rn is Dictionary else false])
	return hash(l)

func _summen(schritt: int) -> Dictionary:
	var aus: Dictionary = {}
	match schritt:
		0:
			var b: Dictionary = _bloecke(); (b["kolonien"] as Dictionary).erase("active_id"); (b["laune"] as Dictionary).erase("alle")      # jeder sieht seine eigene Kolonie an
			for k in b: aus[k] = summe(b[k])
		1:
			for e in BuildingSys.buildings: aus[(e as BuildingEntity).tile_x * 1000 + (e as BuildingEntity).tile_y] = summe(_haus_daten(e))
		2:
			for e in PopMgr.ferrets if not GameState.gast else _frettchen.values():
				var d: Dictionary = _wer(e); d.erase("health"); aus[_nummer(e) if not GameState.gast else _frettchen.find_key(e)] = summe(d)      # Gesundheit kommt mit dem Takt
		_:
			var world: Array = gc.get("world")
			for x in range(schritt - 3, world.size(), SCHRITTE - 3): aus[x] = _spalten_summe(world[x])
	return aus

func _abgleich_schicken(schritt: int) -> void:
	var neu: Dictionary = {}                                     # erst alles Neue hinaus, dann die Prüfsummen dazu: So reden beide vom selben Stand
	match schritt:
		0: _bloecke_pruefen(neu)
		1: _haeuser_pruefen(neu)
		2: _leute_pruefen(neu)
		_: _spalten_pruefen(neu, range(schritt - 3, (gc.get("world") as Array).size(), SCHRITTE - 3))
	if not neu.is_empty(): _in_teilen(neu)
	_alle(packen(P_ABGLEICH, {"schritt": schritt, "summen": _summen(schritt)}))

func _vergleichen(d: Dictionary) -> void:
	if not d.get("schritt") is int or not d.get("summen") is Dictionary or d["schritt"] < 0 or d["schritt"] >= SCHRITTE: return
	var schritt: int = d["schritt"]; var hier: Dictionary = _summen(schritt); var dort: Dictionary = d["summen"]; var anders: Array = []
	for k in dort:
		if hier.get(k) != dort[k]: anders.append(k)
	for k in hier:
		if not dort.has(k): anders.append(k)
	var vorher: String = abgleich
	if anders.is_empty(): _daneben.erase(schritt)
	else:
		_runde_gut = false; abweichungen += 1; _daneben[schritt] = int(_daneben.get(schritt, 0)) + 1
		var mal: int = _daneben[schritt]
		if mal <= 4: print("Weltenabgleich: Schritt %d weicht ab (%d. Mal): %s" % [schritt, mal, str(anders.slice(0, 12))])
		if mal <= 2 or mal == 4: _anfordern(schritt, anders); abgleich = "ausgebessert"
		elif mal == 3 and (_t_laden == 0 or Time.get_ticks_msec() - _t_laden > 120000): _neu_laden(); return
	if schritt == SCHRITTE - 1:
		if _runde_gut: abgleich = "gleich"
		_runde_gut = true
	if abgleich != vorher: geaendert.emit()

func _anfordern(schritt: int, was: Array) -> void:
	var b := PackedByteArray([P_FEHLT]); b.append_array(var_to_bytes([schritt, was.slice(0, 400)])); _ws.send(b)

## Letztes Mittel: noch einmal beitreten, ohne die Verbindung zu trennen
func _neu_laden() -> void:
	if bool(gc.get("_fp_mode")): gc.call("_toggle_fp_mode")
	GameState.notify("Deine Welt passte nicht mehr zu der deines Freundes und wird neu geladen.")
	_baut_auf = false; stand = "laedt"; _t_laden = Time.get_ticks_msec(); _stuecke = []; _wartend = []; _takt_alt = {}; _frettchen = {}; _ziel = {}; _zuege = {}; _wuensche = []
	abgleich = "neu geladen"; geaendert.emit()
	_ws.send(PackedByteArray([P_FEHLT]))

## Gastgeber: Ein Gast braucht Teile noch einmal. Ohne Angaben die ganze Welt.
func _ausbessern(gast: int, b: PackedByteArray) -> void:
	var s: Dictionary = spieler[gast]
	if not s["bereit"] or b.size() > MAX_FEHLT: return
	if b.is_empty():
		if Time.get_ticks_msec() - int(s.get("neu_um", -60000)) < 30000 or _raus.has(gast): return
		s["neu_um"] = Time.get_ticks_msec(); _welt_schicken(gast); return
	if float(s["guthaben"]) < 5.0 or b.size() < 8: return
	s["guthaben"] -= 5.0
	var v: Variant = bytes_to_var(b)
	if not v is Array or (v as Array).size() != 2 or not v[0] is int or not v[1] is Array or (v[1] as Array).size() > 400: return
	var d: Dictionary = {}; var liste: Dictionary = {}; var neu: Dictionary = {}
	match v[0]:                                                  # was sich gerade geändert hat, bekommen alle, sonst fehlt es den anderen
		0: _bloecke_pruefen(neu)
		1: _haeuser_pruefen(neu)
		2: _leute_pruefen(neu)
		_: _spalten_pruefen(neu, (v[1] as Array).filter(func(x): return x is int and x >= 0 and x < (gc.get("world") as Array).size()))
	if not neu.is_empty(): _in_teilen(neu)
	for k in v[1]:
		if k is int or k is String: liste[k] = true
	match v[0]:
		0:
			var alle: Dictionary = _bloecke()
			for k in alle:
				if liste.has(k): d[k] = alle[k]
		1:
			var haeuser: Dictionary = {}; var da: Dictionary = {}
			for e in BuildingSys.buildings: da[(e as BuildingEntity).tile_x * 1000 + (e as BuildingEntity).tile_y] = e
			for k in liste:
				if k is int: haeuser[k] = _haus_daten(da[k]) if da.has(k) else {}
			d["haeuser"] = haeuser
		2:
			var leute: Dictionary = {}
			for e in PopMgr.ferrets:
				if liste.has(_nummer(e)): leute[_nummer(e)] = _wer(e)
			d["leute"] = leute
		_:
			var world: Array = gc.get("world"); var kacheln: Array = []
			for x in liste:
				if x is int and x >= 0 and x < world.size() and kacheln.size() < 4000:
					for y in (world[x] as Array).size(): kacheln.append([x, y, _kachel(world[x][y])])
			d["kacheln"] = kacheln
	if not d.is_empty() and not d.values()[0].is_empty(): _in_teilen(d, gast)

## Viele Kacheln oder Gebäude auf einmal: auf mehrere Nachrichten verteilen
func _in_teilen(d: Dictionary, an: int = 0) -> void:
	var b: PackedByteArray = packen(P_NEU, d)
	if b.size() <= STUECK * 2 and b.decode_u32(1) < MAX_TAKT: _schicken(an, b); return
	if d.size() > 1:
		for k in d: _in_teilen({k: d[k]}, an)
		return
	var schluessel: String = d.keys()[0]; var v: Variant = d[schluessel]
	if v is Array and (v as Array).size() > 1:
		@warning_ignore("integer_division")
		var h: int = (v as Array).size() / 2
		_in_teilen({schluessel: (v as Array).slice(0, h)}, an); _in_teilen({schluessel: (v as Array).slice(h)}, an)
	elif v is Dictionary and (v as Dictionary).size() > 1 and schluessel in ["haeuser", "leute"]:
		var a: Dictionary = {}; var c: Dictionary = {}
		for k in v: (a if a.size() <= c.size() else c)[k] = v[k]
		_in_teilen({schluessel: a}, an); _in_teilen({schluessel: c}, an)
	else: _alle(b)

func _ich() -> Dictionary:
	var p: PlayerController = gc.get("player")
	var innen: InteriorManager = gc.get("innen")
	if not p.movement_enabled and not p._external_walk_active and not innen.drinnen: p.auf_den_boden(gc.get("renderer"))      # ältere Spielstände
	var drin: bool = innen.drinnen and innen.raum != null and innen.gebaeude != null
	return {"pos": p.global_position - innen.raum.global_position if drin else p.global_position, "yaw": p.rotation.y,
		"haus": Vector2i(innen.gebaeude.tile_x, innen.gebaeude.tile_y) if drin else DRAUSSEN,
		"sichtbar": bool(gc.get("_player_pos_valid")) and innen.drinnen == drin and RailSys.riding == null,
		"tut": innen.ware if innen.arbeitet() else "", "zug": RailSys.riding.id if RailSys.riding != null else -1}

func _welt_schicken(gast: int) -> void:
	var rest: Dictionary = _aenderungen(true)                    # ab hier zählen nur noch Änderungen nach diesem Stand
	if spieler.keys().any(func(m): return m != 0 and m != gast and spieler[m]["bereit"]): _in_teilen(rest)      # die anderen haben das noch nicht
	_haus.clear()                                                # Bewohner und "arbeitet gerade" stehen in keinem Spielstand, die kommen gleich nach
	var d: Dictionary = SaveSys.build_save_dict("", gc)
	for k in ["player", "player_accessories", "achievements", "timestamp", "slot", "mitspieler"]: d.erase(k)      # gehört dem Gastgeber allein
	var nummern: Array = []
	for f in PopMgr.ferrets: nummern.append(_nummer(f))
	d["nummern"] = nummern; d["fassung"] = STAND; d["version"] = version
	if (spieler[gast]["platz"] as Vector3).is_finite(): d["platz"] = spieler[gast]["platz"]
	var b: PackedByteArray = packen(P_WELT, d)
	var roh: int = b.decode_u32(1); b = b.slice(5)
	var n: int = ceili(float(b.size()) / STUECK); var l: Array = []
	for i in n:
		var kopf := PackedByteArray(); kopf.resize(9); kopf[0] = P_WELT; kopf.encode_u16(1, i); kopf.encode_u16(3, n); kopf.encode_u32(5, roh)
		kopf.append_array(b.slice(i * STUECK, (i + 1) * STUECK)); l.append(kopf)
	_schicken(gast, l.pop_front())                               # sofort: Ab dem ersten Stück merkt sich der Gast alle Änderungen
	_raus[gast] = l

func _nummer(f: FerretEntity) -> int:
	var id: int = f.get_instance_id()
	if not _nummern.has(id): _nummern[id] = _naechste; _naechste += 1
	return _nummern[id]

static func _feld(b: Variant) -> float:
	return -1.0 if b == null else float((b as BuildingEntity).tile_x * 1000 + (b as BuildingEntity).tile_y)

func _takt_bauen() -> Dictionary:
	var ids := PackedInt32Array(); var z := PackedFloat32Array(); var worte: Dictionary = {"": 0}
	var wort := func(t: String) -> float:
		if not worte.has(t): worte[t] = worte.size()
		return float(worte[t])
	var jetzt: float = Time.get_ticks_msec() / 1000.0
	for e in PopMgr.ferrets:
		var f: FerretEntity = e
		ids.append(_nummer(f))
		z.append_array([snappedf(f.pos.x, 0.01), snappedf(f.pos.y, 0.01), snappedf(f.target_pos.x, 0.01), snappedf(f.target_pos.y, 0.01),
			wort.call(f.work_state), 1.0 if f.is_sleeping else 0.0, snappedf(f.dig_depth, 0.01), wort.call(f.play_state), wort.call(f.play_clip),
			float(f.harvest_tile.x * 1000 + f.harvest_tile.y) if f.harvest_tile.x >= 0 else -1.0, _feld(f.assigned_building), _feld(f.construction_site),
			wort.call(FerretAnimDirector.last(f)), wort.call(f.aufgabe), snappedf(f.work_timer, 0.1) if f.aufgabe == "ERNTEN" else 0.0,
			wort.call(f.react_clip) if f.react_until > jetzt else 0.0, snappedf(maxf(0.0, f.react_until - jetzt), 0.1), float(roundi(f.health / 5.0) * 5)])
	var zuege: Array = []
	for e in RailSys.trains:
		var t: TrainEntity = e
		var spur := PackedVector2Array(t.trail); var vor := PackedInt32Array(t.path.slice(t.path_i, t.path_i + 2))
		zuege.append([t.id, t.head, t.heading, t.state, t.line_id, t.wagons, t.speed, t.cargo_total(), spur, vor, t.next_stop])
	var sp: Dictionary = {}
	for n in spieler:
		var s: Dictionary = spieler[n]
		sp[n] = [s["name"], s["pos"], s["yaw"], s["sichtbar"], s["haus"], s["farbe"], s["baut"], s["bittet"], s["team"], s["eigen"], arbeit_zahl(s["tut"]), s["zug"]]
	return {"zeit": DayNight.time, "tag": DayNight.day_count, "tempo": GameState.game_speed if GameState.is_playing() else 0.0, "ids": ids, "z": z, "worte": PackedStringArray(worte.keys()), "zuege": zuege, "spieler": sp}

func _kachel(t: Dictionary) -> Dictionary:
	var rn: Variant = t.get("resource_node")
	if rn is Dictionary: rn = (rn as Dictionary).duplicate(); rn["amount"] = snappedf(float(rn.get("amount", 0.0)), 5.0) if float(rn.get("amount", 0.0)) > 5.0 else float(rn.get("amount", 0.0)); rn.erase("regen_timer")
	return {"biome": t.get("biome"), "height": t.get("height"), "path": t.get("path"), "ruin": bool(t.get("ruin", false)), "resource_node": rn,
		"water_level": snappedf(float(t.get("water_level", 0.0)), 0.05), "is_water_source": bool(t.get("is_water_source", false))}

static func _haus_daten(b: BuildingEntity) -> Dictionary:
	var d: Dictionary = b.serialize()
	d["max_workers"] = b.max_workers; d["production_speed"] = b.production_speed; d["is_active"] = b.is_active; d["needs_input"] = b.needs_input; d["bewohner"] = b.residents.size()
	d["production_progress"] = snappedf(b.production_progress, 0.1); d["construction_progress"] = snappedf(b.construction_progress, 0.1)
	return d

static func _wer(f: FerretEntity) -> Dictionary:
	var d: Dictionary = f.serialize()
	for k in ["pos_x", "pos_y", "spec_days", "career_days"]: d.erase(k)
	d["age_days"] = snappedf(f.age_days, 0.5); d["health"] = snappedf(f.health, 5.0)
	for k in (d["needs"] as Dictionary): d["needs"][k] = snappedf(float(d["needs"][k]), 5.0)
	return d

## Was sich seit dem letzten Mal geändert hat. alles = alles prüfen. Sonst je Häppchen (0..3) ein Teil, dazu reihum ein Stück der Karte.
func _aenderungen(alles: bool, teil: int = 0) -> Dictionary:
	var aus: Dictionary = {}
	if alles or teil == 0: _bloecke_pruefen(aus)
	if alles or teil == 1: _haeuser_pruefen(aus)
	if alles or teil == 2: _leute_pruefen(aus)
	_karte_pruefen(aus, alles)
	return aus

func _bloecke() -> Dictionary:
	var felder: Dictionary = FarmSys.serialize()
	for k in (felder["fields"] as Dictionary): felder["fields"][k]["growth"] = snappedf(float(felder["fields"][k].get("growth", 0.0)), 0.02)
	var bahn: Dictionary = RailSys.serialize(); bahn.erase("trains")
	var bloecke: Dictionary = {"lager": ResourceSys.serialize(), "forschung": TechTreeSys.serialize(), "kolonien": ColonySys.serialize(), "bezirke": DistrictSys.serialize(),
		"felder": felder, "jahr": SeasonSys.serialize(), "duerre": DroughtSys.serialize(), "karte": ExploreSys.serialize(), "bahn": bahn, "nachbarn": NeighborSys.serialize(),
		"reisen": {"liste": _reisen()}, "ziele": GoalSys.serialize(), "handel": Handel.serialize(),
		"laune": {"alle": PopMgr.total_happiness, "je": PopMgr.colony_happiness.duplicate()}}
	(bloecke["duerre"] as Dictionary)["timer"] = snappedf(float((bloecke["duerre"] as Dictionary)["timer"]), 5.0)
	return bloecke

func _bloecke_pruefen(aus: Dictionary) -> void:
	var bloecke: Dictionary = _bloecke()
	for k in bloecke:
		var h: int = (bloecke[k] as Dictionary).hash()
		if _bekannt.get(k) != h: _bekannt[k] = h; aus[k] = bloecke[k]

static func _reisen() -> Array:
	var l: Array = ExpeditionSys.serialize()
	for e in l: e["days_elapsed"] = snappedf(float(e["days_elapsed"]), 0.1)
	return l

func _haeuser_pruefen(aus: Dictionary) -> void:
	var haeuser: Dictionary = {}; var da: Dictionary = {}
	for e in BuildingSys.buildings:
		var b: BuildingEntity = e; var s: int = b.tile_x * 1000 + b.tile_y; da[s] = true
		var d: Dictionary = _haus_daten(b); var h: int = d.hash()
		if _haus.get(s) != h: _haus[s] = h; haeuser[s] = d
	for s in _haus.keys():
		if not da.has(s): _haus.erase(s); haeuser[s] = {}
	if not haeuser.is_empty(): aus["haeuser"] = haeuser

func _leute_pruefen(aus: Dictionary) -> void:
	var leute: Dictionary = {}; var lebt: Dictionary = {}; var lebt_nr: Dictionary = {}
	for e in PopMgr.ferrets:
		var n: int = _nummer(e); lebt[(e as FerretEntity).get_instance_id()] = true; lebt_nr[n] = true
		var d: Dictionary = _wer(e); var h: int = d.hash()
		if _leute.get(n) != h: _leute[n] = h; leute[n] = d
	for i in _nummern.keys():
		if not lebt.has(i): _nummern.erase(i)
	for n in _leute.keys():
		if not lebt_nr.has(n): _leute.erase(n)
	if not leute.is_empty(): aus["leute"] = leute

func _karte_pruefen(aus: Dictionary, alles: bool) -> void:
	var world: Array = gc.get("world")
	if _kacheln.size() != world.size(): _kacheln = []; _kacheln.resize(world.size()); alles = true
	var wieviele: int = world.size() if alles else ceili(world.size() / 32.0)
	var welche: Array = []
	for i in wieviele: _spalte = (_spalte + 1) % world.size(); welche.append(_spalte)
	_spalten_pruefen(aus, welche)

func _spalten_pruefen(aus: Dictionary, welche: Array) -> void:
	var world: Array = gc.get("world"); var kacheln: Array = []
	if _kacheln.size() != world.size(): _kacheln = []; _kacheln.resize(world.size())
	for x in welche:
		var spalte: Array = world[x]
		if _kacheln[x] == null: var leer := PackedInt64Array(); leer.resize(spalte.size()); _kacheln[x] = leer
		for y in spalte.size():
			var d: Dictionary = _kachel(spalte[y]); var h: int = d.hash()
			if (_kacheln[x] as PackedInt64Array)[y] != h: _kacheln[x][y] = h; kacheln.append([x, y, d])
	if not kacheln.is_empty(): aus["kacheln"] = kacheln

# ── Gast ────────────────────────────────────────────────────────────────────

func _vom_gastgeber(b: PackedByteArray) -> void:
	if b.size() < 6: return
	match b[0]:
		P_WELT:
			if stand != "laedt" or b.size() < 10: return
			var i: int = b.decode_u16(1); var n: int = b.decode_u16(3)
			if i != _stuecke.size() or n < 1 or n > 1000: verlassen("Die Welt kam nicht richtig an."); return
			if i == 0: _wartend = []                              # was vorher kam, ist älter als diese Welt und schon darin enthalten
			_stuecke.append(b.slice(9)); _roh = b.decode_u32(5)
			geaendert.emit()
			if _stuecke.size() < n: return
			var alles := PackedByteArray()
			for s in _stuecke: alles.append_array(s)
			_stuecke = []
			var d: Dictionary = auspacken(_roh, alles, MAX_WELT)
			var dort: String = version_saeubern(str(d.get("version", "")).to_ascii_buffer())
			if d.get("fassung") != STAND or dort != version: verlassen(versions_text(dort)); return
			if not welt_gueltig(d): verlassen("Mit dieser Welt stimmt etwas nicht."); return
			_baut_auf = true; welt_da.emit(d)
		P_TAKT:
			var d: Dictionary = auspacken(b.decode_u32(1), b.slice(5), MAX_TAKT)
			if stand == "drin": _takt_anwenden(d)
			else: _takt_alt = d
		P_ANTWORT:
			if stand == "drin": _antwort(auspacken(b.decode_u32(1), b.slice(5), 65536))
		P_ABGLEICH:
			if stand == "drin": _vergleichen(auspacken(b.decode_u32(1), b.slice(5), MAX_TAKT))
		P_NEU:
			var d: Dictionary = auspacken(b.decode_u32(1), b.slice(5), MAX_TAKT)
			if stand == "drin": _neues_anwenden(d)
			elif _wartend.size() < MAX_WARTEND: _wartend.append(d)
			else: verlassen("Das Laden dauert zu lange.")

## Als Gast: Wunsch vormerken. Mehrere gehen zusammen auf die Reise.
func wuenschen(art: String, angaben: Array) -> void:
	if not GameState.gast_baut or stand != "drin" or _wuensche.size() >= 100: return
	_wuensche.append([art] + angaben)

func _wuensche_schicken() -> void:
	var jetzt: Array = _wuensche.slice(0, 25); _wuensche = _wuensche.slice(25)
	var b := PackedByteArray([P_WUNSCH]); b.append_array(var_to_bytes([ColonySys.active_id, jetzt])); _ws.send(b)

func _antwort(d: Dictionary) -> void:
	if not d.get("fertig") is Array or not d.get("texte") is Array: return
	if "bauen" in d["fertig"]: gc.call("gebaut")
	if d.has("arbeit") and _ertrag_gueltig(d["arbeit"]): (gc.get("innen") as InteriorManager).antwort(d["arbeit"])
	if GameState.gast_gruendet and not "gruenden" in d["fertig"]: get_tree().call_group("gruenden", "nochmal")
	for t in (d["texte"] as Array).slice(0, 8):
		if t is Array and (t as Array).size() == 2 and t[0] is String and t[1] is Color: GameState.notify((t[0] as String).left(300), t[1])

static func _ertrag_gueltig(e: Variant) -> bool:
	if not e is Dictionary: return false
	if (e as Dictionary).is_empty(): return true
	if not e.get("ware") is String or not WorkGame.SPIELE.has(e["ware"]) or not e.get("voll") is bool: return false
	for k in ["menge", "von", "auf", "tempo"]:
		if not (e.get(k) is float and is_finite(e[k])) and (k == "menge" or e.has("von")): return false
	return true

static func welt_gueltig(d: Dictionary) -> bool:
	for k in ["world", "resources", "population", "colonies", "day_night", "season", "drought"]:
		if not d.get(k) is Dictionary: return false
	if not d.get("buildings") is Array or not d.get("nummern") is Array or not d.get("expeditions") is Array: return false
	var w: Dictionary = d["world"]
	if not w.get("size_w") is int or not w.get("size_h") is int or not w.get("tiles") is Array: return false
	var b: int = w["size_w"]; var h: int = w["size_h"]
	if b < 8 or h < 8 or b > MAX_KARTE or h > MAX_KARTE or (w["tiles"] as Array).size() != b: return false
	for s in w["tiles"]:
		if not s is Array or (s as Array).size() != h: return false
		for t in s:
			if not _kachel_gueltig(t): return false
	var e: Variant = d.get("explore", {})
	if e is Dictionary and bool((e as Dictionary).get("enabled", false)) and (e.get("w") != b or e.get("h") != h): return false
	if not (d["population"] as Dictionary).get("ferrets") is Array: return false
	return (d["buildings"] as Array).all(func(x): return x is Dictionary) and (d["population"]["ferrets"] as Array).all(func(x): return x is Dictionary)

static func _kachel_gueltig(t: Variant) -> bool:
	if not t is Dictionary or not WorldRenderer3D.BIOME_TOP.has(t.get("biome")): return false
	var hoch: Variant = t.get("height"); var nass: Variant = t.get("water_level")
	if not (hoch is float or hoch is int) or not is_finite(hoch) or absf(hoch) > 100.0: return false
	if not (nass is float or nass is int) or not is_finite(nass) or absf(nass) > 100.0: return false
	return t.get("resource_node") == null or t["resource_node"] is Dictionary

## Schritte für den Ladebildschirm, danach ist der Gast drin
func lade_schritte(d: Dictionary, ctx: Dictionary) -> Array:
	_sperren(true)
	ctx["data"] = d
	var s: Array = SaveSys.load_game_steps("", gc, ctx); s.pop_front()      # der erste Schritt liest eine Datei
	s.append({"label": "Mitspieler werden begrüßt …", "weight": 1.0, "fn": func():
		if stand != "laedt": ctx["fail"] = true; ctx["ok"] = false; return
		_frettchen = {}
		for i in mini(PopMgr.ferrets.size(), (d["nummern"] as Array).size()): _frettchen[int(d["nummern"][i])] = PopMgr.ferrets[i]
		stand = "drin"; _baut_auf = false
		if _karte == null: _karte = NetzGruenden.new(self); gc.get_node("GameUI/UIRoot").add_child(_karte)
		if ColonySys.fremd(0): ColonySys.set_active(0, true)
		_neben_rathaus()
		if d.get("platz") is Vector3: _an_platz(d["platz"])
		for n in _wartend: _neues_anwenden(n)
		_wartend = []
		if not _takt_alt.is_empty(): _takt_anwenden(_takt_alt)
		_ws.send(PackedByteArray([P_BEREIT]))
		geaendert.emit()})
	return s

func _neben_rathaus() -> void:
	var r: WorldRenderer3D = gc.get("renderer"); var p: PlayerController = gc.get("player")
	var h: Vector2i = ColonySys.get_hall_tile(ColonySys.active_id)
	@warning_ignore("integer_division")
	if h.x < 0: h = Vector2i(r.world_w / 2, r.world_h / 2)
	var frei: Vector2i = gc.call("_find_free_tile_ring", h.x, h.y, gc.get("world"), 1 + nr, 12)
	if frei.x < 0: frei = h
	var ort: Vector3 = r.tile_to_world3d(frei.x, frei.y)
	p.teleport_to(ort); p.auf_den_boden(r); gc.set("_player_pos_valid", true)
	var m: Vector3 = r.tile_to_world3d(h.x, h.y); gc.set("_cam_target", Vector3(m.x, 0.0, m.z)); gc.call("_apply_camera")

## Wieder da, wo man beim letzten Mal war, wenn dort nichts gebaut wurde
func _an_platz(o: Vector3) -> void:
	var r: WorldRenderer3D = gc.get("renderer"); var p: PlayerController = gc.get("player"); var world: Array = gc.get("world")
	if not o.is_finite() or o.x < 0.0 or o.z < 0.0 or o.x > r.world_w * WorldRenderer3D.TILE_SIZE or o.z > r.world_h * WorldRenderer3D.TILE_SIZE: return
	var k: Vector2i = r.world3d_to_tile(o)
	if k.x < 0 or k.y < 0 or k.x >= world.size() or k.y >= (world[k.x] as Array).size() or world[k.x][k.y].get("building") != null: return
	p.teleport_to(Vector3(o.x, r.tile_to_world3d(k.x, k.y).y, o.z)); p.auf_den_boden(r)
	gc.set("_cam_target", Vector3(o.x, 0.0, o.z)); gc.call("_apply_camera")

## Als Gast den Gastgeber bitten, mitspielen zu dürfen
func bitten(um: int = ZUSAMMEN) -> void:
	if rolle == "gast" and stand == "drin": _ws.send(PackedByteArray([P_BITTE, um]))

## Beim Gast ist alles aus, was die Welt verändern würde. In Gebäude gehen darf er, nur dort arbeiten nicht (InteriorManager.ziel_ware).
func _sperren(an: bool) -> void:
	GameState.gast = an; GameState.gast_baut = false; GameState.gast_gruendet = false
	if _karte != null: _karte.zeigen()
	var werkzeuge: Node = gc.get_node_or_null("GameUI/UIRoot/DevToolsPanel")
	if werkzeuge != null: werkzeuge.call("_refresh")
	if an: GameState.cancel_placement(); MenuManager.close_all()
	for c in _gesperrt(): c.process_mode = Node.PROCESS_MODE_DISABLED if an else Node.PROCESS_MODE_INHERIT; c.visible = not an and (c.name != "BuildMenu" or GameState.is_playing())

## Der Gastgeber hat das Mitbauen erlaubt oder verboten
func _recht(an: bool, team: int) -> void:
	var meine: Array = ColonySys.team_ids(team)
	var gruendet: bool = an and team > 0 and meine.is_empty()
	if not meine.is_empty() and ColonySys.mein_team() != team:   # eigene Kolonie ist da (oder nicht mehr): dorthin wechseln
		GameState.cancel_placement(); GameState.building_deselected.emit()
		ColonySys.set_active(meine[0], true); GoalSys.use_team(team); _wuensche = []
		gc.call("hinschauen", ColonySys.get_hall_tile(meine[0]))
	if GameState.gast_baut == an and GameState.gast_gruendet == gruendet: return
	var neu: bool = GameState.gast_baut != an
	GameState.gast_baut = an; GameState.gast_gruendet = gruendet; _wuensche = []
	for p in ["BuildMenu", "GoalPanel"]:
		var c: Control = gc.get_node_or_null("GameUI/UIRoot/" + p) as Control
		if c != null: c.process_mode = Node.PROCESS_MODE_INHERIT if an and not gruendet else Node.PROCESS_MODE_DISABLED
	_karte.zeigen(); an = an and not gruendet
	var leiste: Control = gc.get_node_or_null("GameUI/UIRoot/BuildMenu") as Control
	if leiste != null: leiste.visible = an and not bool(gc.get("_fp_mode"))
	if not an: GameState.cancel_placement(); MenuManager.close_all(); GameState.building_deselected.emit()
	GameState.build_menu_update_requested.emit(); GameState.hud_update_requested.emit()
	if neu and not gruendet: GameState.notify("Du spielst jetzt mit!" if an else "Du schaust jetzt nur noch zu.")

func _gesperrt() -> Array:
	var aus: Array = []
	for p in ["BuildMenu", "GoalPanel", "StoryPanel", "HUD/RightColumn/SpeedPanel"]:
		if p in ["BuildMenu", "GoalPanel"] and GameState.gast_baut and not GameState.gast_gruendet: continue
		var c: Control = gc.get_node_or_null("GameUI/UIRoot/" + p) as Control
		if c != null: aus.append(c)
	return aus

func _gast(dt: float) -> void:
	_t_takt += dt
	if _t_takt >= TAKT:
		_t_takt = fmod(_t_takt, TAKT)
		var b := PackedByteArray(); b.resize(POS_BYTES); b[0] = P_POS; b.encode_s32(23, -1)
		if stand == "drin":
			var ich: Dictionary = _ich(); var p: Vector3 = ich["pos"]
			b.encode_float(1, p.x); b.encode_float(5, p.y); b.encode_float(9, p.z); b.encode_float(13, ich["yaw"]); b[17] = 1 if ich["sichtbar"] else 0
			b.encode_s16(18, (ich["haus"] as Vector2i).x); b.encode_s16(20, (ich["haus"] as Vector2i).y); b[22] = arbeit_zahl(ich["tut"]); b.encode_s32(23, ich["zug"])
			_ws.send(b)
		elif stand == "laedt" and Time.get_ticks_msec() - _seit > 3000: _seit = Time.get_ticks_msec(); _ws.send(b)      # Lebenszeichen
	if stand == "laedt" and _t_laden > 0 and _stuecke.is_empty() and not _baut_auf and Time.get_ticks_msec() - _t_laden > 20000: verlassen("Die Welt ließ sich nicht neu laden. Tritt einfach noch einmal bei."); return
	if stand != "drin": return
	_t_wunsch += dt
	if _t_wunsch >= 0.1 and not _wuensche.is_empty(): _t_wunsch = 0.0; _wuensche_schicken()
	for c in _gesperrt(): c.visible = false                        # andere Stellen schalten sie wieder ein
	for n in _ziel:
		var f: FerretEntity = _frettchen.get(n)
		if f == null: continue
		var z: Vector2 = _ziel[n]
		f.pos = z if f.pos.distance_to(z) > 3.0 else f.pos.lerp(z, 1.0 - exp(-9.0 * dt))
		f.harvest_anim_t += dt * GameState.game_speed; f.work_anim_t += dt * GameState.game_speed; f.sleep_anim_t += dt
		if f.aufgabe == "ERNTEN": f.work_timer += dt * GameState.game_speed
	for t in _zuege:
		var z: Array = _zuege[t]; z[2] = minf(1.0, float(z[2]) + dt / TAKT)
		(t as TrainEntity).head = (z[0] as Vector2).lerp(z[1], z[2])
	_figuren_zeigen(dt)

func _haus_bei(k: float) -> BuildingEntity:
	if k < 0.0 or k > MAX_KARTE * 1001.0: return null
	@warning_ignore("integer_division")
	var x: int = int(k) / 1000; var y: int = int(k) % 1000; var w: Array = gc.get("world")
	return (w[x] as Array)[y].get("building") as BuildingEntity if x < w.size() and y < (w[x] as Array).size() else null

func _takt_anwenden(d: Dictionary) -> void:
	if not (d.get("ids") is PackedInt32Array and d.get("z") is PackedFloat32Array and d.get("worte") is PackedStringArray and d.get("zuege") is Array and d.get("spieler") is Dictionary): return
	if not (d.get("zeit") is float and d.get("tag") is int and d.get("tempo") is float): return
	DayNight.time = clampf(d["zeit"], 0.0, DayNight.day_length - 0.001); DayNight.day_count = maxi(0, d["tag"]); DayNight.update(0.0)
	if GameState.is_playing(): GameState.game_speed = clampf(d["tempo"], 0.0, 3.0)
	var ids: PackedInt32Array = d["ids"]; var z: PackedFloat32Array = d["z"]; var worte: PackedStringArray = d["worte"]
	if z.size() != ids.size() * WERTE or worte.is_empty(): return
	for v in z:
		if not is_finite(v): return
	var wort := func(v: float) -> String: return worte[clampi(int(v), 0, worte.size() - 1)]
	var jetzt: float = Time.get_ticks_msec() / 1000.0; var liste: Array = []; var da: Dictionary = {}
	for i in ids.size():
		var f: FerretEntity = _frettchen.get(ids[i])
		if f == null: continue                                  # Name und Aussehen kommen gleich mit der nächsten Änderung
		var o: int = i * WERTE; liste.append(f); da[ids[i]] = true
		var ort := Vector2(z[o], z[o + 1])
		_ziel[ids[i]] = ort; f.target_pos = Vector2(z[o + 2], z[o + 3])
		var war: String = f.work_state; f.work_state = wort.call(z[o + 4])
		if war != f.work_state: f.harvest_anim_t = 0.0
		f.is_sleeping = z[o + 5] > 0.5; f.dig_depth = clampf(z[o + 6], 0.0, 1.0); f.play_state = wort.call(z[o + 7]); f.play_clip = wort.call(z[o + 8])
		@warning_ignore("integer_division")
		f.harvest_tile = Vector2i(int(z[o + 9]) / 1000, int(z[o + 9]) % 1000) if z[o + 9] >= 0.0 else Vector2i(-1, -1)
		var h: BuildingEntity = _haus_bei(z[o + 10])
		if f.assigned_building != h:
			if f.assigned_building != null: (f.assigned_building as BuildingEntity).assigned_workers.erase(f)
			f.assigned_building = h
			if h != null: h.assigned_workers.append(f)
		f.construction_site = _haus_bei(z[o + 11])
		var last: String = wort.call(z[o + 12]); f.carry_inventory = {last: 10.0} if last != "" else {}
		f.aufgabe = wort.call(z[o + 13]); f.work_timer = z[o + 14] if f.aufgabe == "ERNTEN" else 0.0
		if z[o + 15] > 0.0: f.react_clip = wort.call(z[o + 15]); f.react_until = jetzt + clampf(z[o + 16], 0.0, 10.0)
		f.health = z[o + 17]
	for n in _frettchen.keys():
		if da.has(n) or not _ziel.has(n): continue                # wer noch nie im Takt war, ist gerade erst angekommen
		var f: FerretEntity = _frettchen[n]
		if f.assigned_building != null: (f.assigned_building as BuildingEntity).assigned_workers.erase(f)
		_frettchen.erase(n); _ziel.erase(n)
	PopMgr.ferrets = liste
	_zuege_anwenden(d["zuege"])
	_spieler_anwenden(d["spieler"])
	if spieler.has(nr): _recht(spieler[nr]["baut"], spieler[nr]["team"])

func _zuege_anwenden(l: Array) -> void:
	var alt: Dictionary = {}; var neu: Array = []; var zuege: Dictionary = {}
	for t in RailSys.trains: alt[(t as TrainEntity).id] = t
	for e in l.slice(0, 200):
		if not e is Array or (e as Array).size() != 11 or not (e[0] is int and e[1] is Vector2 and e[2] is Vector2 and e[3] is String and e[4] is int and e[5] is int): continue
		if not (e[10] is int and e[8] is PackedVector2Array and e[9] is PackedInt32Array and e[6] is float and e[7] is float) or not (e[1] as Vector2).is_finite(): continue
		var t: TrainEntity = alt.get(e[0])
		var frisch: bool = t == null
		if frisch: t = TrainEntity.new(); t.id = e[0]
		var von: Array = _zuege.get(t, [e[1], e[1], 1.0])
		var weit: bool = frisch or (von[1] as Vector2).distance_to(e[1]) > 3.0
		zuege[t] = [e[1] if weit else von[1], e[1], 0.0]          # läuft einen Takt hinterher, dafür ohne Ruckeln
		t.head = zuege[t][0]; t.heading = e[2]; t.state = e[3]; t.line_id = e[4]; t.wagons = clampi(e[5], 0, 12); t.speed = e[6]; t.cargo = {"WOOD": maxf(0.0, e[7])}
		var spur: Array = Array((e[8] as PackedVector2Array).slice(0, 40))
		while not weit and not spur.is_empty() and (spur[0] as Vector2).distance_to(e[1]) < t.head.distance_to(e[1]): spur.pop_front()      # der Kopf ist da noch nicht
		t.trail = spur if not spur.is_empty() else [t.head]
		t.path = Array(e[9]); t.path_i = 0; t.next_stop = maxi(0, e[10])
		neu.append(t)
	RailSys.trains = neu; _zuege = zuege

func _spieler_anwenden(d: Dictionary) -> void:
	var neu: Dictionary = {}
	for n in d:
		if not n is int or n < 0 or n > Vermittler.MAX_GAESTE or not d[n] is Array or (d[n] as Array).size() != 12: continue
		var s: Array = d[n]
		if not (s[0] is String and s[1] is Vector3 and s[2] is float and s[3] is bool and s[4] is Vector2i and s[5] is int and s[6] is bool and s[7] is bool and s[8] is int and s[9] is bool and s[10] is int and s[11] is int) or not (s[1] as Vector3).is_finite() or not is_finite(s[2]): continue
		neu[n] = {"name": Vermittler.name_saeubern(s[0]), "pos": s[1], "yaw": s[2], "sichtbar": s[3], "haus": s[4], "farbe": clampi(s[5], 0, FerretLook.SPIELER.size() - 1), "baut": s[6], "bittet": s[7], "team": maxi(0, s[8]), "eigen": s[9], "bereit": true, "tut": arbeit_name(s[10]), "zug": s[11]}
	var anders: bool = neu.keys() != spieler.keys()
	for n in neu:
		if spieler.has(n) and spieler[n]["farbe"] != neu[n]["farbe"]: _figur_weg(n)
		anders = anders or spieler[n]["baut"] != neu[n]["baut"] or spieler[n]["bittet"] != neu[n]["bittet"] or spieler[n]["team"] != neu[n]["team"]
	if neu.has(nr): _faerben(neu[nr]["farbe"])
	spieler = neu
	for n in _figuren.keys():
		if not neu.has(n): _figur_weg(n)
	if anders: geaendert.emit()

func _neues_anwenden(d: Dictionary) -> void:
	var r: WorldRenderer3D = gc.get("renderer")
	for k in d:
		if k != "kacheln" and not d[k] is Dictionary: return
	if d.has("forschung"): TechTreeSys.deserialize(d["forschung"]); BuildingSys.recalculate_all_bonuses()
	if d.has("kolonien"):
		var meine: int = ColonySys.active_id
		ColonySys.deserialize(d["kolonien"])
		if ColonySys.has_colony(meine): ColonySys.active_id = meine
	if d.has("lager"): ResourceSys.deserialize(d["lager"])
	if d.has("handel"): Handel.deserialize(d["handel"])
	if d.has("ziele"): GoalSys.deserialize(d["ziele"])
	if d.has("lager") or d.has("kolonien") or d.has("forschung"): ResourceSys.use_colony(ColonySys.active_id)
	GoalSys.use_team(ColonySys.mein_team())
	if d.has("bezirke"): DistrictSys.deserialize(d["bezirke"])
	if d.has("nachbarn"): NeighborSys.deserialize(d["nachbarn"])
	if d.has("reisen") and d["reisen"].get("liste") is Array and (d["reisen"]["liste"] as Array).all(func(e): return e is Dictionary and e.get("ferrets") is Array and (e["ferrets"] as Array).all(func(f): return f is Dictionary)): _reisen_anwenden(d["reisen"]["liste"])
	if d.has("jahr"):
		SeasonSys.deserialize({"current_season": posmod(int(d["jahr"].get("current_season", 0)), SeasonSys.SEASONS.size()), "season_day": int(d["jahr"].get("season_day", 0))})
	if d.has("duerre"): DroughtSys.deserialize(d["duerre"]); DroughtSys.update(0.0)
	if d.has("laune"):
		PopMgr.total_happiness = float(d["laune"].get("alle", 50.0))
		if d["laune"].get("je") is Dictionary: PopMgr.colony_happiness = d["laune"]["je"]; PopMgr.total_happiness = float(d["laune"]["je"].get(ColonySys.active_id, PopMgr.total_happiness))
	if d.has("karte") and (not bool(d["karte"].get("enabled", false)) or (d["karte"].get("w") == r.world_w and d["karte"].get("h") == r.world_h)): ExploreSys.deserialize(d["karte"])
	if d.has("bahn"):
		var zuege: Array = RailSys.trains; var fahre: TrainEntity = RailSys.riding
		RailSys.deserialize(d["bahn"]); RailSys.trains = zuege; RailSys.riding = fahre      # jede Lieferung ändert die Linie, davon fällt niemand aus dem Zug
	if d.get("kacheln") is Array: _kacheln_anwenden(d["kacheln"], r)
	if d.has("felder"): FarmSys.deserialize(d["felder"]); FarmSys.geaendert = true
	if d.has("haeuser"): _haeuser_anwenden(d["haeuser"], r)
	if d.has("leute"):
		for n in d["leute"]:
			if n is int and d["leute"][n] is Dictionary and _frettchen.size() < 5000: _wer_anwenden(n, d["leute"][n])
	GameState.hud_update_requested.emit()

func _reisen_anwenden(l: Array) -> void:
	var vorher: int = ExpeditionSys.active_expeditions.size()
	ExpeditionSys.deserialize(l)
	var p: Control = gc.get_node_or_null("GameUI/UIRoot/ExpeditionPanel") as Control
	if p != null and p.visible and vorher != l.size(): p.call("_refresh")

func _kacheln_anwenden(l: Array, r: WorldRenderer3D) -> void:
	var world: Array = gc.get("world"); var boden: bool = false; var malen: Array = []
	for e in l:
		if not e is Array or (e as Array).size() != 3 or not e[0] is int or not e[1] is int or not _kachel_gueltig(e[2]): continue
		if e[0] < 0 or e[1] < 0 or e[0] >= world.size() or e[1] >= (world[e[0]] as Array).size(): continue
		var t: Dictionary = world[e[0]][e[1]]; var n: Dictionary = e[2]
		if t["biome"] != n["biome"] or not is_equal_approx(t["height"], n["height"]): boden = true
		elif t.get("path") != n.get("path") or t.get("ruin") != n.get("ruin"): malen.append(Vector2i(e[0], e[1]))
		for k in ["biome", "height", "path", "ruin", "resource_node", "water_level", "is_water_source"]: t[k] = n.get(k)
	if boden: r.refresh_terrain(); return
	for k in malen: r.recolor_tile(k.x, k.y)

func _haeuser_anwenden(d: Dictionary, r: WorldRenderer3D) -> void:
	var world: Array = gc.get("world")
	for s in d:
		if not s is int or not d[s] is Dictionary: continue
		@warning_ignore("integer_division")
		var x: int = int(s) / 1000; var y: int = int(s) % 1000
		if x < 0 or x >= world.size() or y >= (world[x] as Array).size(): continue
		var alt: BuildingEntity = world[x][y].get("building")
		var n: Dictionary = d[s]
		var b: BuildingEntity = BuildingEntity.deserialize(n) if not n.is_empty() and n.get("tile_x") == x and n.get("tile_y") == y and BuildingData.BUILDINGS.has(n.get("id")) else null
		if b == null:
			if alt != null:
				for f in alt.assigned_workers: (f as FerretEntity).assigned_building = null
				BuildingSys.buildings.erase(alt); world[x][y]["building"] = null; r.remove_building(x, y)
				if r.selected_building == alt: r.selected_building = null; r.clear_selection(); GameState.building_deselected.emit()
			continue
		var bauen: bool = alt == null or alt.id != b.id or alt.is_under_construction != b.is_under_construction or alt.level != b.level or alt.is_rebuild != b.is_rebuild
		if alt == null or alt.id != b.id:
			if alt != null: b.assigned_workers = alt.assigned_workers; BuildingSys.buildings.erase(alt)
			for f in b.assigned_workers: (f as FerretEntity).assigned_building = b
			BuildingSys.buildings.append(b); world[x][y]["building"] = b
			if alt != null and r.selected_building == alt: r.selected_building = b; GameState.building_selected.emit(b)
			alt = b
			if not b.is_under_construction: TechTreeSys.apply_building_bonuses(b)
		else:
			var stufe: int = alt.level
			for k in b.serialize(): alt.set(k, b.get(k))
			if alt.level != stufe or bauen: alt.werte_anwenden(); alt.costs = b.costs; alt.construction_work_needed = b.construction_work_needed
			if alt.btype == "TOWN_HALL" and alt.level > stufe: r.add_building(alt); r.baum_fest(alt, 40.0); bauen = false      # beim Gastgeber wird gerade gefeiert
		alt.max_workers = clampi(int(n.get("max_workers", alt.max_workers)), 0, 100); alt.production_speed = float(n.get("production_speed", alt.production_speed))
		alt.is_active = bool(n.get("is_active", false)); alt.needs_input = bool(n.get("needs_input", false))
		alt.residents = []; alt.residents.resize(clampi(int(n.get("bewohner", 0)), 0, 50))
		if bauen: r.add_building(alt)

func _wer_anwenden(n: int, d: Dictionary) -> void:
	if not d.get("needs") is Dictionary or not d.get("legendary_accessories", []) is Array: return
	var neu: FerretEntity = FerretEntity.deserialize(d)
	var f: FerretEntity = _frettchen.get(n)
	if f == null: _frettchen[n] = neu; return
	for k in ["ferret_name", "needs", "age_days", "specialization", "trait_id", "look_seed", "colony_id", "career_building_id", "is_legendary", "legendary_title", "legendary_accessories"]: f.set(k, neu.get(k))

# ── Mitspieler zeigen ───────────────────────────────────────────────────────

func _figuren_zeigen(dt: float) -> void:
	var innen: InteriorManager = gc.get("innen"); var raum: InteriorRoom = innen.raum          # nur ein Raum ist geladen, auch schon vor der offenen Tür
	var im_raum: Vector2i = Vector2i(innen.gebaeude.tile_x, innen.gebaeude.tile_y) if raum != null and innen.gebaeude != null else Vector2i(-2, -2)
	for n in spieler:
		if n == nr: continue
		if not _figuren.has(n):
			var m := Mitspieler.new(); m.name = "Mitspieler%d" % n; gc.add_child(m); m.einrichten(str(spieler[n]["name"]), int(spieler[n]["farbe"])); _figuren[n] = m
		var sitz: Dictionary = _sitz(n) if int(spieler[n]["zug"]) >= 0 else {}
		if not sitz.is_empty(): (_figuren[n] as Mitspieler).im_zug(sitz["pos"], sitz["yaw"], sitz["lok"])
		else: (_figuren[n] as Mitspieler).zeigen(spieler[n], dt, raum if im_raum == spieler[n]["haus"] else null)

## Wo sitzt dieser Mitfahrer? Einer steht im Führerhaus, die anderen auf den Wagen. Wer selbst mitfährt, sieht sich im Führerhaus.
func _sitz(n: int) -> Dictionary:
	var id: int = spieler[n]["zug"]; var rr: RailRenderer = gc.get_node_or_null("RailRenderer") as RailRenderer
	var zuege: Array = RailSys.trains.filter(func(t): return t.id == id)
	if rr == null or zuege.is_empty(): return {}
	var ich_auch: bool = RailSys.riding == zuege[0]
	var leute: Array = spieler.keys().filter(func(m): return m != nr and int(spieler[m]["zug"]) == id); leute.sort()
	return rr.sitz(zuege[0], leute.find(n) - (0 if ich_auch else 1))

func _figur_weg(n: int) -> void:
	if _figuren.has(n): (_figuren[n] as Node).queue_free(); _figuren.erase(n)
