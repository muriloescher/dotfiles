import subprocess
import sys
import tempfile
import time
from pathlib import Path


def record(release: Path) -> bytes:
    deadline = time.monotonic() + 120
    with tempfile.TemporaryFile(dir=release.parent) as audio:
        recorder = subprocess.Popen(
            ["parec", "--raw", "--format=s16le", "--rate=16000",
             "--channels=1", "--latency-msec=20"],
            stdout=audio,
        )
        try:
            while not release.exists() and time.monotonic() < deadline:
                if recorder.poll() is not None:
                    raise RuntimeError("Microphone recording stopped unexpectedly")
                time.sleep(0.02)
        finally:
            recorder.terminate()
            recorder.wait(timeout=2)
        if not release.exists():
            return b""
        audio.seek(0)
        return audio.read()


def notify(*args: str) -> str:
    try:
        result = subprocess.run(
            ["dunstify", *args], capture_output=True, text=True, timeout=1,
        )
        return result.stdout.strip() if result.returncode == 0 else ""
    except (OSError, subprocess.TimeoutExpired):
        return ""


if sys.argv[1:] == ["--download"]:
    from faster_whisper.utils import download_model

    print(download_model("small.en"))
else:
    raw_audio = record(Path(sys.argv[1]))
    if len(raw_audio) >= 8000:
        notification_id = notify(
            "-p", "-a", "Voice dictation", "-t", "15000",
            "-h", "boolean:transient:true", "Writing voice draft…",
        )
        try:
            import numpy as np
            from faster_whisper import WhisperModel

            audio = np.frombuffer(raw_audio, dtype="<i2").astype(np.float32) / 32768
            model = WhisperModel(
                "small.en", device="cpu", compute_type="int8",
                cpu_threads=4, local_files_only=True,
            )
            segments, _ = model.transcribe(
                audio, language="en", vad_filter=True, condition_on_previous_text=False,
                hotwords="Codex, Neovim, LazyVim, tmux, Lazygit",
            )
            print(" ".join(segment.text.strip() for segment in segments))
        finally:
            if notification_id.isdecimal():
                notify("-C", notification_id)
