extends Node
## 기계 시험장의 기계를 로봇이 하나씩 해 보고 성적을 적는다. out을 주면 하는 모습을 그림으로 남긴다.
##   godot --headless --path . res://dev/trials.tscn -- only=bat,race rounds=6 speed=8
##   godot --path . res://dev/trials.tscn -- out=폴더 rounds=1
## 격투 기계는 stage=1~8로 상대의 단계를 고른다.

const LIMIT := 100.0

var out := ""
var only: PackedStringArray = PackedStringArray(TrialMachine.KINDS)
var rounds := 1
var speed := 1.0
var stage := 0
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
			"stage": stage = int(value)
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
	main.hud.open_together()
	await get_tree().create_timer(0.4).timeout
	await _shot("tools")
	main.hud.close_windows()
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
		if stage and machine is FightTrial:
			(machine as FightTrial).prize = stage - 1
		while not machine.playing:
			machine.input_fire = true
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
			var foe := trial.fighters[1]
			var slack := FightTrial._slack(foe)
			if foe.act != "low" and trial.has_meta("ducks"):
				trial.remove_meta("ducks")
			var pick := ""
			if foe.act == "low" and not foe.done:
				# 하단은 앉아서 막는다. 빨리 나올수록 자주 늦는다.
				if not trial.has_meta("ducks"):
					trial.set_meta("ducks", randf() < (foe.lag + FightTrial.MOVES.low.hit - 0.25) * 1.2)
				machine.input_move.y = float(trial.get_meta("ducks"))
			elif slack > 0.0 or foe.act in ["crumple", "air"]:
				# 상대가 굳으면 되받아치고, 띄우거나 무너뜨리면 이어서 때린다.
				if _wait_press <= 0.0:
					_wait_press = randf_range(0.2, 0.4)
					pick = "high"
			elif FightTrial.MOVES.has(foe.act):
				pass
			elif _wait_press <= 0.0:
				_wait_press = randf_range(0.5, 1.2)
				pick = ["high", "mid", "low"].pick_random()
			if pick:
				machine.input_move = {"high": Vector2.UP, "mid": Vector2.RIGHT, "low": Vector2.LEFT}[pick]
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
			machine.input_move.x = float((machine as ChamTrial)._hint) if machine._age > 0.6 else 0.0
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
		"tetris":
			_pilot_tetris(machine as TetrisTrial)
		"soccer":
			var trial := machine as SoccerTrial
			if trial._state == "aim" and trial._age > 0.7:
				if not trial.has_meta("spot"):
					trial.set_meta("spot", Vector2((-1.0 if trial._keeper_x > 0.0 else 1.0) * (1.0 if randf() < 0.7 else -1.0) * randf_range(0.3, 0.66), randf_range(0.1, 0.45)))
					trial.set_meta("power", randfn(0.72, 0.12))
				machine.input_aim = trial.get_meta("spot")
				machine.input_aiming = true
				machine.input_fire = not trial._press
				machine.input_hold = trial.power < trial.get_meta("power")
			else:
				machine.input_hold = false
				if trial.has_meta("spot"):
					trial.remove_meta("spot")
		"volley":
			var trial := machine as VolleyTrial
			var me := trial.players[0]
			var goal := trial.landing()
			var way: float = (goal - 0.06 if goal < 0.0 else -0.5) - me.x
			machine.input_move.x = signf(way) if absf(way) > 0.03 else 0.0
			if trial.ball.x < 0.0 and trial.ball.x > -0.5 and trial.ball.y > 0.5 and trial.ball.y < 0.85 and absf(trial.ball.x - me.x) < 0.2 and trial.speed.y < 0.3 and randf() < 0.1:
				machine.input_move.y = -1.0
			if me.y > 0.12 and trial.ball.distance_to(Vector2(me.x, me.y + 0.2)) < 0.3:
				machine.input_fire = true
		"wheel":
			if machine.clock > 1.2:
				machine.input_fire = true


## 놓을 수 있는 자리를 모두 견주어 구멍이 적고 낮은 곳에 놓는다.
func _pilot_tetris(trial: TetrisTrial) -> void:
	if trial.piece < 0:
		trial.set_meta("plan", [])
		return
	var plan: Array = trial.get_meta("plan", [])
	if plan.is_empty():
		var best := INF
		var shape := trial.cells.duplicate()
		for turn in 4:
			for x in range(-1, TetrisTrial.COLUMNS + 1):
				var at := Vector2(x, trial.at.y)
				if not trial._fits(shape, at):
					continue
				while trial._fits(shape, at + Vector2(0, -1)):
					at.y -= 1
				var score := 0.0
				for cell: Vector2 in shape:
					var spot := cell + at
					score += spot.y * 1.0
					var below := spot + Vector2(0, -1)
					while below.y >= 0 and not shape.has(below - at) and (below.y >= TetrisTrial.ROWS or trial.grid[int(below.y) * TetrisTrial.COLUMNS + int(below.x)] < 0):
						score += 4.0
						below.y -= 1
				if score < best:
					best = score
					plan = [turn, x]
			var pivot := TetrisTrial.PIVOTS[trial.piece]
			shape = shape.map(func(cell: Vector2) -> Vector2: return (pivot + Vector2((cell - pivot).y, -(cell - pivot).x)).round())
		trial.set_meta("plan", plan)
		_wait_press = 0.35
	if _wait_press > 0.0 or plan.is_empty():
		return
	_wait_press = 0.09
	if plan[0] > 0:
		plan[0] -= 1
		machine.input_move.y = -1.0
	elif int(trial.at.x) != plan[1] and trial.get_meta("tries", 0) < 14:
		trial.set_meta("tries", trial.get_meta("tries", 0) + 1)
		machine.input_move.x = signf(plan[1] - trial.at.x)
	else:
		trial.set_meta("plan", [])
		trial.set_meta("tries", 0)
		machine.input_fire = true


func _shot(shot: String) -> void:
	if out.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/t_%s.png" % [out, shot])
