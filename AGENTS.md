# Anleitung für Mistral – FrettchenKolonie

Du arbeitest am Spiel FrettchenKolonie, einem isometrischen 3D-Aufbauspiel in Godot 4.7 (GDScript) von Leander und Freddy. Antworte auf Deutsch.

## 1. Repo
`dragonwizard017/Frettchenkolonie`, Branch `main`, öffentlich.

| Datei | Inhalt |
|---|---|
| `FrettchenKolonie_Godot4_v*.zip` (höchste Version) | **das aktuelle Spiel** |
| `General` | technische Dokumentation und Fallstricke |
| `Changes` | Änderungsprotokoll, neuester Eintrag oben |
| `User` | Edit-Lock |
| `tools/` | Testwerkzeuge (nicht Teil der ZIP) |
| `FK_3D/` | wahrscheinlich veraltet, nicht verwenden |
| `FrettchenKolonie_performance.html` | alte Browser-Version, nicht bearbeiten |
| `...v10_6_water_drought.zip` | Referenzstand, nie ändern oder löschen |

## 2. Start jeder Sitzung
1. `User` lesen. Steht dort ein Name (z. B. Freddy, Frederik, Leander), brich ab und sag Bescheid.
2. Ist die Datei leer, bitte den Auftraggeber, das Lock für dich zu bestätigen, und trage `Mistral` auf `main` ein. Kannst du nicht auf `main` schreiben, sag das, bevor du anfängst.
3. `General` und die obersten Einträge in `Changes` lesen.

## 3. Bearbeiten
```bash
unzip -q FrettchenKolonie_Godot4_vX_Y_name.zip -d /tmp/work   # ergibt /tmp/work/FK_3D/
pip install gdtoolkit
gdparse pfad/zur/geaenderten_datei.gd
```
- Projektordner: `FK_3D/` mit `assets`, `autoloads`, `game`, `rendering`, `scenes`, `systems`, `ui`, `world`, `project.godot`.
- Nur ändern, was zum Auftrag gehört.
- Neue Oberflächen nur über `ui/UITheme.gd` bauen.
- Schleifen über Gebäude oder Frettchen nach `colony_id` filtern und den Ressourcen-Pool beachten (siehe `General`, Abschnitt Kolonien).
- Einige `gdparse`-Fehler sind Fehlalarme (einzeilige Lambdas mit `if`, Liste in `General`).
- Behaupte nie, etwas sei getestet, wenn du Godot nicht wirklich ausgeführt hast.

## 4. Neue Version packen
- Zweite Versionsnummer um 1 erhöhen (z. B. 16.18 → 16.19), auch `config/version` in `project.godot`.
- Im Ordner über `FK_3D/`:
```bash
zip -r FrettchenKolonie_Godot4_v16_19_kurzname.zip FK_3D -x '*/.godot/*' '*.import'
```
- Niemals `-x '*.godot*'` verwenden, sonst fehlt `project.godot`.
- Die ZIP muss unter 100 MB bleiben (GitHub-Grenze).

## 5. Abgeben
1. Eigenen Branch `mistral/kurzname` anlegen. Code nie direkt auf `main` pushen.
2. Neue ZIP hinzufügen, die vorherige versionierte ZIP entfernen (nicht v10.6).
3. In `Changes` oben einen Eintrag ergänzen: `## v16.19 (Kurzname) - Datum`, Änderungen als Stichpunkte, Ungetestetes und bekannte Fehler nennen.
4. Bei Änderungen am Aufbau auch `General` ergänzen.
5. Pull Request öffnen. Weil man Änderungen in einer ZIP nicht sieht, jede geänderte Datei und die Änderung darin beschreiben.
6. Vor dem Merge prüfen, ob auf `main` inzwischen eine neuere ZIP liegt. Wenn ja, deine Änderungen auf diese übertragen.
7. `User` wieder leeren, auch nach Fehlern.

## 6. Verboten
- Tokens, Passwörter oder persönliche Daten ins Repo schreiben.
- `main` mit Force-Push überschreiben.
- Dateien löschen, die nicht zum Auftrag gehören.
