#!/usr/bin/env python3
"""Convert the supplied ÖBB voice MP3 clips to mono Opus station-name assets.

The source files live in data/oebb_voice/ and keep their original track order.
Output goes to source-android/app/src/main/assets/inzug/station_name_only/
with deterministic ``station_name_oebb_<slug>.opus`` names; the station
register generator then wires those clips into oebb_stations.json, ril100.json
and inzug_station_mapping.json.
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

from build_station_registers import (
    VOICE_ASSET_DIR,
    VOICE_SOURCE_DIR,
    load_voice_sources,
    voice_clip_filename,
)


def encode(source: Path, target: Path) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    temporary = target.with_suffix(".opus.part")
    command = [
        "ffmpeg",
        "-y",
        "-hide_banner",
        "-loglevel",
        "error",
        "-i",
        str(source),
        "-map_metadata",
        "-1",
        "-vn",
        "-ac",
        "1",
        "-ar",
        "48000",
        "-c:a",
        "libopus",
        "-b:a",
        "40k",
        "-vbr",
        "on",
        "-application",
        "voip",
        "-fflags",
        "+bitexact",
        "-f",
        "ogg",
        str(temporary),
    ]
    subprocess.run(command, check=True)
    if not temporary.is_file() or temporary.stat().st_size == 0:
        raise RuntimeError(f"ffmpeg hat keinen gültigen Clip erzeugt: {source.name}")
    temporary.replace(target)


def main() -> int:
    sources = sorted(
        VOICE_SOURCE_DIR.glob("*.mp3"),
        key=lambda path: int(path.name.split("-", 1)[0].strip()),
    )
    if not sources:
        print(f"Keine MP3-Quellen in {VOICE_SOURCE_DIR}.", file=sys.stderr)
        return 1
    total = 0
    for source in sources:
        track, rest = source.name.split("-", 1)
        title = rest.strip()[: -len(".mp3")]
        clip = voice_clip_filename(title)
        target = VOICE_ASSET_DIR / clip
        encode(source, target)
        total += target.stat().st_size
    # Validate that every source has an Opus asset before returning success.
    checked = load_voice_sources()
    print(
        f"ÖBB-Stimme: {len(sources)} MP3s → {len(checked)} Opus-Clips "
        f"({total / 1024:.0f} KiB) in {VOICE_ASSET_DIR.relative_to(VOICE_SOURCE_DIR.parents[1])}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
