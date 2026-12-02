#!/usr/bin/env python3
"""Build a short original Persian robot guide clip; no network or user data."""
import argparse
import json
import shutil
import subprocess
import tempfile
from pathlib import Path

TEXT = "سلام دوست دانا! سؤال را با دقت بخوان. اگر جواب درست نبود، دوباره تلاش کن. برای برگشت به بازی، دکمه بازگشت را بزن."
def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("modpath", type=Path)
    args = parser.parse_args()
    speech = shutil.which("espeak-ng") or shutil.which("espeak")
    if not speech:
        raise RuntimeError("eSpeak NG is required")
    out = args.modpath / "sounds" / "dana_guide_fa.ogg"
    if out.exists():
        raise FileExistsError(out)
    out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as d:
        wav = Path(d) / "guide.wav"
        ogg = Path(d) / "guide.ogg"
        subprocess.run([speech, "-v", "fa", "-s", "125", "-w", str(wav), TEXT], check=True)
        subprocess.run(["ffmpeg", "-v", "error", "-i", str(wav), "-ac", "1",
                        "-ar", "22050", "-c:a", "libvorbis", "-q:a", "3", str(ogg)], check=True)
        info = json.loads(subprocess.check_output(["ffprobe", "-v", "error",
            "-show_streams", "-show_format", "-of", "json", str(ogg)]))
        stream = info["streams"][0]
        duration = float(info["format"]["duration"])
        assert stream["codec_name"] == "vorbis" and stream["channels"] == 1
        assert 2 < duration < 40 and 1000 < ogg.stat().st_size < 500000
        # Reject wholly silent output without claiming speech intelligibility.
        data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(ogg),
                                       "-f", "s16le", "-"])
        assert any(data), "silent audio"
        with out.open("xb") as f:
            f.write(ogg.read_bytes())
        print(f"PASS: generated {duration:.1f}s Persian Vorbis clip, {out.stat().st_size} bytes")
if __name__ == "__main__":
    main()
