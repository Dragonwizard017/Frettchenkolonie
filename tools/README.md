# Test- & Panorama-Werkzeuge (NICHT Teil der Spiel-ZIP)

## Lokaler Godot-ZIP-Viewer
`godot_zip_viewer.html` ist eine eigenständige HTML-Datei ohne externe Abhängigkeiten. Im Browser öffnen,
ZIP auswählen oder per Drag & Drop ablegen. Der Viewer listet und filtert Einträge, zeigt Textdateien an
und lädt einzelne Dateien lokal herunter. Nichts wird hochgeladen; für Deflate werden aktuelle
Chrome-/Edge-Browser empfohlen.

## Schnellstart
`GODOT=/pfad/zu/godot bash tools/pruefen.sh` prüft alles wie GitHub, `bash tools/bauen.sh` baut die ZIP nach `build/`.

## Engine-Tests

Alles läuft in Claudes Sandbox mit der echten Godot-Binary (siehe "General",
Abschnitt "Echte Engine-Tests"). Zum Benutzen: Ordner in das entpackte Projekt
nach `_t/` kopieren (`cp tools/*.{gd,tscn} proj/_t/`), `godot --headless --import`
ausführen (nach neuen `class_name`-Skripten Pflicht!), dann:

| Datei | Zweck | Aufruf |
|---|---|---|
| `Regeln.tscn` | Spielregeln ab v16.20 (Jahreszeiten, Tageslänge, Laune, Kapitel, Epochen, Bewässerung, Expeditionen, Spieltrieb). Teil von `pruefen.sh`. Neue Regel = neue Prüfung hier | `godot --headless --path . res://_t/Regeln.tscn` |
| `Probe.tscn` | Probierwelten (v16.26): öffnet jede Datei aus `FK_3D/probe/` über das Hauptmenü, prüft Changelog, Testliste und jeden Ort. Teil von `pruefen.sh`. Mit `-- /ordner/` im **Fenstermodus** auch Bilder | `godot --headless --path . res://_t/Probe.tscn` |
| `Finger.tscn` | Touch-Bedienung (v16.33): echte Finger-Ereignisse (verschieben, zoomen, tippen, malen, gleichzeitig laufen, umsehen und springen), dazu ob ein Knopf etwas verdeckt. Teil von `pruefen.sh` | `godot --headless --path . res://_t/Finger.tscn` |
| `Netz.tscn` | Mehrspieler: Vermittler mit Störern, Aufträge allein, dann Gastgeber und zwei Gäste als eigene Programme auf 127.0.0.1, Mitbauen und kaputte Wünsche, am Ende Vergleich der Welten. Teil von `pruefen.sh` | `godot --headless --path . res://_t/Netz.tscn`, nur ein Teil: `... -- "" vermittler`, `spiel` oder `wieder` (Rechte und Wiederkommen) |
| `probe_vorlage.gd` | Vorlage für eine neue Probierwelt, siehe `AGENTS.md` | nach `FK_3D/probe/<kurzname>.gd` kopieren |
| `probe_pflicht.sh` | meldet einen Fehler, wenn das Spiel geändert wurde, aber keine Probierwelt dabei ist. Teil von `pruefen.sh` | `bash tools/probe_pflicht.sh` |
| `Innen.tscn` | Innenräume (v16.26): läuft durch jede Tür hinein und hinaus, prüft Anker, Treppe, Blicksprünge, Speichern, Kolonie-Ansicht, Abriss. Teil von `pruefen.sh`. Bilder/Video im **Fenstermodus** | `godot --headless --path . res://_t/Innen.tscn`, Bilder: `... -- /ordner/ SAWMILL [film]` |
| `Ebenen.tscn` | Absturz-Test (v16.43): Minispiel draußen neben einem Haus mit Tür. Nur im **Fenstermodus** sinnvoll, im Protokoll darf "did not unpair" nicht vorkommen | `godot --path . --resolution 480x270 res://_t/Ebenen.tscn` |
| `Arbeit.tscn` | Minispiele am Arbeitsplatz (v16.26): jedes Spiel gut, planlos und gar nicht gespielt, dazu Ertrag, Verbrauch, volles Lager, Kolonien. Nur die Zeitlupen-Anleitungen: `-- "" vormachen`. Teil von `pruefen.sh` | `godot --headless --path . res://_t/Arbeit.tscn`, einzeln: `... -- "" regeln` oder `... -- "" COAL,STEEL`, Bilder: `... -- /ordner/ BREAD [film]` |
| `gen_innen.py` | baut Eingang, Türblatt, Treppe, Requisiten der Minispiele und alle Innenräume nach `assets/innen/` | `blender --background --python tools/gen_innen.py -- [sawmill ...]` |
| `gen_innen_siedler.py` | baut die Räume der Siedlerzeit (Holzfäller, Steinbruch, Beerensammler, Werkstatt, Forschungsstube, Bauhof) nach `assets/innen/` | `blender --background --python tools/gen_innen_siedler.py -- [quarry ...]` |
| `gen_tanzmusik.py` | erzeugt die Polka der Taverne und die passenden Tanzschritte (`game/work/DanceTakt.gd`), braucht numpy | `python3 tools/gen_tanzmusik.py` |
| `gen_innen_dorf.py` | baut die Räume der Dorfzeit (Bauernhof, Jägerhütte, Taverne, Badehaus, Rathaus, Lager, Wasserturm, Gewächshaus, Expeditionslager, Bauhof, Bezirkstor) und die Requisiten ihrer Minispiele nach `assets/innen/` | `blender --background --python tools/gen_innen_dorf.py -- [tavern ...]` |
| `gen_innen_eisen.py` | baut die Räume der Eisen- und Eisenbahnzeit (Kohlemine, Schmelze, Hochofen, Maschinenfabrik, Sprengstoffwerk) und die Requisiten ihrer Minispiele nach `assets/innen/` | `blender --background --python tools/gen_innen_eisen.py -- [smelter ...]` |
| `gen_innen_abschluss.py` | baut die übrigen Räume (Wohnhäuser, Lager, Försterei, Bahnhof, Depot, Erkundungsstation, Ingenieursgilde, Baubüro, Theater, Kinderstube) und die Requisiten ihrer Minispiele nach `assets/innen/` | `blender --background --python tools/gen_innen_abschluss.py -- [name ...]` |
| `gen_innen_baum.py` | baut das Innere des Frettchenbaums mit fünf Etagen nach `assets/innen/town_hall.glb` (dauert etwa 4 Minuten) | `blender --background --factory-startup --python tools/gen_innen_baum.py` |
| `Baum.tscn` | läuft im Frettchenbaum auf jeder Stufe über alle Rampen, fährt Aufzug, benutzt Karte, Bahn, Fernrohr und Chronik. Teil von `pruefen.sh` | `godot --headless --path . res://_t/Baum.tscn` |
| `gen_stufen.py` | baut die Außenansicht der Gebäude je Ausbaustufe nach `assets/stufen/` und die gemeinsamen Materialien | `blender --background --factory-startup --python tools/gen_stufen.py -- [materialien] [HOUSE_3 ...]` |
| `gen_innen_stil.py` | baut Schmuck und Schaustücke der Räume je Stufe (`stil`) und die Requisiten der neuen Spielfassungen (`requisiten_stufen`) | `blender --background --factory-startup --python tools/gen_innen_stil.py -- [stil requisiten_stufen]` |
| `klein.py` | verkleinert die Innenraum-Dateien, wird von den `gen_innen*.py` beim Export benutzt | |
| `gen_innen_eingang.py` | baut zu jedem betretbaren Gebäude den passenden Vorbau mit Tür (`eingang_<id>.glb`) und die Türblätter | `blender --background --python tools/gen_innen_eingang.py -- [eingang_sawmill ...]` |
| `Tuerbild.tscn` | Bilder jedes Gebäudes mit seinem Vorbau, drei Blickwinkel. Im **Fenstermodus** | `godot --path . res://_t/Tuerbild.tscn -- /ordner/ [SAWMILL ...]` |
| `Raumbild.tscn` | schnelle Bilder eines Innenraums und seiner Minispiele, ohne die Kolonie zu laden. Im **Fenstermodus** | `godot --path . res://_t/Raumbild.tscn -- /ordner/ QUARRY [raum\|spiel]` |
| `Jahr.tscn` | Bot spielt eine echte Kolonie ohne Hilfen und gibt alle 2 Tage Bevölkerung, Vorräte und Laune aus (Balance) | `godot --headless --fixed-fps 60 --path . res://_t/Jahr.tscn -- 41` (41 Tage, ca. 7 Min.) |
| `Mensch.tscn` | spielt jede Minispiel-Fassung wie ein Mensch, der verspätet reagiert und ungenau zielt (geübt, normal, neu), und misst die Rechenzeit je Bild | `godot --headless --path . res://_t/Mensch.tscn -- "" mensch [WARE ...]` |
| `Spielbot.tscn` | spielt eine neue Welt nach Freddys Aufträgen und meldet Ziele, Epochen, Vorräte und Meldungen mit Spielzeit (Tempo und Balance). Mit `arbeit` macht er alle 90 s ein Minispiel | `godot --headless --path . res://_t/Spielbot.tscn -- MEDIUM saat 41 [arbeit]` |
| `Vorschaubilder.tscn` | rendert die Gebäudebilder der Bauleiste (`FK_3D/assets/build_icons/`), nötig bei neuem oder geändertem Modell | Fenstermodus: `godot --path . res://_t/Vorschaubilder.tscn -- /zielordner [ID ...]` |
| `Bilder.tscn` | Screenshots aller Fenster in einem Lauf | unter xvfb: `... res://_t/Bilder.tscn -- /pfad/ordner [ansicht,ansicht]` |
| `TestRunner.tscn` | Komplette Partie simulieren (Testwelt, Felder, Dürre, Speichern/Laden, Verkaufen, FP-Modus). Fehler = `SCRIPT ERROR` im Log | `godot --headless --path . res://_t/TestRunner.tscn` (dauert Minuten -> Hintergrund) |
| `Exp5.tscn` | FP-Modus: Spieler neben Frettchen setzen, Streicheln-Pfad ausführen | `godot --headless --path . res://_t/Exp5.tscn` |
| `Exp6.tscn` | Accessoire-Editor: alle Achievements freischalten, ▶/◀ klicken, Ausrüstung prüfen | `godot --headless --path . res://_t/Exp6.tscn` |
| `Colony.tscn` | Kolonie-System (v16.0): gruenden, Gebiet, getrennte Pools, Duerre, UI, Speichern/Laden, Alt-Save-Migration. Ende: `FERTIG - 0 Fehler` | `godot --headless --path . res://_t/Colony.tscn` |
| `ColShot.tscn` | Screenshots Kolonien-Panel / Gebietsring | unter xvfb: `... res://_t/ColShot.tscn -- panel|ghost|far /pfad/bild.png` |
| `Rail.tscn` | Schiene (v16.2): Gleisregeln, Pfadsuche, Fracht zwischen 2 Kolonien, Unterbrechung/Reparatur, Save/Load, Darstellung, UI, Alt-Save. Ende: `FERTIG - 0 Fehler`. Mit `-- /pfad/praefix` unter xvfb: Screenshots (Route, Zug, Linien-Fenster) | `godot --headless --path . res://_t/Rail.tscn` |
| `VehShot.tscn` | Sichtpruefung der Zug-/Gebaeude-GLBs (loco/wagon/station/depot): 4 Winkel (+X/-X/+Z/top) + Sitz-Blick. **Fenstermodus (nicht headless!), kein Xvfb noetig** | `godot --path . --resolution 1280x720 res://_t/VehShot.tscn -- /pfad/praefix` |
| `ModelGrid.tscn` | alle Gebaeude mit eigenem Modell auf Kacheln im Raster rendern (Modell-Sichtpruefung) | unter xvfb: `... res://_t/ModelGrid.tscn -- /pfad/bild.png <zoom> <zeile0> <zeilen> <abstand>` |
| `Anim.tscn` | Gebaeude-Arbeitsanimationen (v16.3/16.4): Clips, Loop, Track-Pfade, spielt nur bei Arbeit, Pause/Tempo, Nacht, Kolonie, Verkaufen, Save/Load, Performance. Ende: `FERTIG - 0 Fehler` | `godot --headless --path . res://_t/Anim.tscn` |
| `AnimShot.tscn` | zwei Screenshots laufender Animationen nacheinander (+ Zahl verschiedener Pixel) | unter xvfb: `... res://_t/AnimShot.tscn -- /pfad/praefix <zeile0> <zeilen> <zoom>` |
| `Ride.tscn` | Mitfahren im Zug (v16.4) + Lokführer-Modus (v16.8): einsteigen, mitfahren, Blick, aussteigen, Zug weg, Iso-Ansicht, Save/Load; danach Abschnitt 9: [W] Gas / [S] Bremse (via `Input.action_press`), Stillstand, puenktliche Anfahrt (halber Stopp), Halte-Zaehler + Erfolg 'Lokfuehrer', Ruf-Bonus-Parameter, Zug-Audio an/aus. Mit `-- /pfad/praefix` unter xvfb: Fuehrerhaus-Screenshots | `godot --headless --path . res://_t/Ride.tscn` |
| `DevTut.tscn` | Tutorial + Dev-Fenster (v16.5): alle Schritte, Markierungen, Warte-Schritte, Klick-Durchlass, Fortschritt, Ueberlappung bei 4 Fenstergroessen, jede Dev-Aktion/jeder Knopf. Ende: `FERTIG - 0 Fehler` | `godot --headless --path . res://_t/DevTut.tscn` |
| `DevShot.tscn` | Screenshots Dev-Fenster (Reiter), Tutorial-Markierung, Pause-Menue | unter xvfb: `... res://_t/DevShot.tscn -- /pfad/praefix` |
| `Fog.tscn` | Entdeckerkarte (v16.6): Nebel, Regeln, Vegetation, Erkundungsstation, Epoche 5, Save/Load, Alt-Save, Weltkarte, Test-Linie im Nebel, Zeitmessung. Ende: `FERTIG - 0 Fehler` | `godot --headless --path . res://_t/Fog.tscn` |
| `FogShot.tscn` | Screenshots Heimat-Insel im Nebel / Rand / nach dem Aufdecken | unter xvfb: `... res://_t/FogShot.tscn -- /pfad/praefix` |
| `Spaet.tscn` | Rechenzeit je Bild und Teil in einer späten Kolonie (150 Frettchen, 117 Gebäude) | `godot --headless --path . res://_t/Spaet.tscn` |
| `Perf.tscn` | Zeit je Frame und Teilsystem (Process, Wasser, Bevoelkerung, Wasser-Mesh) fuer MEDIUM/LARGE/HUGE | `godot --headless --path . res://_t/Perf.tscn` |
| `Neighbor.tscn` | Nachbarkolonien (v16.7): Erzeugen, Nebel, Entdecken, Produktion, Handelslinie+Ruf, Auftraege, Annexion, UI, Save/Load. Ende: `FERTIG - 0 Fehler` | `godot --headless --path . res://_t/Neighbor.tscn` |
| `NbShot.tscn` | Screenshots Nachbardorf + Nachbarn-Fenster | unter xvfb: `... res://_t/NbShot.tscn -- /pfad/praefix` |
| `lambda_scan.py` | Findet Lambdas, die lokale Variablen ändern (siehe Lambda-Falle) | im Projektordner: `python3 lambda_scan.py` |
| `ModelCheck.tscn` / `BldCheck.tscn` / `AnimCheck.tscn` | Neue GLBs prüfen: Maße/Mitte/Unterkante, Gebäudeversatz in der laufenden Kolonie, Animationen + Loop | `godot --headless --path . res://_t/<Name>.tscn` |
| `Acc.tscn` | Frettchen mit allen Accessoires als Nahaufnahme (vorn/hinten, Pose frei) | unter xvfb: `... res://_t/Acc.tscn -- bild.png Idle 35` |
| `ClipSheet.tscn` | Kontaktblatt ALLER Frettchen-Clips im Profil (2 Zeitpunkte) - vor dem Zuordnen ansehen | unter xvfb: `... res://_t/ClipSheet.tscn -- /pfad/praefix` |
| `AnimStats.tscn` / `AnimEvents.tscn` | Clip-Statistik einer Simulation bzw. Tod/Geburt/Streicheln (Reaktions-Clips) | `godot --headless --path . res://_t/<Name>.tscn` |
| `SleepCam.tscn` | Nahaufnahme eines Frettchens im echten Spiel (`sleep`/`work`/`carry`); **vorher `GraphicsSettings.set_realistic(false)`** (steht im Skript), sonst hängt Software-Vulkan | unter xvfb: `... res://_t/SleepCam.tscn -- bild.png sleep` |
| `Arbeitsbild.tscn` | Dorf mit arbeitenden Frettchen, je Gebäude zwei. Bilder oder mit `film` 16 Einzelbilder. **Fenstermodus** | `godot --path . --resolution 1280x720 res://_t/Arbeitsbild.tscn -- /pfad/ordner/ alles,a,b [film]` |
| `Bewegungen.tscn` | Bildfolge: je Bewegung eine Zeile mit 6 Phasen. **Fenstermodus** | `godot --path . --resolution 1500x1100 res://_t/Bewegungen.tscn -- bild.png Chop,Mine,Hammer` |
| `Ruckler.tscn` | misst Sprünge, harte Drehungen und flackernde Bewegungen der Frettchen (gut 1 Minute) | `godot --headless --path . res://_t/Ruckler.tscn` |
| `TipDump.tscn` | Tooltip-Text ALLER Gebäude als Klartext (prüft auf Fehler/fehlende Icons; "inf" in "einfache" ist ein bekannter Fehlalarm) | `godot --headless --path . res://_t/TipDump.tscn` |
| `UiScaleCheck.tscn` | UI-Größe setzen/speichern prüfen | `godot --headless --path . res://_t/UiScaleCheck.tscn` |
| `LoadFlow.tscn` / `MainFlow.tscn` | Ladeabläufe (neue Welt, Laden, Fehlerfall, Testwelt) über Overlay bzw. die echten Menü-Handler | `godot --headless --path . res://_t/<Name>.tscn` |
| `Export.tscn` | Welt-Export/-Import (v16.11): MEDIUM/LARGE/HUGE mit echtem Inhalt (Gebäude, 2. Kolonie, Gleise+Zug, Acker, 7 Tage) -> .fkw-Round-Trip (Blöcke exakt, Terrain quantisiert, echter Lade-Round-Trip, Kopf-Vorschau, Weltcode-Weg) + 6 Negativfälle (abgeschnitten, Prüfsumme, Magic, Formatversion, Save-Version, Entpack-Wache) + Pfad-Angriffsprobe. Größen-Messung im Log. Ende: `FERTIG fails=0` | `godot --headless --path . res://_t/Export.tscn` (dauert ~11 Min -> Hintergrund) |
| `SndCheck.tscn` / `TipLife.tscn` | UI-Sounds (Klick, Fenster, Schalter, Slider, Fehlerton) bzw. Tooltip-Lebensdauer über Menü-Neuaufbauten | headless, wie oben |
| `LoadTiming.tscn` / `FoundTiming.tscn` | Dauer jedes Ladeschritts (Gewichte!) bzw. Kosten einzelner Init-Aufrufe - so wurde der 350-ms-Menü-Fund gefunden | headless |
| `gen_sfx.py` | erzeugt die UI-Sounds (assets/sfx) | `python3 gen_sfx.py` |
| `gen_accessoires.py` | baut die zehn Accessoires (Krone, Schal, Umhang ...) direkt am Frettchen; vorher `gen_modelle.py -- ferret`, wenn sich dessen Form ändert | `blender --background --python tools/gen_accessoires.py -- [crown scarf ...]` |
| `gen_bahn.py` | baut Lok, Wagen, Baustelle und die Muster der Gleise; Bilder dazu mit `VehShot.tscn` und `Ride.tscn` | `blender --background --python tools/gen_bahn.py -- [loco wagon baustelle gleis]` |
| `gen_bewegungen.py` | Bewegungen (`clips`, auch ohne Blender) und Werkzeuge (`werkzeug`) der Frettchen | `blender --background --python tools/gen_bewegungen.py -- [clips werkzeug]` |
| `Shot.tscn` | Screenshot einer Ansicht: `menu`, `world`, `load`, `game`, `colony`, `pause`, `info`, `equip`, `loading:<Schritt 1-5>`, `tip:<ID>`, `season:<0-3>:<0|1 realistisch>[:fp[:<tageszeit 0-1>[:<yaw°>]]]`, `panel:<NodeName>` | `xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver vulkan --resolution 1600x900 res://_t/Shot.tscn -- <modus> /pfad/bild.png` |
| `Pano2.tscn` + `stitch.py` | Menü-Panorama MIT Realismus-Modus/Saison-Optik rendern (aktuell genutzt, 6 Seiten, ~15-20 Min. unter Software-Vulkan -> Hintergrund) | `... res://_t/Pano2.tscn -- alpha 7 <prefix> 1536 1 0.69` |
| `Pano.tscn` + `stitch.py` (alt) | Menü-Panorama neu rendern (6 Cubemap-Seiten) und zum Equirect-Streifen zusammensetzen | siehe unten |

