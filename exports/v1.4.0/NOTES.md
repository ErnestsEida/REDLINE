# REDLINE 1.4.0-alpha

## Fixes
- **Co-op stats are individual.** Every peer sees every enemy die, but only the killer now gets the kill count, style, score, multikill / slow-mo credit, ARSENAL streak, kill marker and lifetime kill. The run-over team table shows each player's real numbers. (New net test: `net_stats`.)
- **Enemies climb out of sunken areas.** Ground enemies that keep walking into a ledge hop up it (up to ~2.4 m), and when the player is just above them but the walkway goes the long way round, they head straight for the wall and climb it. Fixes mobs stuck in the Metro Terminal track beds. (New test: `nav_escape` on Metro Terminal.)

Protocol: `redline-1.4.0` (co-op needs everyone on 1.4.0).
