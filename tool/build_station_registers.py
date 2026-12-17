#!/usr/bin/env python3
"""Build the ÖBB/SBB station assets and refresh XA/XS RIL-100 entries.

Sources are the official CSV exports in data/station_registers/:
- ÖBB DB640 Verkehrsstationen 2027 (24.11.2026)
- Schweiz DIDOK Abkürzungen (29.11.2026)
- RIL-100 XA Österreich (DB InfraGO, 30.11.2026)
- RIL-100 XS Schweiz (DB InfraGO, 30.11.2026)

The existing DB station/audio catalog remains the source for resolving audio
clips. Stations that have no matching clip keep an empty filepath, so the UI
can search and list them without trying to play a missing audio file.
"""
from __future__ import annotations

import argparse
import csv
import json
import re
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REGISTER_DIR = ROOT / "data" / "station_registers"
VOICE_SOURCE_DIR = ROOT / "data" / "oebb_voice"
ASSET_DIR = ROOT / "source-android" / "app" / "src" / "main" / "assets"
VOICE_ASSET_DIR = ASSET_DIR / "inzug" / "station_name_only"
INZUG_MAPPING = ASSET_DIR / "inzug" / "inzug_station_mapping.json"

OEBB_CSV = REGISTER_DIR / "Oesterreich_DB640_Verkehrsstationen_2027_2026-11-24.csv"
SBB_CSV = REGISTER_DIR / "Schweiz_DIDOK_Abkuerzungen_2026-11-29.csv"
XA_CSV = REGISTER_DIR / "RIL100_Oesterreich_XA_2026-11-30.csv"
XS_CSV = REGISTER_DIR / "RIL100_Schweiz_XS_2026-11-30.csv"

VOICE_ASSET_PREFIX = "asset:/inzug/station_name_only/"
VOICE_CLIP_PREFIX = "station_name_oebb_"
VOICE_LABEL = "ÖBB-Stimme (Im Zug)"

# A few DB audio labels use older or abbreviated station spellings.
OEBB_NAME_ALIASES = {
    "Leoben Hbf": "Leoben",
    "Spittal-Millstättersee": "Spittal (Millstättersee)",
    "Wörgl Hbf": "Wörgl",
}

# Chris Lohner's in-train clips use historic abbreviations for these stations.
OEBB_VOICE_NAME_ALIASES = {
    "St. Johann i. Pongau": "St.Johann im Pongau",
    "Gries i. Pinzgau": "Gries im Pinzgau",
    "Gerling i. Pinzgau": "Gerling im Pinzgau",
    "Innsbruck Westbahnhof": "Innsbruck Westbf",
    "Niedernfritz-Sankt Martin": "Niedernfritz-St.Martin",
}

# These five ÖBB-voice stations lie in DB territory and are added to the ÖBB
# area with an explicit AT marker so they use the ÖBB voice there. The DB
# entries in stations.json remain unchanged.
DB_AREA_VOICE_STATIONS = {
    "Piding": {"ibnr": "8004815", "ril": "MPI"},
    "Hammerau": {"ibnr": "8002570", "ril": "MHAU"},
    "Ainring": {"ibnr": "8000459", "ril": "MAIN"},
    "Freilassing Hofham": {"ibnr": "", "ril": "MFLH"},
    "Freilassing": {"ibnr": "8000108", "ril": "MFL"},
}


def fold(value: str) -> str:
    """Mirror SearchQuery.fold sufficiently for deterministic name matching."""
    text = unicodedata.normalize("NFC", value or "").lower()
    text = (
        text.replace("ä", "a")
        .replace("ö", "o")
        .replace("ü", "u")
        .replace("ß", "ss")
    )
    text = unicodedata.normalize("NFKD", text)
    text = "".join(ch for ch in text if not unicodedata.combining(ch))
    return re.sub(r"[^a-z0-9]+", " ", text).strip()


def read_csv(path: Path) -> list[dict[str, str]]:
    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        return list(csv.DictReader(handle, delimiter=";"))


def write_json(path: Path, value: object) -> None:
    path.write_text(
        json.dumps(value, ensure_ascii=False, separators=(",", ":")) + "\n",
        encoding="utf-8",
    )


def voice_slug(value: str) -> str:
    text = unicodedata.normalize("NFC", value or "").strip().lower()
    for source, target in (
        ("ä", "ae"),
        ("ö", "oe"),
        ("ü", "ue"),
        ("ß", "ss"),
    ):
        text = text.replace(source, target)
    text = unicodedata.normalize("NFKD", text)
    text = "".join(ch for ch in text if not unicodedata.combining(ch))
    return re.sub(r"[^a-z0-9]+", "_", text).strip("_")


