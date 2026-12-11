# REDLINE Alpha 0.5.0

## New maps
- DROWNED CITY (144 x 144 m): flooded city blocks, outside ramps to the roofs, rooftop bridges,
  two acid canals with bridges, raised fountain plaza. Layouts: STREETS / BARRICADES / TOWERS / RUBBLE.
- SKY TEMPLE (176 x 176 m): octagonal terrace + altar, four causeways to sanctums (0/4/8/4 m high),
  four floating shrines (jump pads), bottomless cloud sea that throws you back up.
  Layouts: SANCTUM / STAIRWAY / ISLES / SPIRES.

## Random rotation
- Map order is shuffled per run (from the run seed: co-op peers and daily runs agree).
- Each loop visits every map once; a new loop never starts on the map the last one ended on.

## Map events (round 16+, two from round 26)
- ROCKFALL: telegraphed red rings, rocks drop (22 dmg to players, 45 to enemies).
- ENCHANTING RAYS: two roaming golden light columns: inside = 1.5x damage + 6 HP/s.
- HELLFIRE BEAMS: three red sky lasers sweep the arena (burn players and enemies).
- BLOOD MOON: red sky, enemies +20% speed, kill heal x2.
- LOW GRAVITY: gravity 55%.
Events end when the round is cleared. Protocol: redline-0.5.0.
