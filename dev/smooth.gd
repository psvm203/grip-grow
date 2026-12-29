extends Node
## 화면 흔들림 측정: 일정한 속도로 걷는 동안 화면이 프레임마다 고르게 움직이는지 본다. 창이 필요하다.
##   godot --path . res://dev/smooth.tscn

var main: Node


func _ready() -> void:
	Game.save_path = "user://smooth_save.json"
	Game.erase_save()
	Game.saving_enabled = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 144
	main = load("res://scenes/main.tscn").instantiate()
	main.capture_mouse = false
	add_child(main)
	main.start_game()
	main.player.global_position = Vector3(-8, 0, 1)
	main.player.reset_physics_interpolation()
	await get_tree().create_timer(1.0).timeout
	Input.action_press("right")
	await get_tree().create_timer(0.7).timeout
	var camera: Camera3D = main.camera
	var player_marks: Array[float] = []
	var world_marks: Array[float] = []
	for i in 200:
		await RenderingServer.frame_pre_draw
		var delta := get_process_delta_time()
		player_marks.append(camera.unproject_position(main.player.get_global_transform_interpolated().origin + Vector3(0, 1, 0)).x)
		world_marks.append(camera.global_position.x / 1.0)
		if i == 0:
			continue
	Input.action_release("right")
	print("SMOOTH fps=%d" % Engine.get_frames_per_second())
	print("SMOOTH 카메라 한 프레임 이동(mm): ", _spread(world_marks, 1000.0))
	print("SMOOTH 화면 속 주인공 한 프레임 이동(px): ", _spread(player_marks, 1.0))
	get_tree().quit()


func _spread(marks: Array[float], scale: float) -> String:
	var steps: Array[float] = []
	for i in range(1, marks.size()):
		steps.append((marks[i] - marks[i - 1]) * scale)
	var mean := 0.0
	for step in steps:
		mean += step / steps.size()
	var deviation := 0.0
	for step in steps:
		deviation += pow(step - mean, 2.0) / steps.size()
	return "평균 %.2f, 표준편차 %.2f, 최소 %.2f, 최대 %.2f" % [mean, sqrt(deviation), steps.min(), steps.max()]
