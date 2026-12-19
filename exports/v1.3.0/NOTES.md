# REDLINE Alpha 1.3.0

## 5 new maps (10 in the rotation)
NEON DISTRICT (night city grid, alleys for wall-jumps, rooftop bridges), JUNGLE TEMPLE (stepped pyramid,
colonnades, canopy trees), METRO TERMINAL (underground station, track beds = speed lanes, parked trains),
RED CANYON (mesas, slot canyons, high rail bridge), ORBITAL HANGAR (dropships, catwalks, control tower).

## Events in stages
I r16-20: one mild event | II r21-25: one from all | III r26-30: two (one harsh) | IV r31+: three (one harsh);
harsh events get stronger each stage. New: ACID RAIN, QUAKE, MINEFIELD, BLACKOUT, ELITE SURGE, FRENZY.

## Movement: keep and stack speed
- Running forward keeps momentum on the ground; 0.12 s no-friction landing window (bunny hops).
- Dash redirects speed instead of resetting it; dash-jump keeps it.
- Slam storage: pre-slam speed comes back on the slam bounce (or slam-slide).
- Downhill slides accelerate.
- Wall jumps keep all speed along the wall, push off toward where you look, catch walls more easily and
  refill on grapple / slam bounce.
- TECH CHAIN: wall jump / slide-jump / dash-jump / slam bounce / grapple hop within 1.2 s of each other
  stack +2.5 m/s per step (HUD shows CHAIN xN). Soft cap 45 -> 75 m/s (bleeds above), hard cap 110.

## UI
- Every upgrade card has an icon (on the card screen and in the HUD row above your health, with the stack
  count in the corner).
- Fix: power-up timers no longer overlap the character power bar.
