#!/bin/bash
# usage: tools/blender/mobs/shots.sh husk,ghoul [--grey]  -> /tmp/mobs.png (2 views per mob)
cd "$(dirname "$0")/../../.."
G=${GODOT:-/home/claude/godot/godot}
U=~/.local/share/godot/app_userdata/REDLINE
rm -f $U/shot_mob_*.png
timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" $G --path . res://scenes/main.tscn -- --shots --mobshots=$1 $2 --map=res://scripts/tests/test_range_map.gd 2>&1 | grep -E "SCRIPT ERROR|MobSkin" | head -5
python3 - "$1" "$U" "$2" <<'PY'
import sys
from PIL import Image
ids = sys.argv[1].split(","); U = sys.argv[2]
W, H = 400, 300
m = Image.new("RGB", (W * 2, H * len(ids)))
for r, i in enumerate(ids):
    for k in range(2):
        try:
            im = Image.open(f"{U}/shot_mob_{i}_{k}.png")
            w, h = im.size
            im = im.crop((int(w * 0.3), int(h * 0.16), int(w * 0.7), int(h * 0.76))).resize((W, H))
            m.paste(im, (k * W, r * H))
        except Exception as e:
            print("missing", i, k)
m.save("/tmp/mobs%s.png" % ("_grey" if "--grey" in sys.argv[3:] else ""))
PY
