# REDLINE 1.5.0-alpha

## 5 new bosses (10 total)
- **The Executioner** (round 10): dash-cleave chains (2–4 telegraphed charges), parryable thrown axe (3 in phase 3), close-range chop, guillotine lines of blades (3 fanned lines from phase 2).
- **The Pestilent** (round 20): gas vials that leave poison clouds (overlapping clouds don't stack), censer swing, smoke teleport, raises ghouls in phase 2, 5-vial fans in phase 3.
- **The Iron Colossus** (round 30): triple shockwave stomp, shoulder-mortar barrage around every player, spinning waist-high sweep laser (jump it; two beams in phase 3).
- **The Devourer** (round 40): burrows (no hitboxes or collision while underground), hunts with a dust trail, erupts under the player and throws them up, acid fans; two erupts per dive from phase 2.
- **The Tempest** (round 50): flies and circles above the arena, parryable storm orbs, lightning-field grids (plus a closing ring in phase 3), telegraphed dive; comes in low when it loses sight of you.

## Boss cycle
mirror 5 · executioner 10 · brute king 15 · pestilent 20 · high priest 25 · colossus 30 · broodmother 35 · devourer 40 · archon 45 · tempest 50, then it repeats. Beaten bosses still come back in later rounds.

All new bosses work in co-op: the host runs the AI, and telegraphs, clouds, lasers and blades are shown on every player's screen. New tests: `bosses_new`, `net_bosses_new`.

Protocol: `redline-1.5.0` (co-op needs everyone on 1.5.0).
