extends SceneTree

const Save = preload("res://core/save.gd")
const PATH = "user://test-only.save"
var failures := 0
var checks := 0

func check(condition: bool, title: String):
	checks += 1
	if not condition:
		failures += 1
		push_error(title)

func _initialize():
	call_deferred("run")

func key(code):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	current_scene._unhandled_key_input(event)

func run():
	change_scene_to_file("res://menu.tscn")
	await scene_changed
	current_scene.get_node("Node2D/Play").pressed.emit()
	await scene_changed
	var game = current_scene
	var p = game.player
	var s = p.stats
	check(game.foes.size()==3, "Play")
	Input.action_press("right")
	await physics_frame
	await physics_frame
	check(p.position.x > 576,"move")
	Input.action_press("dash")
	await physics_frame
	await physics_frame
	check(p.dash > 0 and s.energy < 75,"dash")
	Input.action_release("dash")
	Input.action_release("right")
	p.hit(20)
	check(s.hp==100,"dash immunity")
	key(KEY_I)
	var pos = p.position
	var frozen = game.foes[0].position
	await physics_frame
	check(game.inventory and p.position==pos and game.foes[0].position==frozen,"pause")
	check(not s.use("heal") and s.bag.heal==2,"no waste")
	s.hurt(55)
	key(KEY_1)
	check(s.hp==85 and s.bag.heal==1,"heal")
	for i in 4:
		s.collect("ward")
	check(s.bag.ward==3,"stack limit")
	key(KEY_2)
	s.hurt(35)
	check(s.hp==80 and s.shield==0,"shield")
	key(KEY_I)
	p.dash = 0
	p.immunity = 0
	var foe = game.foes[0]
	foe.position = p.position + Vector2(45,0)
	game.foes[1].position = p.position - Vector2(45,0)
	p.strike(game.foes)
	p.strike(game.foes)
	check(foe.hp==24 and game.foes[1].hp==48,"direction and cooldown")
	game.drops.append([Vector2(50,110),"heal"])
	var data = game.snapshot()
	check(Save.write({"version":2},PATH) and Save.read(PATH).is_empty(),"unknown version")
	var broken := FileAccess.open(PATH, FileAccess.WRITE)
	broken.store_8(5)
	broken.close()
	check(Save.read(PATH).is_empty(),"truncated save")
	check(Save.write(data,PATH) and Save.read(PATH)==data,"save roundtrip")
	data.hp = -1
	Save.write(data,PATH)
	check(Save.read(PATH).is_empty(),"invalid health")
	data.hp = 80
	data.foes[0][0] = Vector2(INF,0)
	Save.write(data,PATH)
	check(Save.read(PATH).is_empty(),"invalid location")
	data = game.snapshot()
	Save.write(data,PATH)
	s.hurt(100)
	await physics_frame
	await physics_frame
	check(game.ending!="","defeat")
	game.restore(Save.read(PATH))
	check(game.snapshot()==data and game.ending=="","restore")
	await process_frame
	for i in 100:
		await physics_frame
	check(game.player.stats.hp<80,"AI attack")
	game.restore(data)
	game.player.position = Vector2(26,86)
	await physics_frame
	check(game.player.position.x >= 26, "arena bounds")
	game.restore(data)
	for i in 2600:
		await physics_frame
		if game.ending!="":
			break
		p = game.player
		var closest = game.foes[0]
		for enemy in game.foes:
			if p.position.distance_to(enemy.position)<p.position.distance_to(closest.position):
				closest = enemy
		p.facing = p.position.direction_to(closest.position)
		if p.position.distance_to(closest.position)<95:
			p.strike(game.foes)
		if p.stats.hp < p.stats.maximum-35:
			p.stats.use("heal")
	check(game.foes.is_empty() and game.wave==3 and game.ending!="","victory")
	check(game.player.stats.level==5 and game.player.stats.maximum==160,"level progression")
	key(KEY_ESCAPE)
	await scene_changed
	check(current_scene.name=="Menu","menu return")
	DirAccess.remove_absolute(PATH)
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
