class_name StreetRules
extends RefCounted

static func tolerance(reputation: int) -> float:
	return lerpf(0.055, 0.145, clampf(reputation / 100.0, 0.0, 1.0))

static func opponent_cheat_chance(reputation: int) -> float:
	return lerpf(0.55, 0.15, clampf(reputation / 100.0, 0.0, 1.0))

static func honest_reward(won: bool, cheated: bool, accused_falsely: bool) -> int:
	if cheated or accused_falsely:
		return 0
	return 3 if won else 1
