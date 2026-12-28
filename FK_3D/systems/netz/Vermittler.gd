class_name Vermittler
extends Node
## Vermittler für den Mehrspieler-Modus: reicht Nachrichten zwischen Gastgeber und Gästen eines Raums weiter.
## Läuft im Spiel des Gastgebers oder allein auf einem Server (siehe server/). Kennt das Spiel nicht, öffnet keine Spieldaten,
## speichert nichts und schreibt weder Namen noch Codes ins Protokoll. Diese Datei darf nichts anderes aus dem Spiel benutzen.
##
## Anmeldung (Text, JSON):  Gastgeber {"v":1,"rolle":"gastgeber"}   Gast {"v":1,"rolle":"gast","raum":CODE,"name":NAME}
## Danach nur Bytes:        Gastgeber -> [Gast-Nr, 0 = alle][Daten]   Gast -> [Daten], beim Gastgeber kommt [Gast-Nr][Daten] an
## Der Gastgeber darf außerdem {"t":"raus","nr":N} schicken.

const FASSUNG: int = 1
const PORT: int = 8070
const ZEICHEN: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"      # ohne I, O, 0 und 1, die verwechselt man
const CODE_LAENGE: int = 8

# ── Grenzen ─────────────────────────────────────────────────────────────────
const MAX_NACHRICHT: int = 65536
const MAX_ANMELDUNG: int = 512
const MAX_GAESTE: int = 3                        # je Raum, mit Gastgeber also 4
const ANMELDEZEIT: int = 8000                    # ms
const RUHEZEIT: int = 30000                      # ms ohne Nachricht
const SPERRE: int = 60000                        # ms
const STAU: int = 6 * 1024 * 1024                # so viel darf für eine langsame Leitung warten
## Bytes und Nachrichten je Sekunde, das Dreifache darf auf einmal kommen
const TEMPO: Dictionary = {"gastgeber": [3 * 1024 * 1024, 400], "gast": [32 * 1024, 40]}

var max_raeume: int = 8
var max_verbindungen: int = 40
var fehlversuche: int = 5                        # je Adresse, danach SPERRE. Hinter Tailscale kommen alle von einer Adresse, siehe server/
var _server: TCPServer = null
var _leute: Array = []                           # {"ws","adresse","seit","zuletzt","rolle","raum","nr","bytes","anzahl","gerechnet"}
var _raeume: Dictionary = {}                     # Code -> {"gastgeber": Person, "gaeste": {Nr: Person}}
var _fehl: Dictionary = {}                       # Adresse -> [Zahl, gesperrt bis]
var _krypto: Crypto = Crypto.new()

## adresse "127.0.0.1" = nur dieses Gerät, "*" = alle im Netz
func starten(port: int = PORT, adresse: String = "127.0.0.1") -> bool:
	beenden()
	_server = TCPServer.new()
	if _server.listen(port, adresse) == OK: return true
	_server = null
	return false

func laeuft() -> bool: return _server != null

func beenden() -> void:
	for p in _leute: (p["ws"] as WebSocketPeer).close(4010, "Der Gastgeber hat die Runde beendet")
	for p in _leute: (p["ws"] as WebSocketPeer).poll()
	_leute.clear(); _raeume.clear(); _fehl.clear()
	if _server != null: _server.stop(); _server = null

func _exit_tree() -> void: beenden()

func _process(_dt: float) -> void:
	if _server == null: return
	var jetzt: int = Time.get_ticks_msec()
	_annehmen(jetzt)
	for p in _leute.duplicate(): _bedienen(p, jetzt)
	if _fehl.size() > 1000: _fehl.clear()

func _annehmen(jetzt: int) -> void:
	for i in 16:                                       # höchstens 16 je Bild
		if not _server.is_connection_available(): return
		var tcp: StreamPeerTCP = _server.take_connection()
		var adr: String = tcp.get_connected_host()
		if _leute.size() >= max_verbindungen or _gesperrt(adr, jetzt): tcp.disconnect_from_host(); continue
		tcp.set_no_delay(true)
		var ws := WebSocketPeer.new()
		ws.inbound_buffer_size = MAX_NACHRICHT * 4; ws.outbound_buffer_size = STAU; ws.max_queued_packets = 1024
		if ws.accept_stream(tcp) != OK: tcp.disconnect_from_host(); continue
		_leute.append({"ws": ws, "adresse": adr, "seit": jetzt, "zuletzt": jetzt, "rolle": "", "raum": "", "nr": 0, "bytes": 0.0, "anzahl": 0.0, "gerechnet": jetzt})

