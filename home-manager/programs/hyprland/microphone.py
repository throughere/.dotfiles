import json
import re
import subprocess
import sys
import threading
import time
from array import array

import _webrtcvad

RATE = 16000
FRAME_MS = 30
FRAME_BYTES = RATE * 2 * FRAME_MS // 1000
WINDOW = 8
VOICED = 5
GAIN = 2
MIN_LEVEL = 0.005
HOLD = 0.7
LABELS = {"live": "on", "speaking": "speaking", "muted": "muted", "missing": "not found"}


def amplify(frame):
    return array("h", (max(-32768, min(32767, s * GAIN)) for s in memoryview(frame).cast("h")))


def level(samples):
    return (sum(s * s for s in samples) / len(samples)) ** 0.5 / 32768


class Speech:
    def __init__(self):
        self.vad = _webrtcvad.create()
        _webrtcvad.init(self.vad)
        _webrtcvad.set_mode(self.vad, 3)
        self.window = [False] * WINDOW
        self.until = 0.0

    def feed(self, frame, now):
        samples = amplify(frame)
        voiced = _webrtcvad.process(self.vad, RATE, samples.tobytes(), len(samples)) and level(samples) > MIN_LEVEL
        self.window = self.window[1:] + [voiced]
        if sum(self.window) >= VOICED:
            self.until = now + HOLD
        return now < self.until


class Microphone:
    def __init__(self):
        self.lock = threading.Lock()
        self.last = None
        self.capture = None

    def report(self, state, capture=None):
        with self.lock:
            if capture is not self.capture or state == self.last:
                return
            self.last = state
            print(json.dumps({"alt": state, "tooltip": f"Microphone: {LABELS[state]}"}), flush=True)

    def listen(self, capture):
        speech = Speech()
        while len(frame := capture.stdout.read(FRAME_BYTES)) == FRAME_BYTES:
            self.report("speaking" if speech.feed(frame, time.monotonic()) else "live", capture)

    def refresh(self):
        volume = subprocess.run(["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"], capture_output=True, text=True).stdout
        live = re.match(r"Volume: (?!.*MUTED)", volume)
        if live and self.capture and self.capture.poll() is None:
            return
        with self.lock:
            old, self.capture = self.capture, None
        if old:
            old.kill()
            old.wait()
        if not live:
            self.report("muted" if "MUTED" in volume else "missing")
            return
        self.report("live")
        capture = subprocess.Popen(
            ["pw-record", "--rate", str(RATE), "--channels", "1", "--format", "s16", "--raw", "--latency", "60ms",
             "-P", '{ stream.monitor = true, node.name = "wayle-microphone", media.name = "Speech indicator" }', "-"],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
        )
        with self.lock:
            self.capture = capture
        threading.Thread(target=self.listen, args=(capture,), daemon=True).start()


def main():
    microphone = Microphone()
    microphone.refresh()
    events = subprocess.Popen(["pactl", "subscribe"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    for event in events.stdout:
        if " on source #" in event or " on server" in event:
            microphone.refresh()
    if microphone.capture:
        microphone.capture.kill()
    sys.exit(1)


if __name__ == "__main__":
    main()
