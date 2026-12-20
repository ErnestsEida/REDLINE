"""Print a rig dump compactly: python3 tools/blender/mobs/pivots.py husk"""
import json, sys, os
d = json.load(open(os.path.join(os.path.dirname(__file__), "rigs", sys.argv[1] + ".json")))
for k, v in d["pivots"].items():
    x = v["xf"]
    print("%-14s parent=%-12s pos=(%.2f %.2f %.2f) ydir=(%.2f %.2f %.2f)" % (k, v["parent"], x[9], x[10], x[11], x[3], x[4], x[5]))
from collections import Counter
c = Counter(m["pivot"] for m in d["meshes"])
for m in d["meshes"]:
    if m["type"] != "BoxMesh" or m.get("keep"):
        print("  mesh", m["pivot"], m["type"], [round(s, 3) for s in m.get("size", [])], "keep" if m.get("keep") else "", m.get("slot", ""), "emit=%.1f" % m.get("emit", 0))
print(dict(c))
