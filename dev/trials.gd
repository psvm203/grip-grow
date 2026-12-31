extends Node
## 기계 시험장의 기계를 로봇이 하나씩 해 보고 성적을 적는다. out을 주면 하는 모습을 그림으로 남긴다.
##   godot --headless --path . res://dev/trials.tscn -- only=bat,race rounds=6 speed=8
##   godot --path . res://dev/trials.tscn -- out=폴더 rounds=1

const LIMIT := 70.0

var out := ""
var only: PackedStringArray = PackedStringArray(TrialMachine.KINDS)
var rounds := 1
var speed := 1.0
var main: Node
var machine: TrialMachine
var _wait_press := 0.0
var _piloting := false
var _shot_at: Array[float] = []


func _ready() -> void:
	for text in OS.get_cmdline_user_args():
		var value := text.get_slice("=", 1)
		match text.get_slice("=", 0):
			"out": out = value
			"only": only = value.split(",")
			"rounds": rounds = int(value)
			"speed": speed = float(value)
	Game.save_path = "user://trials_save.json"
	Net.profile_path = "user://trials_profile.json"
	Game.erase_save()
	Game.saving_enabled = false
	seed(5)
	# 기계보다 먼저 움직여 누른 것이 그 자리에서 전해지게 한다.
	process_physics_priority = -10
	main = load("res://scenes/main.tscn").instantiate()
	main.capture_mouse = false
	add_child(main)
	await get_tree().create_timer(0.3).timeout
	await _shot("title")
	main._open_trials()
	await get_tree().create_timer(2.4).timeout
	main.player.global_position = Vector3(0, 0, 3.4)
	main.player.reset_physics_interpolation()
	main.turn_view(0.0, -0.06)
	await get_tree().create_timer(0.5).timeout
	await _shot("room")
	Engine.time_scale = speed
	# 시간을 빨리 흘려도 한 걸음은 1초의 60분의 1로 둔다.
	Engine.physics_ticks_per_second = int(60 * speed)
	Engine.max_physics_steps_per_frame = int(8 * speed)
	for kind in only:
		await _try(kind)
	Engine.time_scale = 1.0
	main._to_title()
	await get_tree().create_timer(1.6).timeout
	print("TRIALS 돌아온 뒤 practicing=%s mode=%d 기계 %s" % [Game.practicing, main.mode, main.machines.keys()])
	get_tree().quit()


func _try(kind: String) -> void:
	main.player.global_position = main.stations[kind].pad_position()
	main.player.reset_physics_interpolation()
	await get_tree().create_timer(0.2, true, true).timeout
	Net.claim(kind)
	await get_tree().create_timer(0.6 * speed, true, true).timeout
	machine = main.machines[kind]
	main.set_physics_process(false)
	var wins := 0
	var time := 0.0
	for i in rounds:
		var before := machine.wins
		machine.input_fire = true
		await get_tree().physics_frame
		await get_tree().physics_frame
		_piloting = true
		_shot_at.assign([0.6, 2.0, 4.5] if out and i == 0 else [])
		var began := machine.time
		while machine.playing and machine.time - began < LIMIT:
			if not _shot_at.is_empty() and machine.time - began > _shot_at[0]:
				_shot_at.pop_front()
				await _shot("%s_%d" % [kind, 3 - _shot_at.size()])
			await get_tree().physics_frame
		_piloting = false
		time += machine.time - began
		if machine.playing:
			print("TRIALS %s 판이 끝나지 않았다" % kind)
		wins += machine.wins - before
		if out:
			await get_tree().create_timer(0.35).timeout
			await _shot("%s_end" % kind)
		machine.clear_input()
		await get_tree().create_timer(1.1, true, true).timeout
	print("TRIALS %-7s 판 %d, 인형 %d (한 판에 %.2f), 한 판 %.1f초" % [kind, rounds, wins, float(wins) / rounds, time / rounds])
	main.set_physics_process(true)
	main.leave()


func _physics_process(delta: float) -> void:
	if _piloting and machine and machine.playing:
		_pilot(machine.kind, delta)


## 사람만큼 서툰 로봇.
func _pilot(kind: String, delta: float) -> void:
	machine.input_move = Vector2.ZERO
	machine.input_aiming = false
	_wait_press -= delta
	match kind:
		"fight":
			var trial := machine as FightTrial
			var me := trial.fighters[0]
			var foe := trial.fighters[1]
			var gap: float = foe.x - me.x
			if foe.act in ["punch", "kick"] and randf() < 0.55:
				machine.input_move.y = 1.0
			elif gap > 0.52:
				machine.input_move.x = 1.0
			elif _wait_press <= 0.0:
				_wait_press = randf_range(0.2, 0.4)
				if randf() < 0.3:
					machine.input_move.y = -1.0
				else:
					machine.input_fire = true
		"bat":
			var trial := machine as BatTrial
			if trial._state == "fly" and trial._swung < 0.0 and trial._age >= trial._travel - trial.SWING + trial.get_meta("late", 0.0):
				machine.input_fire = true
				trial.set_meta("late", randfn(0.0, 0.06))
		"rhythm":
			var trial := machine as RhythmTrial
			for note in trial.notes:
				if note.time - trial.clock <= note.get_or_add("off", randfn(0.0, 0.05)) and randf() < 0.94:
					machine.input_move = [Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 0)][note.lane]
					break
				if note.time - trial.clock > 0.2:
					break
		"mash":
			if _wait_press <= 0.0:
				_wait_press = 1.0 / randf_range(5.5, 8.5)
				machine.input_fire = true
		"rps", "cups":
			var way := randi() % 3
			if kind == "cups" and randf() < 0.75:
				way = (machine as CupsTrial).spots[(machine as CupsTrial).hidden]
			if _wait_press <= 0.0:
				_wait_press = 0.3
				machine.input_move = [Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0)][way]
		"cham":
			machine.input_move.x = (machine as ChamTrial)._hint if machine._age > 0.6 else 0.0
		"mole":
			var trial := machine as MoleTrial
			for hole in trial.holes:
				if hole.up > 0.0 and hole.rise > 0.9 and not hole.safe and _wait_press <= 0.0:
					_wait_press = randf_range(0.32, 0.55)
					machine.input_aim = Vector2(hole.at.x, hole.at.z)
					machine.input_aiming = true
					machine.input_fire = true
					break
		"race":
			var trial := machine as RaceTrial
			for thing in trial._things:
				if thing.z < trial.MINE + 0.2 and thing.z > -0.35 and absf(thing.x - trial._x) < 0.32:
					var way := 1.0 if trial._x >= thing.x else -1.0
					if absf(trial._x + way * 0.2) > trial.HALF:
						way = -way
					machine.input_move.x = way
					break
		"wheel":
			if machine.clock > 1.2:
				machine.input_fire = true


func _shot(shot: String) -> void:
	if out.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/t_%s.png" % [out, shot])
