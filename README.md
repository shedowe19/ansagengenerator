# Ansagengenerator · Flutter

Eigenständiger Flutter-Port des manuellen InTrain-Ansagengenerators. Der unveränderte Android-Quellstand liegt als nachvollziehbarer Snapshot in [`source-android/`](source-android/); das ursprüngliche Projekt unter `../ansagengenerator-android-main-manual-intrain/` wurde nicht verändert.

## Funktionen

- Alle neun Ansagemodi: **Einfahrt**, **Ankunft**, **am Bahnsteig**, **Information**, **Anschluss**, **Abfertigung**, **Durchfahrt**, **Sonderansage** und **Im Zug**.
- Geteilte Stationssuche zwischen **DB / ÖBB / SBB**: **7.178 DB-Stationen**, **1.055 ÖBB-Verkehrsstationen (DB640 2027)** plus **5 AT-Stationen im DB-Gebiet**, **5.164 Schweizer DIDOK-Einträge (2026)** sowie **23.440 DB-**, **431 XA-** und **352 XS-RIL-100-Einträge** mit Umlaut-, `ß`- und Code-Normalisierung; Android nutzt einen separaten Isolate, Web einen entprellten, eingeplanten In-Process-Fallback ohne `ReceivePort`-Abhängigkeit.
- **163 ÖBB-Stimmenclips** sind eingebunden: 148 Stationsnamen (111 Chris-Lohner-Clips aus S3 Piding–Saalfelden, S2 Freilassing–Linz Hbf, S8 Saalfelden–Wörgl Hbf, S6 Scharnitz–Innsbruck Hbf und REX 5591 Lindau-Insel–Bludenz sowie 13 Fish-generierte Salzburg- und 24 Vorarlberg/Liechtenstein-Ergänzungen) sowie 15 Im-Zug-Ansagen inklusive eigenem ÖBB-Gong (Begrüßung, Nächster Halt, Next Stop, Anschlüsse, drei Umsteigemöglichkeit-Varianten, Vorsicht beim Aus- und Einsteigen, Ausstieg links/rechts, Niveauunterschied (Bahnsteigkante), kurzfristige Streckensperre, Schienenersatzverkehr, Mind the Gap). Die fünf im DB-Gebiet liegenden Haltestellen **Piding, Hammerau, Ainring, Freilassing Hofham und Freilassing** erscheinen im ÖBB-Bereich zusätzlich mit **AT**-Kennzeichnung und ÖBB-Stimme; im DB-Bereich bleiben ihre DB-Einträge unverändert.
- ÖBB- und SBB-Einträge sind vollständig nach Name, BST-Code/DIDOK-Abkürzung, Nummer und RIL-100-Code durchsuchbar; vorhandene Stationsclips aus der DB-Offlinebibliothek werden automatisch zugeordnet, fehlende Clips werden in der Oberfläche gekennzeichnet. Die Rohdaten und Generatoren liegen unter [`data/station_registers/`](data/station_registers/), [`data/oebb_voice/`](data/oebb_voice/) sowie [`tool/build_station_registers.py`](tool/build_station_registers.py) und [`tool/build_oebb_voice.py`](tool/build_oebb_voice.py).
- Deterministische Playlist-Erzeugung mit sicheren Optionalwerten (`0`, `-`, `9999` werden nie zu Audio-Dateien).
- Abfertigung und Durchfahrt folgen der Android-Referenz: reine Gleis-Ansagen ohne Zug-, Ziel-, Via- oder Zeitangaben.
- Im-Zug-Editor nach **DB / ÖBB / SBB getrennt**: eigene Bausteinvorräte und je eine gemeinsame Wiedergabeliste für Deutsch und Englisch pro Netzwerk. DB nutzt die 19 bisherigen Bausteine inklusive DB-Gong (nur Deutsch); ÖBB nutzt die 15 Im-Zug-Ansagen inklusive eigenem ÖBB-Gong plus die 148 ÖBB-Stationsnamen (Deutsch/Englisch; „Nächster Halt“ und „Next Stop“ sind einzelne, frei kombinierbare Bausteine); SBB zeigt einen Hinweis, bis eigene Clips vorliegen. Französisch wird im Im-Zug-Modus nicht angeboten; Englisch nur, wo englische Clips vorhanden sind. Bausteine und kuratierte Stationsclips sind frei sortierbar und wiederholbar, Pausen funktionieren nach Stationsnamen sowie vor jedem Gong der folgenden Station.
- Lokale Vorlagen und Verlauf via `shared_preferences`.
- Android: gezielte Clip-Extraktion aus der 467-MB-ZIP64-Offlinebibliothek in den Cache, Audio-Wiedergabe und WAV-Export.
- Native (Windows, Linux, macOS und iOS): direkter, sicherer Zugriff auf einzelne ZIP64-Opus-Clips im ausgelieferten Flutter-Asset-Bundle – ohne Android-`MethodChannel`, Vollimport oder Netzverbindung. Opus-Clips werden einmal lokal nach 48-kHz-Mono-PCM-WAV normalisiert und gecacht, damit die Windows-Wiedergabe nicht von Ogg/Opus-Unterstützung in Media Foundation abhängt. Der WAV-Export verwendet dieselben normalisierten Dateien und schreibt die fertige Datei in den Dokumente-Ordner.
- Web: ZIP64-Index und einzelne Ogg/Opus-Clips werden progressiv über HTTP-Range geladen; Browser-Wiedergabe nutzt Blob-URLs, WAV-Export den Web-Audio-Decoder und einen lokalen Download. Der Browser lädt oder entpackt niemals die 467-MB-Bibliothek vollständig.

