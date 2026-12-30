"""Makes the pictures for the store page on an emulator.

python tool/release/store_pictures.py emulator-5554 en
"""

import io
import pathlib
import subprocess
import sys

from PIL import Image

device, language = sys.argv[1:]
root = pathlib.Path(__file__).resolve().parents[2]
folder = root / "store" / {"en": "en-US", "nl": "nl-NL"}[language] / "screenshots"
adb = ["adb", "-s", device]


def shell(command):
    subprocess.run([*adb, "shell", command], check=True, stdout=subprocess.DEVNULL)


def demo(command):
    shell(f"am broadcast -a com.android.systemui.demo -e command {command}")


# Google asks for 9:16, and nobody needs to see the clock of an emulator.
shell("wm size 1080x1920")
shell("wm density 360")
shell("settings put global sysui_demo_allowed 1")
demo("enter")
demo("clock -e hhmm 1000")
demo("battery -e level 100 -e plugged false")
demo("network -e wifi show -e level 4 -e fully true -e mobile hide")
demo("notifications -e visible false")
try:
    run = subprocess.Popen(
        f"flutter drive --driver=test_driver/pictures.dart"
        f" --target=integration_test/store_pictures.dart"
        f" --dart-define=LANGUAGE={language} -d {device}",
        shell=True, cwd=root, text=True, encoding="utf8", errors="replace",
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
    )
    for line in run.stdout:
        if "SHOT:" in line:
            name = line.split("SHOT:")[1].strip()
            picture = subprocess.run(
                [*adb, "exec-out", "screencap", "-p"], check=True, capture_output=True
            ).stdout
            # Google refuses transparency.
            image = Image.open(io.BytesIO(picture)).convert("RGB")
            image.save(folder / f"{name}.png", optimize=True)
            print(name, flush=True)
        elif "xception" in line or "rror:" in line:
            print(line.strip(), flush=True)
    sys.exit(run.wait())
finally:
    demo("exit")
    shell("wm size reset")
    shell("wm density reset")
