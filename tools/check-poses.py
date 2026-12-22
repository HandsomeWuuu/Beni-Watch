"""Check every watch pose against the standalone browser preview, offline."""
import base64
import io
import json
import re
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[1]
DRAWABLES = ROOT / "ConnectIQ/resources/drawables"
SOURCE = (ROOT / "ConnectIQ/source/BeniImages.mc").read_text(encoding="utf-8")
HTML = (ROOT / "preview/Beni.html").read_text(encoding="utf-8")


def table(field):
    match = re.search(r"public var " + field + r" [^=]+=(.*?);", SOURCE, re.S)
    return json.loads(match.group(1).replace("Rez.Drawables.Pose", ""))


def check():
    preview, _ = json.JSONDecoder().raw_decode(HTML.split(",seq=", 1)[1])
    data = HTML.split("sheet.src='data:image/png;base64,", 1)[1].split("'", 1)[0]
    sheet = Image.open(io.BytesIO(base64.b64decode(data))).convert("RGB")
    files = {b.get("id"): b.get("filename") for b in
             ET.parse(DRAWABLES / "drawables.xml").findall("bitmap")}
    motion, offsets = table("motion"), table("offsets")
    if list(preview.values()) != motion or len(motion) != 10 or len(offsets) != 10:
        raise ValueError("Mismatched sequence tables")
    unique = set()
    for name, ids, coords in zip(preview, motion, offsets):
        if len(ids) != 31 or len(coords) != 31 or ids[0] != 0 or ids[-1] != 0:
            raise ValueError(f"Invalid loop: {name}")
        for frame, (index, xy) in enumerate(zip(ids, coords)):
            unique.add(index)
            x, y = index % 8 * 170, index // 8 * 118
            expected = sheet.crop((x, y, x + 170, y + 118))
            actual = Image.new("RGB", (170, 118))
            with Image.open(DRAWABLES / files[f"Pose{index}"]) as tile:
                actual.paste(tile.convert("RGB"), divmod(xy, 256))
            if ImageChops.difference(expected, actual).getbbox():
                raise ValueError(f"Pose mismatch: {name} frame {frame}")
            if name == "march" and 4 <= frame <= 27:
                for left in (0, 85):
                    foot = actual.crop((left, 100, left + 85, 118)).getbbox()
                    if not foot or foot[3] != 9:
                        raise ValueError(f"Wheel off ground: frame {frame}, x={left}")
    print(f"{len(motion)} motions, {sum(map(len, motion))} frames, "
          f"{len(unique)} unique poses. Pixel and wheel contact checks passed.")


if __name__ == "__main__":
    check()
