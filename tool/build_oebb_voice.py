#!/usr/bin/env python3
"""Convert the supplied ÖBB voice MP3 clips to mono Opus assets.

Station names live in data/oebb_voice/ and keep their original track order;
output goes to source-android/app/src/main/assets/inzug/station_name_only/.
The extra in-train phrases live in data/oebb_voice/text/ and go to
source-android/app/src/main/assets/oebb_voice/text/.
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

from build_station_registers import (
    ASSET_DIR,
    ROOT,
    VOICE_ASSET_DIR,
    VOICE_SOURCE_DIR,
    load_voice_sources,
    voice_clip_filename,
)

VOICE_TEXT_SOURCE_DIR = VOICE_SOURCE_DIR / "text"
VOICE_TEXT_ASSET_DIR = ASSET_DIR / "oebb_voice" / "text"

OEBB_TEXT_CLIPS = {
    "Anschlüsse (Bahnsteig)": "oebb_anschluesse_bahnsteig.opus",
    "Ausstieg (links)": "oebb_ausstieg_links.opus",
    "Ausstieg (rechts)": "oebb_ausstieg_rechts.opus",
    "Begrüßung": "oebb_begruessung.opus",
    "Gong": "oebb_gong.opus",
    "Kurzfristige Streckensperre - Störung (mit Umstieg auf Bus)": (
        "oebb_kurzfristige_streckensperre_stoerung_bus.opus"
    ),
    "Mind the Gap": "oebb_mind_the_gap.opus",
    "Nächster Halt": "oebb_naechster_halt.opus",
    "Niveauunterschied (Bahnsteigkante)": (
        "oebb_niveauunterschied_bahnsteigkante.opus"
    ),
    "Schienenersatzverkehr (SEV) wegen Bauarbeiten": (
        "oebb_schienenersatzverkehr_bauarbeiten.opus"
    ),
    "Next Stop": "oebb_next_stop.opus",
    "Umsteigemöglichkeit (Stadt-, Regional- und Fernverkehr)": (
        "oebb_umsteigemoeglichkeit_stadt_regional_fernverkehr.opus"
    ),
    "Umsteigmöglichkeit (Stadt- und Regionalverkehr)": (
        "oebb_umsteigemoeglichkeit_stadt_regionalverkehr.opus"
    ),
    "Umsteigmöglichkeit (Stadtverkehr)": (
        "oebb_umsteigemoeglichkeit_stadtverkehr.opus"
    ),
    "Vorsicht (Aus- und Einsteigen)": "oebb_vorsicht_aus_einsteigen.opus",
}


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


def encode_text_clips() -> tuple[int, int]:
    source_files = sorted(
        path
        for pattern in ("*.mp3", "*.wav")
        for path in VOICE_TEXT_SOURCE_DIR.glob(pattern)
    )
    if not source_files:
        print(f"Keine Text-Audioquellen in {VOICE_TEXT_SOURCE_DIR}.", file=sys.stderr)
        raise SystemExit(1)
    unknown = sorted(
        path.stem for path in source_files if path.stem not in OEBB_TEXT_CLIPS
    )
    if unknown:
        raise ValueError(f"Unbekannte ÖBB-Textclips: {', '.join(unknown)}")
    present_stems = {path.stem for path in source_files}
    missing = sorted(
        title for title in OEBB_TEXT_CLIPS if title not in present_stems
    )
    if missing:
        raise FileNotFoundError(f"Fehlende ÖBB-Textquellen: {', '.join(missing)}")
    total = 0
    for source in source_files:
        target = VOICE_TEXT_ASSET_DIR / OEBB_TEXT_CLIPS[source.stem]
        encode(source, target)
        total += target.stat().st_size
    return len(source_files), total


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
    text_count, text_total = encode_text_clips()
    print(
        f"ÖBB-Stimme: {len(sources)} Station-MP3s → {len(checked)} Opus-Clips "
        f"({total / 1024:.0f} KiB) in {VOICE_ASSET_DIR.relative_to(ROOT)}"
    )
    print(
        f"ÖBB-Im-Zug: {text_count} Text-Clips ({text_total / 1024:.0f} KiB) in "
        f"{VOICE_TEXT_ASSET_DIR.relative_to(ROOT)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
