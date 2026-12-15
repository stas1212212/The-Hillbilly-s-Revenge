extends RefCounted

const CAPS = {"heal": 5, "ward": 3}
var bag := {"heal": 2, "ward": 0}
var hp := 100
var xp := 0
var shield := 0
var energy := 100.0
var level: int:
	get: return 1 + xp / 3
var maximum: int:
	get: return 100 + 15 * (level - 1)
var power: int:
	get: return 24 + 6 * (level - 1)

func reward():
	xp += 1
	if xp % 3 == 0:
		hp += 15

func hurt(amount: int):
	var blocked := mini(shield, amount)
	shield -= blocked
	hp = maxi(0, hp - amount + blocked)

func collect(item: String) -> bool:
	if not CAPS.has(item) or bag[item] >= CAPS[item]:
		return false
	bag[item] += 1
	return true

func use(item: String) -> bool:
	if hp <= 0 or bag.get(item, 0) <= 0:
		return false
	if item == "heal" and hp < maximum:
		hp = mini(maximum, hp + 40)
	elif item == "ward" and shield == 0:
		shield = 30
	else:
		return false
	bag[item] -= 1
	return true
