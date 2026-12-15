extends Node2D

const Player = preload("res://core/player.gd")
const Enemy = preload("res://core/enemy.gd")
const Save = preload("res://core/save.gd")
const KEYS = {"left":[KEY_A,KEY_LEFT], "right":[KEY_D,KEY_RIGHT],
	"up":[KEY_W,KEY_UP], "down":[KEY_S,KEY_DOWN], "strike":[KEY_SPACE], "dash":[KEY_SHIFT]}
var player := Player.new()
var foes := []
var drops := []
var wave := 1
var inventory := false
var ending := ""
var hud := Label.new()
var panel := Label.new()
var notice := Label.new()
var remaining := 0.0

func _ready():
	for action in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for code in KEYS[action]:
				var event := InputEventKey.new()
				event.physical_keycode = code
				InputMap.action_add_event(action,event)
	$Node2D/AnimatedSprite2D.play()
	$Node2D.modulate = Color(0.42,0.42,0.52)
	$Node2D.z_index = -1
	add_child(player)
	player.position = Vector2(576,324)
	start_wave()
	var layer := CanvasLayer.new()
	add_child(layer)
	for label in [hud,panel,notice,Label.new()]:
		layer.add_child(label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size.x = 1152
		label.add_theme_font_size_override("font_size",18)
		label.add_theme_constant_override("outline_size",6)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.position.y = 14
	panel.position.y = 240
	panel.add_theme_font_size_override("font_size",26)
	notice.position.y = 555
	var help = layer.get_child(3)
	help.position.y = 605
	help.text = "WASD / стрілки   •   ЛКМ / пробіл — удар   •   Shift — ривок   •   I — речі   •   F5 / F9 — запис / читання   •   Esc — меню"
	refresh()

func start_wave():
	var slots := []
	for i in 8:
		var angle := TAU * i / 8
		var spawn := Vector2(576,324) + Vector2(cos(angle)*490,sin(angle)*230)
		if spawn.distance_to(player.position) >= 180:
			slots.append(spawn)
	for i in range(wave+2):
		var index := floori(float(i * slots.size()) / (wave+2))
		spawn_enemy(slots[index], i < wave-1)

func spawn_enemy(pos: Vector2, heavy: bool):
	var foe := Enemy.new(heavy)
	foe.position = pos
	add_child(foe)
	foes.append(foe)

func _physics_process(dt):
	remaining -= dt
	notice.visible = remaining > 0
	if inventory or ending != "":
		return
	player.tick(dt, foes)
	for foe in foes.duplicate():
		if foe.hp <= 0:
			player.stats.reward()
			drops.append([foe.position, "ward" if foe.heavy else "heal"])
			foes.erase(foe)
			foe.queue_free()
		else:
			foe.tick(dt,player)
	for item in drops.duplicate():
		if player.position.distance_to(item[0]) < 34 and player.stats.collect(item[1]):
			drops.erase(item)
	if player.stats.hp <= 0:
		ending = "Книга поглинула тебе"
	elif foes.is_empty():
		if wave == 3:
			ending = "Печатку відновлено • Перемога"
		else:
			wave += 1
			start_wave()
	refresh()
	queue_redraw()

func _draw():
	for item in drops:
		var p: Vector2 = item[0]
		var color := Color.GREEN_YELLOW if item[1] == "heal" else Color.SKY_BLUE
		draw_circle(p,11,color)
		draw_string(ThemeDB.fallback_font,p+Vector2(-5,5),"+" if item[1]=="heal" else "◇",0,-1,16,Color.BLACK)

func refresh():
	var s = player.stats
	hud.text = "Хвиля %d/3    •    Здоров’я %d/%d    •    Захист %d    •    Сили %d    •    Рівень %d    •    Удар %d    •    Досвід %d/3" % [
		wave,s.hp,s.maximum,s.shield,s.energy,s.level,s.power,s.xp%3]
	panel.text = ""
	if inventory:
		panel.text = "Інвентар  •  Пауза\n1   Зілля (+40 здоров’я)   %d/5\n2   Оберіг (+30 захисту)   %d/3\nI — повернутися" % [s.bag.heal,s.bag.ward]
	if ending != "":
		panel.text = ending + "\nR — спочатку     F9 — завантажити     Esc — меню"

func _unhandled_key_input(event):
	if not event.pressed or event.echo:
		return
	var key = event.physical_keycode
	if key == KEY_ESCAPE:
		if inventory:
			inventory = false
		else:
			get_tree().change_scene_to_file("res://menu.tscn")
			return
	elif key == KEY_F9:
		var data := Save.read()
		if not data.is_empty():
			restore(data)
		message("Відновлено" if data else "Немає справного збереження")
	elif ending != "":
		if key == KEY_R:
			get_tree().reload_current_scene()
		return
	elif key == KEY_F5:
		message("Збережено" if Save.write(snapshot()) else "Помилка запису")
	elif key == KEY_I:
		inventory = not inventory
	elif key in [KEY_1,KEY_2]:
		if not player.stats.use("heal" if key == KEY_1 else "ward"):
			message("Предмет відсутній або ефект уже повний")
	refresh()

func message(value: String):
	notice.text = value
	remaining = 2

func snapshot() -> Dictionary:
	var s = player.stats
	var enemies := []
	for foe in foes:
		enemies.append([foe.position,foe.heavy,foe.hp])
	return {"version":1,"wave":wave,"pos":player.position,"hp":s.hp,"energy":roundi(s.energy),
		"xp":s.xp,"shield":s.shield,"heal":s.bag.heal,"ward":s.bag.ward,"drops":drops.duplicate(true),"foes":enemies}

func restore(data: Dictionary):
	for foe in foes:
		foe.queue_free()
	foes.clear()
	player.queue_free()
	player = Player.new()
	add_child(player)
	player.position = data.pos
	var s = player.stats
	s.hp = data.hp
	s.xp = data.xp
	s.shield = data.shield
	s.energy = data.energy
	s.bag = {"heal":data.heal,"ward":data.ward}
	wave = data.wave
	drops = data.drops.duplicate(true)
	for f in data.foes:
		spawn_enemy(f[0],f[1])
		foes.back().hp = f[2]
	ending = ""
	inventory = false
	refresh()
	queue_redraw()
