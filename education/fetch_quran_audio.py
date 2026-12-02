#!/usr/bin/env python3
"""Fetch two explicitly CC0 human recitations at build time, not on the phone."""
import argparse
import hashlib
import json
import subprocess
import tempfile
from pathlib import Path
from urllib.parse import urlencode, urlsplit
from urllib.request import Request, urlopen

SOURCES = (
    ("dana_quran_fatiha", "File:Chapter 1, Al-Fatiha (Murattal) - Recitation of the Holy Qur'an.mp3",
     "2026-09-05T01:13:00Z", 50, 70),
    ("dana_quran_ikhlas", "File:Chapter 112, Al-Ikhlas (Murattal) - Recitation of the Holy Qur'an.mp3",
     "2026-09-06T20:23:00Z", 20, 32),
)
# The Commons file-history display gives minutes, not seconds. Pin each
# published revision to that minute, then verify the exact returned SHA-1.
def fetch(url, limit, host):
    req = Request(url, headers={"User-Agent": "ShahrDanaAudioBuild/1.0 (educational offline audio; GitHub zareyazd-gif/shahr-dana-3d)"})
    with urlopen(req, timeout=40) as response:
        assert urlsplit(response.geturl()).hostname == host, "unexpected host"
        data = response.read(limit + 1)
    assert len(data) <= limit, "download too large"
    return data

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("modpath", type=Path)
    args = parser.parse_args()
    directory = args.modpath / "sounds"
    directory.mkdir(parents=True, exist_ok=True)
    records = []
    with tempfile.TemporaryDirectory() as d:
        for clip, title, timestamp, lo, hi in SOURCES:
            query = urlencode({"action":"query","format":"json","prop":"imageinfo",
                               "iiprop":"url|timestamp|sha1|size|extmetadata","titles":title})
            raw = fetch("https://commons.wikimedia.org/w/api.php?" + query, 2_000_000, "commons.wikimedia.org")
            page = next(iter(json.loads(raw)["query"]["pages"].values()))
            meta = page["imageinfo"][0]
            assert meta["timestamp"][:16] == timestamp[:16], "recording version changed"
            assert "CC0" in meta["extmetadata"]["LicenseShortName"]["value"].upper(), "license mismatch"
            url = meta["url"]
            assert urlsplit(url).scheme == "https" and urlsplit(url).hostname == "upload.wikimedia.org"
            data = fetch(url, 5_000_000, "upload.wikimedia.org")
            sha = hashlib.sha1(data).hexdigest()
            expected = meta["sha1"].lower()
            # MediaWiki may expose hexadecimal or base36 SHA-1.
            assert len(data)==meta["size"] and (sha==expected or int(sha,16)==int(expected,36)), "checksum mismatch"
            source = Path(d) / (clip + ".mp3")
            source.write_bytes(data)
            ogg = Path(d) / (clip + ".ogg")
            subprocess.run(["ffmpeg","-v","error","-i",str(source),"-map_metadata","-1",
                            "-ac","1","-ar","22050","-c:a","libvorbis","-q:a","4",str(ogg)],check=True)
            info=json.loads(subprocess.check_output(["ffprobe","-v","error","-show_streams","-show_format","-of","json",str(ogg)]))
            duration=float(info["format"]["duration"])
            assert lo < duration < hi and info["streams"][0]["codec_name"]=="vorbis"
            assert 5000 < ogg.stat().st_size < 1_000_000
            records.append({"clip":clip,"title":title,"timestamp":meta["timestamp"],
                            "source":url,"source_sha1":sha,"output_sha256":hashlib.sha256(ogg.read_bytes()).hexdigest(),
                            "duration":duration,"reciter":"Aaqib Azeez","license":"CC0 1.0"})
        # Do not publish partial media or overwrite earlier files.
        for clip, *_ in SOURCES:
            assert not (directory/(clip+".ogg")).exists()
        for clip, *_ in SOURCES:
            with (directory/(clip+".ogg")).open("xb") as f:
                f.write((Path(d)/(clip+".ogg")).read_bytes())
    print(json.dumps(records,indent=2))
if __name__ == "__main__":
    main()