## Plattformstatus

| Ziel | Status | Offline-Audio |
|---|---|---|
| Android | **lokal gebaut und signaturgeprüft** | vollständig; ZIP64-Bridge und WAV-Export aktiv |
| Web | **vollständig funktionsfähig, Release und Chromium geprüft** | vollständige normale ZIP64-Offlinebibliothek, kuratierte Im-Zug-Assets, Blob-Wiedergabe und lokaler WAV-Download; benötigt einen Range-fähigen Webhost |
| Linux | GitHub-CI-Bundle | ZIP64; FFmpegKit Audio zu PCM-WAV; JSON-GLib und GStreamer erforderlich |
| Windows | GitHub-CI-Bundle mit Runtime-Gate | ZIP64; FFmpegKit Audio zu PCM-WAV; Wiedergabe mit audioplayers |
| macOS | GitHub-CI-App-Bundle | ZIP64; FFmpegKit Audio zu PCM-WAV; Wiedergabe mit audioplayers |
| iOS | unsigniertes GitHub-CI-Bundle (iOS 14+) | ZIP64; FFmpegKit Audio zu PCM-WAV; Apple-Signing nötig |

Die Web-Version liest den ZIP64-Endbereich (65.557 Byte), das 7.634.699-Byte-Zentralverzeichnis und anschließend ausschließlich die gerade benötigten Ogg/Opus-Clips. Blob-URLs werden als LRU bis 16 MiB im Arbeitsspeicher gehalten und beim Verdrängen beziehungsweise Beenden freigegeben. Damit gibt es keinen Vollimport, keine Entpackung und keinen unkontrollierten 467-MB-Speicherverbrauch.

### Web-Hosting-Anforderung

Der Host für `build/web/` muss für die Archiv-Asset-URL `GET` mit `Range: bytes=…` als **HTTP 206** beantworten und `Content-Range` bereitstellen. Übliche statische Webserver/CDNs können dies; ein Minimalserver ohne Range-Support wird bewusst mit einer verständlichen Wiedergabemeldung abgewiesen, statt die komplette Bibliothek zu laden.

Für einen lokalen Testserver mit korrektem Range-Verhalten liegt `tool/serve_web_with_ranges.py` bereit:

```bash
python3 tool/serve_web_with_ranges.py --directory build/web --port 8765
```

Der reproduzierbare Browser-Regressionstest baut den Web-Release, prüft reale ZIP64-Range-Abrufe, Ogg/Opus-Decodierung und den WAV-Downloadpfad:

```bash
bash tool/test_web_offline_audio.sh
```

## Lokales Bauen

