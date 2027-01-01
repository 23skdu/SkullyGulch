class_name DeathRules
extends RefCounted

## Pure respawn-penalty rules. Dying is never free: Skully drops a
## quarter of his carried bounty (capped, so a rich late-game run is
## not wiped out by one mistake) and the death is counted on
## GameState. Healing back to full is handled by the respawn itself;
## this module only decides what death costs.

const PENALTY_DIVISOR: int = 4
const PENALTY_CAP: int = 50


static func penalty_for_bounty(bounty: int) -> int:
	if bounty <= 0:
		return 0
	return mini(PENALTY_CAP, maxi(1, bounty / PENALTY_DIVISOR))
