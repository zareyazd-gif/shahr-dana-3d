#!/usr/bin/env python3
"""Build Persian robot guide and praise clips; no network or user data."""
import argparse
import json
import shutil
import subprocess
import tempfile
from pathlib import Path
from dana_opening import OPENING

CLIPS = {
    "dana_retry": "اِشکالی نَداره عَزیزَم. بیا با هَم یِه بارِ دیگِه اِمتِحان کُنیم.",
    "dana_guide_fa": "سَلام، دُوستِ دانا! سُؤال رو با دِقَّت بِخون. اَگَر جَواب دُرُست نَبود، دوبارِه تَلاش کُن.",
    "dana_praise_1": "آفَرین عَزیزَم! دُرُست جَواب دادی!",
    "dana_praise_2": "خیلی عالی بود! چه با دِقَّت فِکر کَردی!",
    "dana_praise_3": "بارِکَلّا! یِه قَدَم دیگِه جِلو رَفتی!",
}


def render(speech, out, phrase):
    if out.exists():
        raise FileExistsError(out)
    out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as d:
        wav = Path(d) / "guide.wav"
        ogg = Path(d) / "guide.ogg"
        subprocess.run([speech, "-v", "fa", "-s", "110", "-p", "53", "-g", "3", "-w", str(wav), phrase], check=True)
        subprocess.run(["ffmpeg", "-v", "error", "-i", str(wav), "-ac", "1",
                        "-ar", "22050", "-c:a", "libvorbis", "-q:a", "3", str(ogg)], check=True)
        info = json.loads(subprocess.check_output(["ffprobe", "-v", "error",
            "-show_streams", "-show_format", "-of", "json", str(ogg)]))
        stream = info["streams"][0]
        duration = float(info["format"]["duration"])
        assert stream["codec_name"] == "vorbis" and stream["channels"] == 1
        assert 1 < duration < 25 and 1000 < ogg.stat().st_size < 500000
        # Reject wholly silent output without claiming speech intelligibility.
        data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(ogg),
                                       "-f", "s16le", "-"])
        assert any(data), "silent audio"
        with out.open("xb") as f:
            f.write(ogg.read_bytes())
        print(f"PASS: generated {out.name}: {duration:.1f}s Persian Vorbis clip, {out.stat().st_size} bytes")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("modpath", type=Path)
    args = parser.parse_args()
    speech = shutil.which("espeak-ng") or shutil.which("espeak")
    if not speech:
        raise RuntimeError("eSpeak NG is required")
    clips = dict(CLIPS)
    clips.update((f"dana_intro_{index}", phrase) for index, phrase in enumerate(OPENING, 1))
    for name, phrase in clips.items():
        render(speech, args.modpath / "sounds" / (name + ".ogg"), phrase)


if __name__ == "__main__":
    main()