```bash
python3 tool/offline_archive_parts.py assemble \
  --manifest source-android/app/src/main/assets/offline/ansagengenerator-offline-opus-data.parts.json
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
flutter build web --release
```

Die Android-APK liegt anschließend unter:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

Die Web-Ausgabe liegt unter `build/web/`.

## GitHub-Auslieferung

Der öffentliche GitHub-Quellstand benötigt **kein Git LFS**: Die 467-MB-ZIP64-Offlinebibliothek liegt als fünf reguläre, jeweils maximal 95-MB große Git-Teile plus Prüfsummenmanifest vor. `tool/offline_archive_parts.py assemble` prüft jedes Teil und rekonstruiert das byte-identische, bewusst ignorierte ZIP vor Tests und Builds atomar. Lokale Flutter-/Gradle-Caches, das generierte Gesamtarchiv, IDE-Dateien, maschinenbezogene SDK-Pfade, historische Debug-Builds sowie die privaten WAV-Rohschnitte bleiben ausgeschlossen.

### GitHub Pages

Die Web-App wird bei jedem erfolgreichen Pages-Workflow nach [https://shedowe19.github.io/ansagengenerator/](https://shedowe19.github.io/ansagengenerator/) ausgeliefert. Der Build setzt den Flutter-Basispfad auf `/ansagengenerator/`, enthält die vollständige Offlinebibliothek und behält den ZIP64-/HTTP-Range-Abruf bei. Die Seite und ihre Audio-Assets sind damit öffentlich abrufbar.

Die aktuelle APK und das gebaute Webpaket werden als Release-Artefakte bereitgestellt. Jeder Push auf `main` und jeder manuelle Lauf von `.github/workflows/windows-exe.yml` startet den zentralen Workflow **Build all targets** auf GitHub. Er baut und archiviert nach derselben gemeinsamen Analyse/Test-Gate:

- Web-Release inklusive Chromium-Range-/Ogg-/WAV-Regressionstest,
- Android-Debug-APK mit Signaturprüfung,
- Linux-x64-Bundle mit SHA-256-geprüftem FFmpegKit-Audio und GStreamer/JSON-GLib-Voraussetzungen,
- Windows-x64-Distribution inklusive nativer Runtime-Prüfung: ZIP64-Clip extrahieren, Medienquelle öffnen und echte PCM-WAV exportieren,
- macOS-App-Bundle der jeweils aktuellen GitHub-macOS-Runner-Architektur sowie ein unsigniertes iOS-Release-Bundle.

Die GitHub-Artefakte bleiben 14 Tage abrufbar. Die Windows-Anwendung besteht aus der `Ansagengenerator.exe` **und** den begleitenden DLLs/Assets; daher ist stets der komplette Artefaktordner zu verwenden. Das iOS-Bundle wird ohne Codesignatur gebaut und benötigt für eine Installation später ein separat autorisiertes Apple-Signing.

## Verifizierter Stand

- `flutter analyze`: ohne Befund
- Unit-/Widget- und ZIP64-Regressionstests: grün, einschließlich eines echten Zugriffs auf das aus regulären Git-Teilen rekonstruierten ZIP64-Archiv
- Chromium-Browsertest: reale HTTP-Range-Abrufe, Blob-Quelle, Ogg/Opus-Decodierung und WAV-Downloadpfad grün
- Android SDK 36 / JDK 21: geprüft
- Debug-APK: Paket `de.shedowe.ansagengenerator`, Version `1.20.7` (Build 30), Android API 24–36, v2-signiert
- Offlinearchiv: SHA-256 `80ada82a559fa5a40085cfd7c10aeae483991be68ec4ca0073150755489e4214`; im APK und Web-Release genau einmal unkomprimiert abgelegt
- Web-Release: erfolgreich gebaut; Browseroberfläche, Suche und vollständiger Offline-Audio-/WAV-Pfad verifiziert
- Die finale Windows-Medienquellen- und WAV-Exportprüfung ist als GitHub-Windows-Integrationstest Teil des zentralen Workflows und wird pro Push erneut ausgeführt.

> Die APK ist absichtlich eine **Debug**-APK mit Android-Debugsignatur. Für Veröffentlichung braucht es einen separat autorisierten Release-Keystore und Signaturprozess.