Screenshots brauchen Xvfb + Software-Vulkan:
`apt-get update && apt-get install -y xvfb mesa-vulkan-drivers libgl1-mesa-dri libegl1 libxcursor1 libxinerama1 libxi6 libxrandr2 libasound2t64`

## Menübild und Intro-Videos neu erzeugen (seit v16.25)
Fenstermodus, `film_schnitt.py` läuft in Blender (`blender --background --factory-startup --python tools/film_schnitt.py -- ...`).
```
# 1. Menübild: 6 überlappende Seiten rendern, weich zusammennähen
godot --path . res://_t/Film.tscn -- pano /ordner/f 1664
film_schnitt.py -- pano /ordner/f FK_3D/assets/panorama/colony_panorama.jpg
# 2. Projekt neu importieren (das Menü-Intro endet auf dem Menübild), dann Einzelbilder drehen
godot --path . --fixed-fps 24 --resolution 1920x1080 res://_t/Film.tscn -- menu  /ordner/menu  0 687
godot --path . --fixed-fps 24 --resolution 1920x1080 res://_t/Film.tscn -- story /ordner/story 0 335     # Wildnis
godot --path . --fixed-fps 24 --resolution 1920x1080 res://_t/Film.tscn -- story /ordner/story 336 671   # Dorf
# 3. Video schreiben, Musik aus dem bisherigen Video (Quelle und Ziel müssen verschiedene Dateien sein)
film_schnitt.py -- video /ordner/menu intro_menu_alt.ogv intro_menu.ogv
```
Zum schnellen Prüfen: `--resolution 640x360` und als letzte Zahl eine Schrittweite, z. B. `menu /ordner 0 687 36`.

## Panorama (alter Weg bis v16.24, `Pano2` + `stitch.py`)
```
godot --path . --rendering-driver vulkan res://_t/Pano.tscn -- <seed> <höhe> <prefix> 0 0 1536   # unter xvfb-run
python3 stitch.py <prefix> proj/assets/panorama/colony_panorama.jpg 6144 45
```
Seed `alpha`, Höhe `7` ergibt das aktuelle Bild. 6 Seiten à 1536 px brauchen auf
Software-Vulkan ca. 6 Min -> mit `setsid nohup ... &` im Hintergrund starten (ein
Tool-Aufruf darf max. 300 s dauern). Im aktuellen Bild war eine zweite "Sonnenscheibe"
(Füll-Licht) sichtbar und wurde per Interpolation herausretuschiert; `Pano.gd` setzt
für das Füll-Licht jetzt `sky_mode = SKY_MODE_LIGHT_ONLY`, bei einem Neu-Rendern
entfällt die Retusche.