func _gesperrt(adr: String, jetzt: int) -> bool:
	return _fehl.has(adr) and int((_fehl[adr] as Array)[1]) > jetzt

func _bedienen(p: Dictionary, jetzt: int) -> void:
	var ws: WebSocketPeer = p["ws"]
	ws.poll()
	var stand: int = ws.get_ready_state()
	if stand == WebSocketPeer.STATE_CLOSED: _weg(p); return
	if stand == WebSocketPeer.STATE_CLOSING:
		if jetzt - int(p["zuletzt"]) > ANMELDEZEIT: _weg(p)
		return
	if str(p["rolle"]) == "" and jetzt - int(p["seit"]) > ANMELDEZEIT: _trennen(p, 4002, "Anmeldung dauert zu lange"); return
	if str(p["rolle"]) != "" and jetzt - int(p["zuletzt"]) > RUHEZEIT: _trennen(p, 4003, "Keine Antwort mehr"); return
	if stand != WebSocketPeer.STATE_OPEN: return
	while ws.get_ready_state() == WebSocketPeer.STATE_OPEN and ws.get_available_packet_count() > 0:
		var b: PackedByteArray = ws.get_packet()
		var text: bool = ws.was_string_packet()
		p["zuletzt"] = jetzt
		if b.size() > MAX_NACHRICHT: _trennen(p, 1009, "Nachricht zu groß"); return
		if str(p["rolle"]) == "":
			if not text or b.size() > MAX_ANMELDUNG: _trennen(p, 4000, "Ungültige Anmeldung"); return
			_anmelden(p, b, jetzt)
			continue
		if not _im_tempo(p, b.size(), jetzt): _trennen(p, 4008, "Zu viele Nachrichten"); return
		_weiterreichen(p, b, text)

func _im_tempo(p: Dictionary, groesse: int, jetzt: int) -> bool:
	var t: Array = TEMPO[p["rolle"]]
	var s: float = float(jetzt - int(p["gerechnet"])) / 1000.0; p["gerechnet"] = jetzt
	p["bytes"] = maxf(0.0, float(p["bytes"]) - s * float(t[0])) + float(groesse)
	p["anzahl"] = maxf(0.0, float(p["anzahl"]) - s * float(t[1])) + 1.0
	return float(p["bytes"]) <= 3.0 * float(t[0]) and float(p["anzahl"]) <= 3.0 * float(t[1])

static func _json(b: PackedByteArray) -> Dictionary:
	var j := JSON.new()
	if j.parse(b.get_string_from_utf8()) != OK or not (j.data is Dictionary): return {}
	return j.data

func _anmelden(p: Dictionary, b: PackedByteArray, jetzt: int) -> void:
	var d: Dictionary = _json(b)
	if not (d.get("v") is float) or int(d["v"]) != FASSUNG: _trennen(p, 4004, "Andere Spielversion"); return
	match d.get("rolle"):
		"gastgeber":
			if _raeume.size() >= max_raeume: _trennen(p, 4005, "Alle Räume sind belegt"); return
			var code: String = _neuer_code()
			p["rolle"] = "gastgeber"; p["raum"] = code
			_raeume[code] = {"gastgeber": p, "gaeste": {}}
			_text(p, {"t": "raum", "code": code})
		"gast":
			var raum: String = code_saeubern(d["raum"]) if d.get("raum") is String else ""
			if not _raeume.has(raum):
				var f: Array = _fehl.get(p["adresse"], [0, 0])
				f[0] = int(f[0]) + 1
				if int(f[0]) >= fehlversuche: f = [0, jetzt + SPERRE]
				_fehl[p["adresse"]] = f
				_trennen(p, 4001, "Diesen Raum gibt es nicht"); return
			var r: Dictionary = _raeume[raum]; var nr: int = 1
			while (r["gaeste"] as Dictionary).has(nr): nr += 1
			if nr > MAX_GAESTE: _trennen(p, 4006, "Der Raum ist voll"); return
			_fehl.erase(p["adresse"])
			p["rolle"] = "gast"; p["raum"] = raum; p["nr"] = nr
			r["gaeste"][nr] = p
			_text(p, {"t": "drin", "nr": nr})
			_text(r["gastgeber"], {"t": "kommt", "nr": nr, "name": name_saeubern(d["name"]) if d.get("name") is String else "Frettchen"})
		_: _trennen(p, 4000, "Ungültige Anmeldung")

