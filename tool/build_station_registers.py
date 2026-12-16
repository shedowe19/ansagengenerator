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
ASSET_DIR = ROOT / "source-android" / "app" / "src" / "main" / "assets"

OEBB_CSV = REGISTER_DIR / "Oesterreich_DB640_Verkehrsstationen_2027_2026-11-24.csv"
SBB_CSV = REGISTER_DIR / "Schweiz_DIDOK_Abkuerzungen_2026-11-29.csv"
XA_CSV = REGISTER_DIR / "RIL100_Oesterreich_XA_2026-11-30.csv"
XS_CSV = REGISTER_DIR / "RIL100_Schweiz_XS_2026-11-30.csv"

# A few DB audio labels use older or abbreviated station spellings.
OEBB_NAME_ALIASES = {
    "Leoben Hbf": "Leoben",
    "Spittal-Millstättersee": "Spittal (Millstättersee)",
    "Wörgl Hbf": "Wörgl",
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
    rows: list[dict[str, str]], austria_audio: dict[str, str]
) -> list[dict[str, str]]:
    entries: list[dict[str, str]] = []
    for row in rows:
        name = row["Verkehrsstation"].strip()
        code = row["BST Code"].strip()
        station_id = row["BST ID"].strip()
        product = row["Produktnummer 2027"].strip()
        note = row["Anmerkung"].strip()
        state = row["Bundesland (inkl. Liechtenstein)"].strip()

        detail_parts = [f"BST-ID {station_id}", f"Produkt {product}"]
        if note:
            detail_parts.append(note)
        entries.append(
            {
                "station": name,
                "filepath": austria_audio.get(fold(name), ""),
                "ibnr": station_id,
                "id": f"oebb:{station_id}",
                "network": "oebb",
                "code": code,
                "subtitle": f"ÖBB · BST {code} · {state}",
                "detail": " · ".join(detail_parts),
                "search": " ".join(
                    value
                    for value in (name, code, station_id, product, state, note)
                    if value
                ),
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
            if old and old.get("filepath") and old.get("station"):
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

    austria_audio, swiss_audio = build_audio_maps(db_stations)
    oebb_entries = build_oebb_entries(oebb_rows, austria_audio)
    sbb_entries = build_sbb_entries(sbb_rows, swiss_audio)
    ril_entries, xa_count, xs_count = build_ril_entries(
        xa_rows, xs_rows, old_ril, db_stations
    )

    write_json(ASSET_DIR / "oebb_stations.json", oebb_entries)
    write_json(ASSET_DIR / "sbb_stations.json", sbb_entries)
    write_json(ASSET_DIR / "ril100.json", ril_entries)

    oebb_audio = sum(1 for entry in oebb_entries if entry["filepath"])
    sbb_audio = sum(1 for entry in sbb_entries if entry["filepath"])
    print(f"ÖBB: {len(oebb_entries)} Stationen, {oebb_audio} mit Audioclip")
    print(f"SBB: {len(sbb_entries)} DIDOK-Einträge, {sbb_audio} mit Audioclip")
    print(f"RIL-100: {len(ril_entries)} Einträge gesamt, XA={xa_count}, XS={xs_count}")


if __name__ == "__main__":
    main()
