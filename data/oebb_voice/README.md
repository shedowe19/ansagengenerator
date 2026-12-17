# ÖBB-Stimmenclips (Chris Lohner)

Die 71 MP3-Dateien in diesem Ordner sind Stationsnamen-Ansagen der ÖBB-Stimme
von Chris Lohner aus den Im-Zug-Ansagen der S3 Bad Reichenhall–Saalfelden
(Piding bis Saalfelden, Titel 01–41; Quelle
<https://www.youtube.com/watch?v=JN6SJh1_7jM>) und der S2 Freilassing–Linz Hbf
(Salzburg Kasern bis Linz Hbf, Titel 42–71; Quelle
<https://www.youtube.com/watch?v=7qGRyjJLmPo>). Sie wurden aus den vom Nutzer
bereitgestellten `Haltestellen.zip`-Archiven übernommen (Alben „ÖBB Talent
Ansagen S3“ bzw. „ÖBB Talent Ansagen S2 Freilassing–Linz Hbf“,
eisenbahn-content).

Die Stationsnamen werden mit `tool/build_oebb_voice.py` als komprimierte Mono-
Opus-Clips (48 kHz) nach
`source-android/app/src/main/assets/inzug/station_name_only/` konvertiert.
`tool/build_station_registers.py` ordnet die Clips den ÖBB-Stationen zu und
ergänzt die fünf im DB-Gebiet liegenden Haltestellen (Piding, Hammerau,
Ainring, Freilassing Hofham und Freilassing) mit der Kennzeichnung `AT` als
zusätzliche ÖBB-Einträge.

## Im-Zug-Sonderansagen (`text/`)

Die elf Audiodateien in `text/` sind weitere Im-Zug-Ansagen von Chris Lohner
(Alben „ÖBB Talent Ansagen S3 – Nächster Halt“, „Sonderansagen“, „Next Stop“
und „S2 – Sonderansagen“) sowie der vom Nutzer gelieferte ÖBB-Gong
(`Gong.wav`).
`tool/build_oebb_voice.py` konvertiert sie nach
`source-android/app/src/main/assets/oebb_voice/text/`. Im Im-Zug-Modus bilden
sie zusammen mit den ÖBB-Stationsnamen den eigenen ÖBB-Bausteinvorrat inklusive
eigenem Gong; der DB-Gong und die DB-Bausteine werden dort nicht angeboten.
„Nächster Halt“ wird auf Deutsch abgespielt, „Next Stop“ bei gewählter Sprache
Englisch.
