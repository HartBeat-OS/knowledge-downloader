#!/usr/bin/env python3
"""Read-only verification of an individual completed System Audio recording."""
import json
import math
import shutil
import subprocess
import sys
import uuid
from pathlib import Path

def require(condition, reason):
    if not condition:
        raise ValueError(reason)

def verify(folder):
    require(folder.is_dir() and folder.parent.name == "Audio Captures", "Select a recording folder under Audio Captures.")
    def contents(name):
        file = folder / name
        require(file.is_file() and not file.is_symlink() and file.stat().st_size > 0, "Missing/empty/linked file: " + name)
        return file.read_text()
    m = json.loads(contents("capture-metadata.json"))
    uuid.UUID(m["capture_id"])
    require(m["method"] == "system-audio-capture" and m["microphone_enabled"] is False
            and m["screen_video_enabled"] is False, "Capture type/permissions mismatch.")
    require(not any(p.suffix.lower() in {".mp4", ".mov", ".mkv", ".webm"} for p in folder.iterdir()), "Found a video file.")
    require(contents("media-status.txt").splitlines()[0] == "AUDIO_SAVED", "Audio not reported as saved with audible signal.")
    status = contents("transcript-status.txt").splitlines()[0]
    if m["transcript_requested"]:
        require(status == "TRANSCRIPT_CREATED_FROM_LOCAL_AUDIO", "Transcript not completed.")
        require("## Transcript\n" in contents("transcript.md") and contents("transcript.md").split("## Transcript\n", 1)[1].strip(), "Transcript empty.")
    else:
        require(status == "TRANSCRIPT_NOT_REQUESTED", "Unexpected transcript status.")
        require(not (folder / "transcript.md").exists(), "Unrequested transcript.")
    ffprobe = shutil.which("ffprobe") or next((str(p) for p in (Path("/opt/homebrew/bin/ffprobe"), Path("/usr/local/bin/ffprobe")) if p.is_file()), None)
    require(ffprobe, "ffprobe missing.")
    durations = []
    for name in ("audio-original.caf", "audio.mp3"):
        p = folder / name
        require(p.is_file() and not p.is_symlink() and p.stat().st_size > 0, "Missing/empty/linked audio: " + name)
        probe = subprocess.run([ffprobe, "-v", "error", "-show_streams", "-show_format", "-of", "json", str(p)], check=True, capture_output=True, text=True, timeout=30)
        info = json.loads(probe.stdout)
        require({s["codec_type"] for s in info["streams"]} == {"audio"}, "Not audio-only: " + name)
        duration = float(info["format"]["duration"])
        require(math.isfinite(duration) and duration > 0, "Bad duration: " + name)
        durations.append(duration)
        print(f"{name}: {duration:.2f}s, audio-only")
    require(abs(durations[0] - durations[1]) < 1.0, "Original and MP3 durations mismatch.")
    print("SYSTEM_AUDIO_OUTPUT_VERIFIED (listen to confirm audible content)")

if __name__ == "__main__":
    try:
        verify(Path(sys.argv[1]).expanduser())
    except (OSError, ValueError, KeyError, IndexError, subprocess.SubprocessError) as e:
        print("FAIL:", e, file=sys.stderr)
        sys.exit(1)
