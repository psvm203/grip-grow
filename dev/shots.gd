extends Node
## 게임의 여러 장면을 찍어 그림으로 저장한다(화면 확인용). 실제 저장 파일은 건드리지 않는다.
##   godot --path . res://dev/shots.tscn -- out=폴더 shop=0 only=walk,claw

var out := "user://shots"
var shop := 0
var only: PackedStringArray = []
var progress := 0.0
var main: Node


func _ready() -> void:
	for text in OS.get_cmdline_user_args():
		var value := text.get_slice("=", 1)
		match text.get_slice("=", 0):
			"out": out = value
			"shop": shop = int(value)
			"only": only = value.split(",")
			"level": progress = float(value)
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_path = "user://shots_save.json"
	Game.erase_save()
	Game.saving_enabled = false
	seed(7)
	for item in Data.UPGRADES:
		Game.levels[item.id] = floori(item.max * progress + 0.001)
	Game.levels["shop"] = shop
	Game.money = 1234567.0 * pow(30.0, shop)
	Game.coins = 1000
	if progress > 0.0 or shop > 0:
		for i in Data.DOLLS.size():
			Game.collected[i] = [130, 45, 12, 3, 0][i % 5] if Data.DOLLS[i].grade <= Data.top_grade(shop) else 0
		Game.total_dolls = 640 * shop
		for i in Game.DRAWER_CELLS:
			Game.drawer[i] = {"doll": (i * 5) % 32, "wear": i % 8, "wear_color": (i * 3) % 8, "prop": (i * 2 + 1) % 8, "paper": i % 6, "paper_color": (i * 3 + 1) % 8}
	# main의 _ready가 저장을 읽지 않도록 저장 경로를 바꿔 두었다.
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(1.2)
	await _shot("title")
	main.start_game()
	await _wait(1.5)
	await _shot("walk")
	main.player.global_position = Vector3(3, 0, 1.5)
	await _wait(1.3)
	await _shot("machines")
	main.player.global_position = Vector3(12, 0, 1.5)
	await _wait(1.3)
	await _shot("counter")
	for kind in Data.KINDS:
		if not Game.has_machine(kind) or not _wants(kind):
			continue
		main.player.global_position = main.stations[kind].pad_position()
		await _wait(0.2)
		main._interact()
		main._mouse_aim = false
		await _wait(1.6)
		await _shot(kind)
		var bot := MachineBot.new(main.current)
		for i in 200:
			bot.drive(1.0 / 60.0)
			main.set_physics_process(false)
			await get_tree().physics_frame
			if main.current.attempts > 0 and i % 4 == 0 and i > 60 and main.current.busy():
				break
		await _wait(0.5)
		await _shot(kind + "_play")
		main.set_physics_process(true)
		main.leave()
	if _wants("drawer"):
		main.player.global_position = main.stations.drawer.pad_position()
		await _wait(0.2)
		main._interact()
		await _wait(1.4)
		await _shot("drawer")
		main.leave()
	for item: Array in [["upgrade", main.hud.upgrades], ["album", main.hud.album], ["settings", main.hud.settings]]:
		if _wants(item[0]):
			item[1].open()
			await _wait(0.5)
			await _shot(item[0])
			item[1].close()
	if _wants("claw_up"):
		main.hud.upgrades.category = "claw"
		main.hud.upgrades.open()
		await _wait(0.4)
		await _shot("claw_up")
		main.hud.upgrades.close()
	print("SHOTS fps=%d draw=%d prims=%d" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


func _wants(shot: String) -> bool:
	return only.is_empty() or only.has(shot)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot: String) -> void:
	if not _wants(shot):
		return
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	picture.save_png("%s/s%d_%s.png" % [out, shop, shot])
