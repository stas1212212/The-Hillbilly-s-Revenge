extends RefCounted

const Hero = preload("res://core/hero.gd")
const PATH = "user://ritual_v1.save"

static func write(data: Dictionary, path := PATH) -> bool:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_var(data)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(path + ".tmp", path) == OK

static func within(value, low, high) -> bool:
	return value is int and value >= low and value <= high

static func point(value) -> bool:
	return value is Vector2 and value.is_finite() and value == value.clamp(Vector2(26,86), Vector2(1126,584))

static func read(path := PATH) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() < 8 or file.get_length() > 65536:
		return {}
	var d = file.get_var(false)
	if not d is Dictionary or not within(d.get("version"),1,1):
		return {}
	if not within(d.get("wave"),1,3) or not within(d.get("xp"),0,11):
		return {}
	var hero := Hero.new()
	hero.xp = d.xp
	if not within(d.get("hp"),1,hero.maximum) or not within(d.get("shield"),0,30):
		return {}
	if not point(d.get("pos")) or not within(d.get("energy"),0,100):
		return {}
	for key in Hero.CAPS:
		if not within(d.get(key),0,Hero.CAPS[key]):
			return {}
	if not d.get("foes") is Array or not d.get("drops") is Array:
		return {}
	if d.foes.is_empty() or d.foes.size() > d.wave + 2 or d.drops.size() > 12:
		return {}
	if d.xp + d.foes.size() != [0,3,7,12][d.wave]:
		return {}
	for f in d.foes:
		if not f is Array or f.size()!=3 or not point(f[0]) or not f[1] is bool:
			return {}
		if not within(f[2],1,112 if f[1] else 48):
			return {}
	for drop in d.drops:
		if not drop is Array or drop.size()!=2 or not point(drop[0]) or not Hero.CAPS.has(drop[1]):
			return {}
	return d
