extends Node
## 멈칫거림 찾기: 여러 일을 하나씩 해 보고, 그때마다 가장 오래 걸린 한 프레임(ms)을 적는다. 창을 띄워서 돌려야 한다.
##   godot --path . res://dev/hitch.tscn -- shop=6 level=1
## rounds=1이면 처음 겪는 때만 잰다. 셰이더 캐시가 없는 컴퓨터를 흉내 내려면 APPDATA를 빈 폴더로 바꾸어 돌린다.

const SLOW := 7.0

var shop := 6
var progress := 1.0
var rounds := 2
var main: Node
var _worst := 0.0
var _last := 0
var _doing := ""
var _count := 0


func _ready() -> void:
	for text in OS.get_cmdline_user_args():
		match text.get_slice("=", 0):
			"shop": shop = int(text.get_slice("=", 1))
			"level": progress = float(text.get_slice("=", 1))
			"rounds": rounds = int(text.get_slice("=", 1))
	Game.save_path = "user://hitch_save.json"
	Net.profile_path = "user://hitch_profile.json"
	Game.erase_save()
	Game.events_enabled = false
	seed(3)
	for item in Data.UPGRADES:
		Game.levels[item.id] = floori(item.max * progress + 0.001)
	Game.levels.shop = shop
	Game.money = 1e15
	Game.coins = 90
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	main = load("res://scenes/main.tscn").instantiate()
	main.capture_mouse = false
	add_child(main)
	await _do("켜기", func() -> void: pass, 2.0)
	await _do("시작", main.start_game, 2.0)
	for round_number in rounds:
		var tail := " (두 번째)" if round_number else ""
		await _do("가만히" + tail, func() -> void: pass, 1.5)
		await _do("저장" + tail, Game.save_game)
		await _do("업그레이드 창" + tail, main.hud.open_upgrades)
		for tab: String in ["money", "claw", "gun", "shop"]:
			await _do("탭 %s%s" % [tab, tail], main.hud.upgrades.show_category.bind(tab), 0.3)
		await _do("도감" + tail, main.hud.open_album)
		await _do("설정" + tail, main.hud.open_settings)
		await _do("함께하기" + tail, main.hud.open_together)
		await _do("꾸미기" + tail, main.hud.open_looks)
		await _do("창 닫기" + tail, main.hud.close_windows)
		await _do("크레딧 던지기" + tail, main._throw)
		await _do("반짝이" + tail, func() -> void: Effects.burst(main.world, main.player.global_position + Vector3(0, 1.4, -2), Color("ffe28a"), 30))
		await _do("꽃가루" + tail, func() -> void: Effects.confetti(main.world, main.player.global_position + Vector3(0, 1.8, -2), 34))
		await _do("인형 팔기" + tail, func() -> void: main._sell(0, main.player.global_position + Vector3(0, 1, 0)))
		await _do("처음 뽑은 인형" + tail, func() -> void: main.showcase.offer(5 + round_number, true, false), 3.0)
		await _do("알림" + tail, func() -> void: main.hud.toast("안녕하세요", Color("5fb98e"), "ui_star"))
		await _do("인형 100개 줍기" + tail, func() -> void: Net.win("claw", 3))
		await _do("손님" + tail, Game.call_customer, 1.5)
		await _do("숨은 인형" + tail, Game.send_hider, 1.0)
		await _do("행운의 기계" + tail, Game.bring_luck)
		await _do("피버 타임" + tail, Game.start_fever, 1.5)
		await _do("피버 타임 끝" + tail, func() -> void: Game.fever_left = 0.02, 1.0)
		for kind: String in main.machines:
			if round_number and kind.contains("_") or not Data.KINDS.has(kind):
				continue
			await _do("%s 잡기%s" % [kind, tail], func() -> void: Net.claim(kind))
			await _do("%s 하기%s" % [kind, tail], func() -> void:
				main.current.input_fire = true
				main.current.input_hold = true, 2.0)
			await _do("%s 놓기%s" % [kind, tail], main.leave)
		await _do("3인칭" + tail, func() -> void:
			Game.settings.third = not Game.settings.third
			main._change_view(0.3)
			main._update_frozen())
		main.turn_view(2.6, -0.1)
		await _do("돌아보기" + tail, func() -> void: main.turn_view(-0.6, 0.0))
	if shop < Data.SHOPS.size() - 1:
		Game.collected.fill(1)
		await _do("가게 이전", func() -> void: Game.buy("shop"), 8.0)
	print("HITCH 끝: %.0fms가 넘는 때 %d번" % [SLOW, _count])
	Game.erase_save()
	get_tree().quit()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _last:
		_worst = maxf(_worst, (now - _last) / 1000.0)
	_last = now


func _do(what: String, action: Callable, seconds := 0.6) -> void:
	_worst = 0.0
	_doing = what
	action.call()
	await get_tree().create_timer(seconds).timeout
	if _worst > SLOW:
		_count += 1
		print("HITCH %6.1fms  %s" % [_worst, what])
