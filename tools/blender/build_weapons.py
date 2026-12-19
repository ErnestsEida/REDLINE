"""Builds every REDLINE weapon model -> assets/models/weapons/<id>.glb

    python3 tools/blender/build_weapons.py [weapon ...]

Coordinates are Godot's (metres, +Y up, barrel toward -Z, origin near the trigger). Pivot positions of the
animated groups must match the game code (see claude/plan-1.2.0-weapon-models.md).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import weaponlib as wl  # noqa: E402

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models", "weapons")
TAU = math.tau


def _rx(p, deg):
    """Rotate a local point about X (Godot convention) - for parts on an angled grip."""
    a = math.radians(deg)
    x, y, z = p
    return (x, y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a))


def _on(base, local, deg):
    o = _rx(local, deg)
    return (base[0] + o[0], base[1] + o[1], base[2] + o[2])


def grip(w, g, base, deg, mat, size=(0.044, 0.122, 0.054), inlay=None, cap="steel"):
    w.box(g, size, base, mat, rot=(deg, 0, 0), bevel=0.011)
    if inlay:
        w.box(g, (size[0] + 0.004, size[1] * 0.62, size[2] * 0.62), _on(base, (0, 0.004, 0.0), deg), inlay, rot=(deg, 0, 0), bevel=0.006)
        for k in range(5):   # finger grooves on the front strap
            w.box(g, (size[0] * 0.8, 0.004, 0.006), _on(base, (0, 0.035 - k * 0.018, -size[2] * 0.5), deg), "black", rot=(deg, 0, 0), bevel=0.0)
    if cap:
        w.box(g, (size[0] + 0.002, 0.014, size[2] + 0.002), _on(base, (0, -size[1] * 0.5 - 0.005, 0), deg), cap, rot=(deg, 0, 0), bevel=0.004)


# ------------------------------------------------------------------ REVOLVER
def revolver():
    w = wl.Weapon("revolver")
    B = w.group("Body")
    CP = (0, 0.038, -0.01)
    C = w.group("Cylinder", pivot=CP)
    HP = (0, 0.075, 0.06)
    H = w.group("Hammer", pivot=HP)
    S = w.group("SharpKit")
    K = w.group("CoinKit")
    # barrel: round barrel over a full-length underlug, ventilated rib on top
    w.cyl(B, 0.02, 0.27, (0, 0.047, -0.205), "steel", seg=24)
    w.box(B, (0.032, 0.03, 0.245), (0, 0.022, -0.2), "gunmetal", bevel=0.009)
    w.box(B, (0.034, 0.005, 0.17), (0, 0.012, -0.17), "accent", bevel=0.001)       # side glow strip
    w.box(B, (0.022, 0.012, 0.275), (0, 0.071, -0.2), "dark", bevel=0.003)
    for k in range(8):
        w.box(B, (0.024, 0.004, 0.012), (0, 0.078, -0.31 + k * 0.03), "black", bevel=0.0)
    w.ring(B, 0.011, 0.024, 0.014, (0, 0.047, -0.338), "dark")                       # muzzle crown
    w.cyl(B, 0.0115, 0.004, (0, 0.047, -0.333), "black", seg=16, bevel=0)           # bore
    w.wedge(B, (0.008, 0.024, 0.03), (0, 0.088, -0.31), "dark")
    w.sphere(B, 0.0045, (0, 0.099, -0.302), "accent", seg=10)                        # sight dot
    w.cyl(B, 0.008, 0.2, (0, 0.006, -0.18), "steel", seg=12)                         # ejector rod
    w.cyl(B, 0.011, 0.012, (0, 0.006, -0.285), "dark", seg=12)
    # frame
    w.box(B, (0.05, 0.088, 0.135), (0, 0.03, -0.01), "gunmetal", bevel=0.007)
    w.box(B, (0.044, 0.02, 0.155), (0, 0.084, 0.0), "gunmetal", bevel=0.005)
    w.box(B, (0.04, 0.012, 0.022), (0, 0.097, 0.066), "dark", bevel=0.002)          # rear sight
    w.box(B, (0.012, 0.006, 0.006), (0, 0.105, 0.066), "accent", bevel=0.0)
    for s in (-1, 1):
        w.box(B, (0.004, 0.05, 0.07), (s * 0.025, 0.012, 0.02), "dark", bevel=0.002)  # side plates
        w.cyl(B, 0.005, 0.004, (s * 0.0275, 0.03, 0.04), "steel", axis="x", seg=10, bevel=0)
        w.cyl(B, 0.005, 0.004, (s * 0.0275, -0.002, 0.0), "steel", axis="x", seg=10, bevel=0)
    w.box(B, (0.052, 0.032, 0.065), (0, -0.02, 0.07), "gunmetal", bevel=0.008)
    w.trigger_guard(B, (0, -0.033, 0.02), "gunmetal", w=0.01, r=0.025, t=0.006)
    w.box(B, (0.008, 0.032, 0.01), (0, -0.03, 0.02), "steel", rot=(-15, 0, 0), bevel=0.003)
    grip(w, B, (0, -0.077, 0.097), 18, "wood", inlay="wood_dark")
    w.cyl(B, 0.006, 0.05, _on((0, -0.077, 0.097), (0, 0.02, 0), 18), "steel", axis="x", seg=10)
    # cylinder (spins about Z)
    w.cyl(C, 0.045, 0.086, CP, "steel", seg=36, bevel=0.005)
    for i in range(6):
        a = i * TAU / 6
        w.box(C, (0.011, 0.012, 0.066), (CP[0] + math.cos(a) * 0.045, CP[1] + math.sin(a) * 0.045, CP[2]), "dark",
              rot=(0, 0, math.degrees(a)), bevel=0.002)
        b = a + 0.52
        w.cyl(C, 0.0085, 0.004, (CP[0] + math.cos(b) * 0.028, CP[1] + math.sin(b) * 0.028, CP[2] - 0.044), "accent", seg=10, bevel=0)
        w.cyl(C, 0.0095, 0.004, (CP[0] + math.cos(b) * 0.028, CP[1] + math.sin(b) * 0.028, CP[2] + 0.044), "brass", seg=10, bevel=0)
    w.cyl(C, 0.012, 0.1, CP, "dark", seg=12)
    # hammer (pivots back about X)
    w.box(H, (0.014, 0.045, 0.018), (HP[0], HP[1] + 0.018, HP[2]), "dark", bevel=0.004)
    w.box(H, (0.022, 0.01, 0.028), (HP[0], HP[1] + 0.041, HP[2] + 0.009), "steel", bevel=0.003)
    for k in range(3):
        w.box(H, (0.023, 0.002, 0.003), (HP[0], HP[1] + 0.046, HP[2] + k * 0.008), "black", bevel=0)
    # SHARPSHOOTER kit: scope + barrel shroud fins ("sharp" glow)
    w.box(S, (0.034, 0.03, 0.095), (0, 0.11, -0.02), "dark", bevel=0.006)
    w.cyl(S, 0.0135, 0.11, (0, 0.11, -0.02), "sharp", seg=14)
    w.ring(S, 0.016, 0.02, 0.006, (0, 0.11, -0.076), "steel")
    w.ring(S, 0.025, 0.034, 0.018, (0, 0.047, -0.29), "dark")
    for s in (-1, 1):
        w.box(S, (0.006, 0.05, 0.165), (s * 0.024, 0.047, -0.22), "sharp", bevel=0.002)
    # MARKSMAN kit: coin stack on the side
    for i in range(3):
        w.cyl(K, 0.016, 0.006, (-0.032 - i * 0.007, -0.002, 0.02), "brass", axis="x", seg=18, bevel=0.001)
    w.box(K, (0.006, 0.04, 0.04), (-0.029, -0.002, 0.02), "dark", bevel=0.002)
    return w


# ------------------------------------------------------------------ SHOTGUN
def shotgun():
    w = wl.Weapon("shotgun")
    B = w.group("Body")
    PP = (0, 0.005, -0.27)
    P = w.group("Pump", pivot=PP)
    CB = w.group("CoreBox")
    SK = w.group("SawKit")
    DP = (0, -0.055, -0.33)
    D = w.group("SawDisc", pivot=DP, parent="SawKit")
    # barrel, magazine tube, heat shield
    w.cyl(B, 0.026, 0.56, (0, 0.05, -0.3), "steel", seg=28)
    w.ring(B, 0.02, 0.033, 0.03, (0, 0.05, -0.57), "dark")
    w.cyl(B, 0.0205, 0.005, (0, 0.05, -0.583), "black", seg=18, bevel=0)
    w.cyl(B, 0.02, 0.42, (0, 0.005, -0.24), "gunmetal", seg=22)
    w.cyl(B, 0.022, 0.02, (0, 0.005, -0.455), "dark", r_front=0.018, seg=22)
    w.box(B, (0.02, 0.045, 0.04), (0, 0.028, -0.44), "gunmetal", bevel=0.005)
    w.sphere(B, 0.0065, (0, 0.082, -0.56), "brass", seg=10)
    w.box(B, (0.056, 0.02, 0.33), (0, 0.082, -0.3), "gunmetal", bevel=0.006)
    for k in range(6):
        w.box(B, (0.058, 0.006, 0.026), (0, 0.086, -0.17 - k * 0.05), "black", bevel=0)
    # receiver
    w.box(B, (0.068, 0.1, 0.2), (0, 0.03, -0.01), "gunmetal", bevel=0.009)
    w.box(B, (0.072, 0.03, 0.175), (0, 0.07, -0.01), "dark", bevel=0.006)
    w.box(B, (0.003, 0.034, 0.075), (0.0345, 0.035, -0.02), "black", bevel=0)       # ejection port
    w.cyl(B, 0.009, 0.03, (0.03, 0.036, -0.02), "shell", seg=12)                     # shell in the port
    w.box(B, (0.003, 0.028, 0.12), (-0.0345, 0.022, -0.01), "dark", bevel=0.001)
    for z in (0.06, -0.07):
        w.cyl(B, 0.008, 0.074, (0, -0.005, z), "steel", axis="x", seg=12)
    w.trigger_guard(B, (0, -0.038, 0.05), "gunmetal", w=0.012, r=0.027, t=0.007)
    w.box(B, (0.01, 0.036, 0.012), (0, -0.035, 0.05), "steel", rot=(-15, 0, 0), bevel=0.003)
    grip(w, B, (0, -0.082, 0.122), 22, "poly", size=(0.046, 0.12, 0.056), inlay="rubber", cap="dark")
    # skeletal stock
    w.box(B, (0.03, 0.032, 0.2), (0, 0.04, 0.19), "gunmetal", bevel=0.007)
    w.box(B, (0.03, 0.03, 0.22), (0, -0.04, 0.2), "gunmetal", rot=(-12, 0, 0), bevel=0.007)
    w.box(B, (0.034, 0.05, 0.05), (0, 0.065, 0.24), "poly", bevel=0.01)              # cheek rest
    w.box(B, (0.052, 0.145, 0.032), (0, -0.005, 0.31), "rubber", bevel=0.012)
    for k in range(4):
        w.box(B, (0.054, 0.004, 0.034), (0, -0.05 + k * 0.03, 0.31), "black", bevel=0)
    # CORE variant: glowing core window
    w.box(CB, (0.074, 0.022, 0.05), (0, 0.035, -0.02), "core", bevel=0.003)
    # pump (slides along Z)
    w.cyl(P, 0.034, 0.165, PP, "poly", seg=22, bevel=0.006)
    for i in range(5):
        w.ring(P, 0.031, 0.0375, 0.012, (PP[0], PP[1], PP[2] - 0.06 + i * 0.03), "rubber")
    w.box(P, (0.02, 0.012, 0.14), (PP[0], PP[1] + 0.034, PP[2]), "dark", bevel=0.003)
    # SAWBLADE variant: under-barrel launcher with a spinning disc
    w.box(SK, (0.05, 0.032, 0.18), (0, -0.035, -0.2), "dark", bevel=0.007)
    w.box(SK, (0.074, 0.022, 0.05), (0, 0.035, -0.02), "saw_glow", bevel=0.003)
    w.box(SK, (0.008, 0.07, 0.08), (0.03, -0.055, -0.3), "dark", bevel=0.003)        # blade guard
    # disc built FLAT (axis = local Y); the game rotates the node 90 deg about Z so it stands upright
    w.cyl(D, 0.06, 0.007, DP, "steel", axis="y", seg=32, bevel=0.001)
    for i in range(10):
        a = i * TAU / 10
        w.wedge(D, (0.02, 0.008, 0.016), (DP[0] + math.cos(a) * 0.064, DP[1], DP[2] + math.sin(a) * 0.064), "steel",
                rot=(0, -math.degrees(a) + 45, 0), bevel=0.001)
    w.cyl(D, 0.018, 0.014, DP, "saw_glow", axis="y", seg=14)
    return w


# ------------------------------------------------------------------ MINIGUN
def minigun():
    w = wl.Weapon("minigun")
    B = w.group("Body")
    BP = (0, 0.025, -0.16)
    R = w.group("Barrels", pivot=BP)
    L = w.group("Belt")
    HK = w.group("HeatKit")
    # receiver
    w.box(B, (0.1, 0.11, 0.24), (0, 0.02, -0.02), "tan", bevel=0.012)
    w.box(B, (0.104, 0.02, 0.2), (0, 0.085, -0.02), "gunmetal", bevel=0.006)
    for s in (-1, 1):
        w.box(B, (0.004, 0.06, 0.12), (s * 0.051, 0.0, 0.02), "dark", bevel=0.002)
        for k in range(4):
            w.cyl(B, 0.004, 0.004, (s * 0.0535, 0.045 - (k % 2) * 0.09, -0.12 + (k // 2) * 0.2), "steel", axis="x", seg=8, bevel=0)
    for i in range(3):
        w.box(B, (0.106, 0.008, 0.03), (0, 0.05 - i * 0.025, -0.08), "accent", bevel=0.001)
    # motor with cooling fins
    w.box(B, (0.09, 0.09, 0.1), (0, 0.0, 0.13), "dark", bevel=0.01)
    for k in range(5):
        w.box(B, (0.096, 0.096, 0.006), (0, 0.0, 0.095 + k * 0.018), "gunmetal", bevel=0.003)
    w.cyl(B, 0.035, 0.05, (0, 0.0, 0.2), "gunmetal", seg=20)
    w.cyl(B, 0.022, 0.012, (0, 0.0, 0.228), "accent", seg=16, bevel=0)
    # ammo box + feed chute
    w.box(B, (0.08, 0.1, 0.12), (-0.1, -0.04, 0.0), "olive", bevel=0.008)
    w.box(B, (0.084, 0.012, 0.124), (-0.1, 0.012, 0.0), "dark", bevel=0.003)
    w.box(B, (0.02, 0.03, 0.012), (-0.1, -0.03, -0.062), "steel", bevel=0.003)       # latch
    w.box(B, (0.03, 0.03, 0.05), (-0.06, 0.02, -0.03), "dark", rot=(0, 0, 30), bevel=0.004)
    # carry handle
    w.box(B, (0.022, 0.018, 0.15), (0, 0.15, -0.02), "rubber", bevel=0.007)
    for z in (-0.08, 0.04):
        w.box(B, (0.016, 0.06, 0.016), (0, 0.12, z), "dark", bevel=0.004)
    grip(w, B, (0, -0.08, 0.09), 18, "rubber", inlay="black", cap="dark")
    # barrels (spin about Z)
    for i in range(6):
        a = i * TAU / 6
        w.cyl(R, 0.011, 0.31, (BP[0] + math.cos(a) * 0.034, BP[1] + math.sin(a) * 0.034, BP[2] - 0.13), "steel", seg=12)
        w.cyl(R, 0.006, 0.004, (BP[0] + math.cos(a) * 0.034, BP[1] + math.sin(a) * 0.034, BP[2] - 0.286), "black", seg=10, bevel=0)
    w.cyl(R, 0.015, 0.33, (BP[0], BP[1], BP[2] - 0.13), "dark", seg=12)
    for z, r in ((-0.02, 0.054), (-0.16, 0.05), (-0.27, 0.052)):
        w.ring(R, 0.04, r, 0.014, (BP[0], BP[1], BP[2] + z), "gunmetal")
    w.cyl(R, 0.05, 0.03, (BP[0], BP[1], BP[2] + 0.01), "dark", seg=24)               # rotor hub
    # ammo belt (bobs)
    for i in range(7):
        a = i / 6.0
        w.cyl(L, 0.006, 0.03, (-0.07 + a * 0.05, 0.01 + math.sin(a * math.pi) * 0.03, -0.04 + a * 0.02), "shell", axis="x", seg=8)
    # HEAT variant: glowing fins on both sides
    for s in (-1, 1):
        for i in range(5):
            w.box(HK, (0.012, 0.08, 0.02), (s * 0.058, 0.025, -0.11 + i * 0.03), "heat", bevel=0.002)
    return w


# ------------------------------------------------------------------ RAILCANNON
def railcannon():
    w = wl.Weapon("railcannon")
    B = w.group("Body")
    MP = (0.043, 0.04, -0.08)
    M = w.group("Meter", pivot=MP)
    T = w.group("TeslaKit")
    # body
    w.box(B, (0.08, 0.09, 0.34), (0, 0.03, -0.08), "white", bevel=0.012)
    w.box(B, (0.084, 0.026, 0.3), (0, -0.02, -0.08), "dark", bevel=0.006)
    w.box(B, (0.05, 0.032, 0.12), (0, 0.09, 0.0), "gunmetal", bevel=0.007)
    w.box(B, (0.03, 0.022, 0.06), (0, 0.1, -0.06), "lens", bevel=0.004)
    w.box(B, (0.086, 0.004, 0.25), (0, 0.06, -0.1), "black", bevel=0)               # panel line
    # rails + coils + front prongs
    w.box(B, (0.05, 0.022, 0.39), (0, 0.085, -0.38), "steel", bevel=0.005)
    w.box(B, (0.05, 0.022, 0.39), (0, -0.02, -0.38), "steel", bevel=0.005)
    for i in range(5):
        z = -0.25 - i * 0.065
        w.ring(B, 0.05, 0.064, 0.014, (0, 0.032, z), "coil", seg=32)
        w.ring(B, 0.064, 0.068, 0.02, (0, 0.032, z), "dark", seg=32)
        w.box(B, (0.016, 0.12, 0.016), (0, 0.032, z), "gunmetal", bevel=0.003)
    for s in (-1, 1):
        w.box(B, (0.012, 0.13, 0.04), (s * 0.028, 0.032, -0.565), "gunmetal", bevel=0.004)
        w.wedge(B, (0.012, 0.03, 0.05), (s * 0.028, 0.105, -0.56), "dark")
    # power core (glows with charge) + end caps
    w.cyl(B, 0.022, 0.07, (0, 0.035, 0.11), "core", axis="x", seg=20)
    for s in (-1, 1):
        w.cyl(B, 0.029, 0.012, (s * 0.041, 0.035, 0.11), "dark", axis="x", seg=20)
    w.box(B, (0.012, 0.055, 0.085), (0, 0.035, 0.11), "gunmetal", bevel=0.004)
    w.box(B, (0.004, 0.022, 0.205), (0.042, 0.04, -0.08), "dark", bevel=0.001)       # meter slot
    for i in range(4):
        w.box(B, (0.088, 0.008, 0.02), (0, 0.0, 0.02 + i * 0.03), "dark", bevel=0.002)
    grip(w, B, (0, -0.08, 0.06), 18, "rubber", inlay="black", cap="dark")
    w.trigger_guard(B, (0, -0.04, -0.01), "gunmetal", w=0.01, r=0.025, t=0.006)
    w.box(B, (0.008, 0.03, 0.01), (0, -0.035, -0.01), "steel", rot=(-15, 0, 0), bevel=0.003)
    w.box(B, (0.04, 0.05, 0.16), (0, 0.0, 0.25), "white", bevel=0.01)
    w.box(B, (0.052, 0.115, 0.032), (0, -0.01, 0.34), "rubber", bevel=0.011)
    # charge meter (scaled along Z by the game)
    w.box(M, (0.006, 0.014, 0.19), MP, "meter", bevel=0.001)
    # TESLA variant: probes + top sphere
    for s in (-1, 1):
        w.box(T, (0.012, 0.012, 0.16), (s * 0.04, 0.03, -0.55), "steel", bevel=0.003)
        w.sphere(T, 0.018, (s * 0.04, 0.03, -0.63), "tesla", seg=14)
    w.sphere(T, 0.035, (0, 0.1, -0.05), "tesla", seg=18)
    w.ring(T, 0.03, 0.04, 0.008, (0, 0.1, -0.05), "copper", axis="y")
    return w


# ------------------------------------------------------------------ ROCKET LAUNCHER
def rocket_launcher():
    w = wl.Weapon("rocket_launcher")
    T = w.group("Tube")
    LP = (0, 0.06, -0.5)
    L = w.group("Loaded", pivot=LP, parent="Tube")
    B = w.group("Body")
    K = w.group("BallKit")
    y = 0.06
    w.cyl(T, 0.055, 0.56, (0, y, -0.22), "olive", seg=32)
    w.cyl(T, 0.05, 0.004, (0, y, -0.501), "black", seg=24, bevel=0)                  # bore
    w.ring(T, 0.052, 0.075, 0.03, (0, y, -0.495), "gunmetal", seg=32)
    w.ring(T, 0.052, 0.067, 0.022, (0, y, 0.05), "gunmetal", seg=32)
    w.cyl(T, 0.064, 0.045, (0, y, 0.075), "dark", r_front=0.055, seg=32)             # exhaust bell
    w.ring(T, 0.05, 0.064, 0.004, (0, y, 0.098), "black", seg=32)
    for i in range(3):
        w.ring(T, 0.054, 0.0605, 0.012, (0, y, -0.38 + i * 0.16), "dark", seg=32)
    w.ring(T, 0.054, 0.0625, 0.014, (0, y, -0.08), "band", seg=32)
    for i in range(4):                                                               # warning stripes
        w.box(T, (0.004, 0.012, 0.03), (0.055, y + 0.03, -0.3 + i * 0.024), "red" if i % 2 == 0 else "rocket_white", rot=(0, 0, 25), bevel=0)
    # sight
    w.box(T, (0.03, 0.045, 0.09), (-0.055, 0.12, -0.12), "gunmetal", bevel=0.006)
    w.cyl(T, 0.016, 0.105, (-0.055, 0.152, -0.12), "dark", seg=16)
    w.cyl(T, 0.013, 0.004, (-0.055, 0.152, -0.174), "lamp_red", seg=14, bevel=0)
    w.ring(T, 0.016, 0.019, 0.01, (-0.055, 0.152, -0.168), "steel")
    # loaded rocket (slides out of the front)
    w.cyl(L, 0.042, 0.1, (LP[0], LP[1], LP[2] + 0.03), "rocket_white", seg=18)
    w.cyl(L, 0.042, 0.1, (LP[0], LP[1], LP[2] - 0.07), "red", r_front=0.004, seg=18, bevel=0)
    w.ring(L, 0.04, 0.043, 0.008, (LP[0], LP[1], LP[2] - 0.018), "dark", seg=18)
    # grips + trigger
    w.box(B, (0.05, 0.05, 0.16), (0, -0.005, -0.02), "gunmetal", bevel=0.008)
    grip(w, B, (0, -0.08, 0.02), 15, "rubber", inlay="black", cap="dark")
    w.trigger_guard(B, (0, -0.033, -0.05), "gunmetal", w=0.01, r=0.025, t=0.006)
    w.box(B, (0.008, 0.03, 0.01), (0, -0.03, -0.05), "steel", rot=(-15, 0, 0), bevel=0.003)
    w.box(B, (0.042, 0.095, 0.042), (0, -0.04, -0.28), "rubber", rot=(-10, 0, 0), bevel=0.01)
    w.box(B, (0.03, 0.02, 0.06), (0, 0.0, -0.28), "gunmetal", bevel=0.005)
    # CANNONBALL variant: under-tube launcher
    w.cyl(K, 0.045, 0.3, (0, -0.06, -0.33), "dark", seg=24)
    w.ring(K, 0.045, 0.059, 0.016, (0, -0.06, -0.48), "ball_ring", seg=24)
    w.sphere(K, 0.04, (0, -0.06, -0.47), "black", seg=18)
    for z in (-0.25, -0.4):
        w.ring(K, 0.045, 0.05, 0.01, (0, -0.06, z), "gunmetal", seg=24)
    return w


PREVIEW_CENTER = {"revolver": (0, 0.02, -0.1), "shotgun": (0, 0.02, -0.13), "minigun": (0, 0.03, -0.12),
                  "railcannon": (0, 0.03, -0.13), "rocket_launcher": (0, 0.03, -0.2)}

BUILDERS = {"revolver": revolver, "shotgun": shotgun, "minigun": minigun, "railcannon": railcannon,
            "rocket_launcher": rocket_launcher}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    preview = "--preview" in sys.argv
    names = args or list(BUILDERS)
    for n in names:
        wl.reset()
        BUILDERS[n]().export(os.path.abspath(os.path.join(OUT, n + ".glb")))
        if preview:
            wl.render_preview("/tmp/prev_%s.png" % n, objs_center=PREVIEW_CENTER.get(n, (0, 0.02, -0.12)))
