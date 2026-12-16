# Stationsverzeichnisse DB / ÖBB / SBB

Dieser Ordner enthält die Rohdaten für die Länderbereiche der App:

- `Oesterreich_DB640_Verkehrsstationen_2027_2026-11-24.csv`
  ÖBB-Infrastruktur, Verzeichnis der Verkehrsstationen 2027, Stand 24.11.2026 (1.055 Zeilen).
- `Schweiz_DIDOK_Abkuerzungen_2026-11-29.csv`
  SBB / opentransportdata.swiss, Dienststellen (DiDok), Datenstand 29.11.2026 (5.164 Einträge).
- `RIL100_Oesterreich_XA_2026-11-30.csv`
  DB InfraGO, Betriebsstellencodes, Auslandsbereich XA Österreich, Stand 30.11.2026 (431 Einträge).
- `RIL100_Schweiz_XS_2026-11-30.csv`
  DB InfraGO, Betriebsstellencodes, Auslandsbereich XS Schweiz, Stand 30.11.2026 (352 Einträge).

Die App liest nicht die CSV-Dateien direkt, sondern die daraus erzeugten JSON-Assets unter
`source-android/app/src/main/assets/`:

- `oebb_stations.json`
- `sbb_stations.json`
- `ril100.json` (XA/XS-Einträge aktualisiert, übrige Einträge unverändert)

Neu erzeugen:

```bash
python3 tool/build_station_registers.py
```

Die bestehenden DB-Stationen (`stations.json`) bleiben unverändert. Für ÖBB- und SBB-Stationen
wird ein Audioclip-Pfad übernommen, wenn die Offline-Bibliothek einen passenden Clip enthält;
zusätzlich werden die 41 ÖBB-Stimmenclips aus [`data/oebb_voice/`](../oebb_voice/) eingebunden.
Die fünf im DB-Gebiet liegenden Haltestellen Piding, Hammerau, Ainring, Freilassing Hofham und
Freilassing werden als zusätzliche ÖBB-Einträge mit `AT`-Kennzeichnung geführt; ihre
DB-Einträge bleiben unverändert. Alle übrigen Einträge bleiben vollständig durchsuchbar,
sind aber ohne Audioclip markiert.
