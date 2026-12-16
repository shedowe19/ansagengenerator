# ÖBB-Stimmenclips (Chris Lohner)

Die 41 MP3-Dateien in diesem Ordner sind Stationsnamen-Ansagen der ÖBB-Stimme
von Chris Lohner aus der Im-Zug-Ansage der S3 Bad Reichenhall–Saalfelden
(Piding bis Saalfelden). Sie wurden aus dem vom Nutzer bereitgestellten
`Haltestellen.zip` übernommen; die ID3-Tags nennen als Quelle
<https://www.youtube.com/watch?v=JN6SJh1_7jM> (Album „ÖBB Talent Ansagen S3
Bad Reichenhall–Saalfelden“, eisenbahn-content).

Die Stationsnamen werden mit `tool/build_oebb_voice.py` als komprimierte Mono-
Opus-Clips (48 kHz) nach
`source-android/app/src/main/assets/inzug/station_name_only/` konvertiert.
`tool/build_station_registers.py` ordnet die Clips den ÖBB-Stationen zu und
ergänzt die fünf im DB-Gebiet liegenden Haltestellen (Piding, Hammerau,
Ainring, Freilassing Hofham und Freilassing) mit der Kennzeichnung `AT` als
zusätzliche ÖBB-Einträge.

## Im-Zug-Sonderansagen (`text/`)

Die zehn Audiodateien in `text/` sind weitere Im-Zug-Ansagen von Chris Lohner
(Alben „ÖBB Talent Ansagen S3 – Nächster Halt“, „Sonderansagen“ und „Next
Stop“) sowie der vom Nutzer gelieferte ÖBB-Gong (`Gong.wav`).
`tool/build_oebb_voice.py` konvertiert sie nach
`source-android/app/src/main/assets/oebb_voice/text/`. Im Im-Zug-Modus bilden
sie zusammen mit den ÖBB-Stationsnamen den eigenen ÖBB-Bausteinvorrat inklusive
eigenem Gong; der DB-Gong und die DB-Bausteine werden dort nicht angeboten.
„Nächster Halt“ wird auf Deutsch abgespielt, „Next Stop“ bei gewählter Sprache
Englisch.
