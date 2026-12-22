#!/usr/bin/env python3
"""Read-only evidence check for completed RC4 and later screen capture folders."""
import json
import math
import re
import shutil
import subprocess
import sys
import uuid
from pathlib import Path

def verify(folder):
    if folder.parent.name != "Screen Capture" or not folder.is_dir():
        raise ValueError("Select an individual recording folder inside Screen Capture.")
    def require(condition, message):
        if not condition:
            raise ValueError(message)
    required = ("video.mp4", "audio.mp3", "transcript.md", "capture-metadata.json",
                "source-url.txt", "media-status.txt", "transcript-status.txt")
    for filename in required:
        p = folder / filename
        require(p.is_file() and not p.is_symlink() and p.stat().st_size > 0,
                "Missing, empty or symlinked file: " + filename)
    def read(name):
        return (folder / name).read_text(encoding="utf-8")
    require(read("media-status.txt").splitlines()[0] == "VIDEO_AND_AUDIO_SAVED", "Media status is not successful.")
    require(read("transcript-status.txt").splitlines()[0] == "TRANSCRIPT_CREATED_FROM_LOCAL_AUDIO",
            "Transcript status is not successful.")
    m = json.loads(read("capture-metadata.json"))
    uuid.UUID(m["capture_id"])
    title, source, reference, platform = (m[k] for k in ("recording_title", "source_name", "source_url", "platform"))
    require(m["method"] == "screen-capture" and type(m["microphone_enabled"]) is bool
            and m["system_audio_requested"] is True, "Unexpected capture metadata.")
    require(m["source_url_provided"] is bool(reference), "URL presence metadata is inconsistent.")
    # RC8/RC9 add capture scope and cursor preference; older recordings remain valid.
    option_keys = {"capture_mode", "cursor_requested"}
    has_options = bool((option_keys | {"display_points", "window_points"}).intersection(m))
    if has_options:
        require(option_keys <= m.keys(), "Incomplete capture options metadata.")
        require(m["capture_mode"] in ("region", "full-screen", "window"), "Invalid capture mode.")
        require(type(m["cursor_requested"]) is bool, "Cursor preference must be Boolean.")
        if m["capture_mode"] == "window":
            require(type(m["window_id"]) is int and m["window_id"] > 0, "Invalid window ID.")
            require(isinstance(m["window_application"], str) and bool(m["window_application"]), "Missing window application.")
            d = m["window_points"]
            require(all(type(d[k]) in (int, float) and math.isfinite(d[k]) and d[k] >= 16
                        for k in ("width", "height")), "Invalid window geometry.")
            require("display_points" not in m and "region_points" not in m, "Window recording has display crop metadata.")
        else:
            r, d = m["region_points"], m["display_points"]
            x, y, w, h, dw, dh = (r["x"], r["y"], r["width"], r["height"], d["width"], d["height"])
            require(all(type(v) in (int, float) and math.isfinite(v) for v in (x,y,w,h,dw,dh)),
                    "Invalid display/region geometry.")
            require(x >= 0 and y >= 0 and w >= 16 and h >= 16 and x+w <= dw+0.001 and y+h <= dh+0.001,
                    "Capture region exceeds display bounds.")
            if m["capture_mode"] == "full-screen":
                require(x == 0 and y == 0 and w == dw and h == dh, "Full-screen region does not span the selected display.")
        require(all(type(m[k]) is int and 2 <= m[k] <= 1920 and m[k] % 2 == 0
                    for k in ("output_width", "output_height")), "Unexpected output dimensions.")
    require(m["source_attribution"] in ("url_host_detected", "user_selected", "user_entered", "unspecified"),
            "Invalid source attribution.")
    require(folder.name == title or re.fullmatch(re.escape(title) + r" \((?:[2-9]|[1-9][0-9]+)\)", folder.name) is not None,
            "Folder name/title mismatch.")
    require(read("source-url.txt").rstrip("\n") == reference, "Source URL mismatch.")
    transcript = read("transcript.md")
    escaped_source = "".join("\\" + ch if ch in "\\`*_{}[]<>()#!|" else ch for ch in source)
    require(transcript.startswith("# " + title + "\n"), "Transcript title mismatch.")
    require("\nSource: " + escaped_source + "\n" in transcript, "Transcript source mismatch.")
    expected_platform = "Not identified as a supported platform" if platform == "Screen Capture" else platform
    require("\nPlatform: " + expected_platform + "\n" in transcript, "Transcript platform mismatch.")
    require("\nSource URL: " + (reference or "Not provided") + "\n" in transcript,
            "Transcript URL mismatch.")
    require("\nSource attribution: " + m["source_attribution"].replace("_", " ") + "\n" in transcript,
            "Transcript attribution mismatch.")
    if m["microphone_enabled"] or "\nMicrophone requested: " in transcript:
        require("\nMicrophone requested: " + ("Yes" if m["microphone_enabled"] else "No") + "\n" in transcript,
                "Transcript microphone preference mismatch.")
    require("## Transcript\n" in transcript and transcript.split("## Transcript\n", 1)[1].strip(),
            "No transcribed text.")
    ffprobe = next((str(p) for p in (Path("/opt/homebrew/bin/ffprobe"), Path("/usr/local/bin/ffprobe")) if p.is_file()), None)
    ffprobe = ffprobe or shutil.which("ffprobe")
    require(ffprobe, "ffprobe is unavailable.")
    def probe(filename, expected):
        result = subprocess.run([ffprobe, "-v", "error", "-show_streams", "-show_format", "-of", "json", str(folder / filename)],
                                check=True, capture_output=True, text=True, timeout=30)
        info = json.loads(result.stdout)
        kinds = {s.get("codec_type") for s in info["streams"]}
        require(expected <= kinds, "Missing expected media stream in " + filename)
        duration = float(info["format"]["duration"])
        require(math.isfinite(duration) and duration > 0, "Invalid duration for " + filename)
        print(f"  {filename}: {duration:.2f}s; streams={','.join(sorted(kinds))}")
        return duration
    print("Recording:", folder.name)
    v = probe("video.mp4", {"video", "audio"})
    a = probe("audio.mp3", {"audio"})
    print("  Source:", source, "|", m["source_attribution"])
    print("  Platform:", platform)
    print("  Microphone requested:", m["microphone_enabled"], "| Verify narration by playback.")
    if has_options:
        print("  Capture mode:", m["capture_mode"], "| Cursor requested:", m["cursor_requested"])
        print("  Requested output:", m["output_width"], "x", m["output_height"],
              "| Verify actual framing and cursor visibility by playback.")
    print("  Media, transcript, source URL and JSON metadata: consistent")
    if abs(v - a) > max(1.0, v * 0.05):
        print("  REVIEW: audio/video durations differ; inspect playback")
    print("CAPTURE_ARTIFACT_CHECK_PASSED (audible playback, sync and transcription accuracy require human review)")

if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit("Usage: python3 VerifyCapture.py '/path/to/Screen Capture/Recording Name' [more folders]")
    failures = 0
    for argument in sys.argv[1:]:
        try:
            verify(Path(argument).expanduser().resolve())
        except (OSError, ValueError, KeyError, TypeError, IndexError, subprocess.SubprocessError) as exc:
            failures += 1
            print(f"CAPTURE_ARTIFACT_CHECK_FAILED: {exc}", file=sys.stderr)
    sys.exit(1 if failures else 0)