def voice_clip_filename(title: str) -> str:
    return f"{VOICE_CLIP_PREFIX}{voice_slug(title)}.opus"


def load_voice_sources() -> list[dict[str, str]]:
    sources: list[dict[str, str]] = []
    for path in sorted(VOICE_SOURCE_DIR.glob("*.mp3")):
        match = re.match(r"^(\d+)\s*-\s*(.+)\.mp3$", path.name, re.IGNORECASE)
        if not match:
            raise ValueError(f"Unerwarteter Dateiname im ÖBB-Stimmenordner: {path.name}")
        title = match.group(2).strip()
        clip = voice_clip_filename(title)
        if not (VOICE_ASSET_DIR / clip).is_file():
            raise FileNotFoundError(
                f"ÖBB-Stimmenclip fehlt: {VOICE_ASSET_DIR / clip}. "
                "Zuerst tool/build_oebb_voice.py ausführen."
            )
        sources.append(
            {
                "track": str(int(match.group(1))),
                "title": title,
                "station": OEBB_VOICE_NAME_ALIASES.get(title, title),
                "clip": clip,
                "asset": f"{VOICE_ASSET_PREFIX}{clip}",
                "source": path.name,
            }
        )
    if not sources:
        raise FileNotFoundError(f"Keine ÖBB-Stimmenquellen in {VOICE_SOURCE_DIR} gefunden.")
    sources.sort(key=lambda item: int(item["track"]))
    return sources


def build_voice_lookup(
    voice_sources: list[dict[str, str]],
) -> dict[str, dict[str, str]]:
    lookup: dict[str, dict[str, str]] = {}
    for source in voice_sources:
        for key in {fold(source["title"]), fold(source["station"])}:
            if not key:
                continue
            existing = lookup.get(key)
            if existing is not None and existing["clip"] != source["clip"]:
                raise ValueError(
                    f"Mehrdeutiger ÖBB-Stimmenname {source['title']!r}: "
                    f"{existing['title']!r} und {source['title']!r}"
                )
            lookup[key] = source
    return lookup