func _weiterreichen(p: Dictionary, b: PackedByteArray, text: bool) -> void:
	var r: Dictionary = _raeume.get(p["raum"], {})
	if r.is_empty(): return
	if str(p["rolle"]) == "gast":
		if text: _trennen(p, 4000, "Ungültige Nachricht"); return
		var mit := PackedByteArray([int(p["nr"])]); mit.append_array(b)
		_senden(r["gastgeber"], mit)
		return
	if text:
		var d: Dictionary = _json(b) if b.size() <= MAX_ANMELDUNG else {}
		if d.get("t") == "raus" and d.get("nr") is float and (r["gaeste"] as Dictionary).has(int(d["nr"])): _trennen(r["gaeste"][int(d["nr"])], 4007, "Der Gastgeber hat dich entfernt")
		return
	if b.size() < 2: return
	var inhalt: PackedByteArray = b.slice(1)
	for nr in (r["gaeste"] as Dictionary).keys():
		if b[0] == 0 or b[0] == int(nr): _senden(r["gaeste"][nr], inhalt)

func _senden(p: Dictionary, b: PackedByteArray) -> void:
	var ws: WebSocketPeer = p["ws"]
	if ws.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	if ws.send(b) != OK or ws.get_current_outbound_buffered_amount() > STAU: _trennen(p, 4009, "Die Leitung ist zu langsam")

func _text(p: Dictionary, d: Dictionary) -> void:
	(p["ws"] as WebSocketPeer).send_text(JSON.stringify(d))

func _trennen(p: Dictionary, code: int, grund: String) -> void:
	_abmelden(p)
	p["zuletzt"] = Time.get_ticks_msec()
	(p["ws"] as WebSocketPeer).close(code, grund)

func _weg(p: Dictionary) -> void:
	_abmelden(p); _leute.erase(p)

func _abmelden(p: Dictionary) -> void:
	var rolle: String = p["rolle"]; var r: Dictionary = _raeume.get(p["raum"], {})
	p["rolle"] = "weg"; p["raum"] = ""
	if r.is_empty(): return
	if rolle == "gast":
		(r["gaeste"] as Dictionary).erase(p["nr"]); _text(r["gastgeber"], {"t": "geht", "nr": p["nr"]})
	elif rolle == "gastgeber":
		_raeume.erase(_raeume.find_key(r))
		for g in (r["gaeste"] as Dictionary).values(): _trennen(g, 4010, "Der Gastgeber hat die Runde beendet")

func _neuer_code() -> String:
	while true:
		var c: String = ""
		for z in _krypto.generate_random_bytes(CODE_LAENGE): c += ZEICHEN[z % ZEICHEN.length()]      # 256 / 32 geht glatt auf
		if not _raeume.has(c): return c
	return ""

## Groß geschrieben, ohne Striche und Leerzeichen
static func code_saeubern(t: String) -> String:
	var aus: String = ""
	for z in t.left(32).to_upper():
		if ZEICHEN.contains(z): aus += z
	return aus if aus.length() == CODE_LAENGE else ""

static func name_saeubern(t: String) -> String:
	var aus: String = ""
	for z in t.left(64).strip_edges():
		var u: int = z.unicode_at(0)
		if (u >= 32 and u < 127) or (u >= 0xC0 and u < 0x250): aus += z
	aus = aus.left(16).strip_edges()
	return aus if aus != "" else "Frettchen"
