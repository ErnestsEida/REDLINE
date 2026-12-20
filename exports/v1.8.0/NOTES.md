# REDLINE 1.8.0-alpha: build strategy update

This update makes builds strategic and keeps every weapon useful into the late game.

## Upgrades
- **Spring Heels** (jump) now gives +100% / +150% / +200% / +300% by rarity (max 3 stacks). The old values were too small to feel. Jump velocity still scales with sqrt(1 + bonus), so +100% means about 1.41× the jump speed and 2× the height.
- **Build archetypes:** every card carries one or more tags: Precision, Spray, Demolition, Blood, Mobility, Arcane, Guardian or Arsenal. The upgrade card shows its tags and how many cards of each you own.
  - **Offer weighting:** each tag you own raises the card's chance by +25% per owned card, up to 6 cards (+150%).
  - **Weapon spread:** a weapon card is offered more when you own few cards for that weapon: ×1.8 / (1 + 0.6 × owned). This keeps the other guns coming up.
- **New Arsenal cards** reward switching weapons:
  - **Quickswap** (rare, ×3): +15% damage per stack for 2.5 s after a swap.
  - **Combo Breaker** (epic): +35% damage when the hit is from a different weapon than your last hit.
  - **Full Armory** (epic): +5% damage and +4% fire rate per unlocked weapon.

## New weapon cards
- **Revolver:**
  - **Deadeye:** headshots ×2 and refund a coin.
  - **Marked Coins:** ricochet targets take +40% from everything for 4 s.
  - **Akimbo:** a twin shot for 60%.
- **Shotgun:**
  - **Dragon's Breath:** pellets burn, 20% over 3 ticks.
  - **Double Barrel:** a 65% second blast 0.13 s later.
  - **Kickback:** recoil push, ×1.5 point-blank under 5 m.
- **Railcannon:**
  - **Overcharge** (×2): +40% damage, plus +25% per enemy pierced.
  - **Feedback Loop:** each kill cuts the recharge by 35%.
  - **Aftershock:** the beam line zaps nearby enemies for 2.5 s.

## Stats sheet
- Hold **TAB** for the character sheet:
  - Survival: health, blood heal, drink radius, ranged healing, kill heal, lifesteal, parry heal, hard damage, damage taken, second winds.
  - Power: charge, cost, duration.
  - Offense: damage, fire rate, crits, explosions, pellets, coins, punch.
  - Weapon cards per weapon.
  - Movement and misc: speed, jump, dash, wall jumps, luck, style gain, rerolls.
  - Build archetypes and special cards.
- The practice spawn panel moved from Tab to **P**. Both keys can be rebound.

## Powers
- **Power cost scales with the round:** base × (1 + 0.04 × (round − 1)), capped at ×4. For example, Gigantism costs 170 at round 1 and 340 at round 26.
- **8th power, DOPPELGANGER** (12 s, cost 200):
  - Two translucent twins stand beside you.
  - Every hit you land (not procs) is echoed by both for 50% each.
  - You take 30% less damage.
  - Twin shots are visible to the whole team.

## Tests
- New suite `build18`.
- Regression suites passed: upgrades, powers, weapons, weapons3, meta, net_powers, net_combat2.