def update_inzug_mapping(voice_sources: list[dict[str, str]]) -> int:
    existing = json.loads(INZUG_MAPPING.read_text(encoding="utf-8"))
    kept = [
        entry
        for entry in existing
        if not str(entry.get("clip", "")).startswith(VOICE_CLIP_PREFIX)
    ]
    added = [
        {
            "station": source["station"],
            "raw": source["title"],
            "filepath": source["asset"],
            "clip": source["clip"],
        }
        for source in voice_sources
    ]
    INZUG_MAPPING.write_text(
        json.dumps(kept + added, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    return len(added)


def build_audio_maps(
    db_stations: list[dict[str, str]],
) -> tuple[dict[str, str], dict[str, dict[str, str]]]:
    """Resolve station names to existing audio clips where possible."""
    austria_by_name: dict[str, str] = {}
    swiss_by_number: dict[str, dict[str, str]] = {}
    swiss_by_name: dict[str, dict[str, str]] = {}

    for station in db_stations:
        ibnr = station.get("ibnr", "")
        name = station.get("station", "")
        filepath = station.get("filepath", "")
        if not name or not filepath or not filepath.endswith(".wav"):
            continue
        if ibnr.startswith("81"):
            austria_by_name[fold(name)] = filepath
        elif ibnr.startswith("85"):
            swiss_by_number[ibnr] = station
            swiss_by_name[fold(name)] = station

    for alias, target in OEBB_NAME_ALIASES.items():
        filepath = austria_by_name.get(fold(target))
        if filepath:
            austria_by_name[fold(alias)] = filepath

    return austria_by_name, {"number": swiss_by_number, "name": swiss_by_name}


def build_oebb_entries(
    rows: list[dict[str, str]],
    austria_audio: dict[str, str],
    voice_sources: list[dict[str, str]],
    voice_lookup: dict[str, dict[str, str]],
) -> list[dict[str, str]]:
    entries: list[dict[str, str]] = []
    for row in rows:
        name = row["Verkehrsstation"].strip()
        code = row["BST Code"].strip()
        station_id = row["BST ID"].strip()
        product = row["Produktnummer 2027"].strip()
        note = row["Anmerkung"].strip()
        state = row["Bundesland (inkl. Liechtenstein)"].strip()

        voice = voice_lookup.get(fold(name))
        subtitle_parts = ["ÖBB", f"BST {code}", state]
        detail_parts = [f"BST-ID {station_id}", f"Produkt {product}"]
        search_values = [name, code, station_id, product, state, note]
        if voice is not None:
            filepath = voice["asset"]
            subtitle_parts.append(VOICE_LABEL)
            detail_parts.append("Im-Zug-Ansage (Chris Lohner)")
            if fold(voice["title"]) != fold(name):
                search_values.append(voice["title"])
        else:
            filepath = austria_audio.get(fold(name), "")
        if note:
            detail_parts.append(note)
        entries.append(
            {
                "station": name,
                "filepath": filepath,
                "ibnr": station_id,
                "id": f"oebb:{station_id}",
                "network": "oebb",
                "code": code,
                "subtitle": " · ".join(subtitle_parts),
                "detail": " · ".join(detail_parts),
                "search": " ".join(value for value in search_values if value),
            }
        )

    for source in voice_sources:
        info = DB_AREA_VOICE_STATIONS.get(source["title"])
        if info is None:
            continue
        name = source["station"]
        ibnr = info["ibnr"]
        ril = info["ril"]
        detail_parts = []
        if ibnr:
            detail_parts.append(f"DB-IBNR {ibnr}")
        detail_parts.extend(
            [f"RIL-100 {ril}", "DB-Gebiet", "Im-Zug-Ansage (Chris Lohner)"]
        )
        search_values = [
            name,
            "AT",
            "ÖBB",
            "DB-Gebiet",
            "Bayern",
            ril,
            ibnr,
            "Chris Lohner",
            source["title"],
        ]
        if name == "Freilassing Hofham":
            search_values.append("Freilassing-Hofham")
        entries.append(
            {
                "station": name,
                "filepath": source["asset"],
                "ibnr": ibnr,
                "id": f"oebb:AT:{ibnr or ril}",
                "network": "oebb",
                "country": "AT",
                "code": "AT",
                "subtitle": f"AT · {VOICE_LABEL} · DB-Gebiet",
                "detail": " · ".join(detail_parts),
                "search": " ".join(value for value in search_values if value),
            }
        )
    return entries


def build_sbb_entries(
    rows: list[dict[str, str]], swiss_audio: dict[str, object]
) -> list[dict[str, str]]:
    by_number = swiss_audio["number"]
    by_name = swiss_audio["name"]
    assert isinstance(by_number, dict) and isinstance(by_name, dict)

    entries: list[dict[str, str]] = []
    for row in rows:
        name = row["Offizielle Bezeichnung"].strip()
        abbreviation = row["Abkürzung"].strip()
        number = row["Nummer"].strip()
        long_name = row["Langbezeichnung"].strip()
        sloid = row["SLOID"].strip()
        canton = row["Kanton"].strip()
        municipality = row["Gemeinde"].strip()
        locality = row["Ortschaft"].strip()
        point_type = row["Betriebspunkttyp"].strip()
        means = row["Verkehrsmittel"].strip()
        categories = row["Kategorien"].strip()
        operator_abbr = row["Verkehrsunternehmen Abk."].strip()
        operator = row["Verkehrsunternehmen"].strip()
        geo = row["Geoposition"].strip()

        audio = by_number.get(number)
        if audio is None:
            audio = by_name.get(fold(name))
        filepath = str(audio.get("filepath", "")) if audio else ""

        mode = means or point_type or ("Bahnhof" if row["Haltestelle"] == "true" else "Betriebspunkt")
        place = municipality or locality or "Schweiz"
        place_with_canton = f"{place} ({canton})" if canton else place
        detail_parts = [f"Nr. {number}", place_with_canton, mode]
        if operator_abbr and operator_abbr != "SBB":
            detail_parts.append(operator_abbr)
        if categories and any(
            token in categories
            for token in ("PARK_AND_RAIL", "BORDER_POINT", "POINT_OF_SALE")
        ):
            detail_parts.append(categories)

        entries.append(
            {
                "station": name,
                "filepath": filepath,
                "ibnr": number,
                "id": f"sbb:{number}",
                "network": "sbb",
                "code": abbreviation,
                "subtitle": f"SBB · DIDOK {abbreviation} · {canton or 'CH'}",
                "detail": " · ".join(detail_parts),
                "search": " ".join(
                    value
                    for value in (
                        name,
                        long_name,
                        abbreviation,
                        number,
                        sloid,
                        canton,
                        municipality,
                        locality,
                        point_type,
                        means,
                        categories,
                        operator_abbr,
                        operator,
                        geo,
                    )
                    if value
                ),
            }
        )
    return entries


def build_ril_entries(
    xa_rows: list[dict[str, str]],
    xs_rows: list[dict[str, str]],
    old_entries: list[dict[str, str]],
    db_stations: list[dict[str, str]],
    voice_lookup: dict[str, dict[str, str]],
) -> tuple[list[dict[str, str]], int, int]:
    old_by_code = {entry["code"]: entry for entry in old_entries if entry.get("code")}
    station_by_prefix_name: dict[tuple[str, str], dict[str, str]] = {}
    for station in db_stations:
        ibnr = station.get("ibnr", "")
        name = station.get("station", "")
        if not name:
            continue
        if ibnr.startswith("81"):
            station_by_prefix_name[("XA", fold(name))] = station
        elif ibnr.startswith("85"):
            station_by_prefix_name[("XS", fold(name))] = station

    def convert(rows: list[dict[str, str]], prefix: str) -> list[dict[str, str]]:
        converted: list[dict[str, str]] = []
        for row in rows:
            code = row["RL100-Code"].strip()
            name = row["RL100-Langname"].strip() or row["RL100-Kurzname"].strip()
            if not code:
                continue
            entry = {"code": code, "name": name}
            old = old_by_code.get(code)
            voice = None
            if prefix == "XA":
                voice = voice_lookup.get(fold(name))
                if voice is None and old and old.get("station"):
                    voice = voice_lookup.get(fold(str(old["station"])))
            if voice is not None:
                entry["station"] = voice["station"]
                entry["filepath"] = voice["asset"]
                if old and old.get("ibnr"):
                    entry["ibnr"] = old["ibnr"]
            elif old and old.get("filepath") and old.get("station"):
                entry["station"] = old["station"]
                entry["filepath"] = old["filepath"]
                if old.get("ibnr"):
                    entry["ibnr"] = old["ibnr"]
            else:
                station = station_by_prefix_name.get((prefix, fold(name)))
                if station and station.get("filepath"):
                    entry["station"] = station["station"]
                    entry["filepath"] = station["filepath"]
                    if station.get("ibnr"):
                        entry["ibnr"] = station["ibnr"]
            converted.append(entry)
        return converted

    xa_entries = convert(xa_rows, "XA")
    xs_entries = convert(xs_rows, "XS")
    other_entries = [
        entry
        for entry in old_entries
        if not str(entry.get("code", "")).startswith(("XA", "XS"))
    ]
    merged = other_entries + xa_entries + xs_entries
    merged.sort(key=lambda entry: (fold(str(entry.get("name", ""))), entry.get("code", "")))
    return merged, len(xa_entries), len(xs_entries)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.parse_args()

    db_stations = json.loads((ASSET_DIR / "stations.json").read_text(encoding="utf-8"))
    old_ril = json.loads((ASSET_DIR / "ril100.json").read_text(encoding="utf-8"))
    oebb_rows = read_csv(OEBB_CSV)
    sbb_rows = read_csv(SBB_CSV)
    xa_rows = read_csv(XA_CSV)
    xs_rows = read_csv(XS_CSV)

    voice_sources = load_voice_sources()
    voice_lookup = build_voice_lookup(voice_sources)
    austria_audio, swiss_audio = build_audio_maps(db_stations)
    oebb_entries = build_oebb_entries(
        oebb_rows, austria_audio, voice_sources, voice_lookup
    )
    sbb_entries = build_sbb_entries(sbb_rows, swiss_audio)
    ril_entries, xa_count, xs_count = build_ril_entries(
        xa_rows, xs_rows, old_ril, db_stations, voice_lookup
    )
    voice_mapping_count = update_inzug_mapping(voice_sources)

    write_json(ASSET_DIR / "oebb_stations.json", oebb_entries)
    write_json(ASSET_DIR / "sbb_stations.json", sbb_entries)
    write_json(ASSET_DIR / "ril100.json", ril_entries)

    oebb_audio = sum(1 for entry in oebb_entries if entry["filepath"])
    oebb_voice = sum(
        1
        for entry in oebb_entries
        if str(entry["filepath"]).startswith(VOICE_ASSET_PREFIX)
    )
    sbb_audio = sum(1 for entry in sbb_entries if entry["filepath"])
    print(f"ÖBB: {len(oebb_entries)} Stationen, {oebb_audio} mit Audioclip")
    print(
        f"ÖBB-Stimme: {len(voice_sources)} Clips, {oebb_voice} ÖBB-Stationen, "
        f"{voice_mapping_count} Im-Zug-Zuordnungen"
    )
    print(f"SBB: {len(sbb_entries)} DIDOK-Einträge, {sbb_audio} mit Audioclip")
    print(f"RIL-100: {len(ril_entries)} Einträge gesamt, XA={xa_count}, XS={xs_count}")


if __name__ == "__main__":
    main()
