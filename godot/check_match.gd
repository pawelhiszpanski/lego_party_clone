extends SceneTree

var game
var failed = false
var images = {}

func _initialize():
	game = preload("res://lobby.gd").new()
	game.demo = true
	root.add_child(game)
	run.call_deferred()

func snap(title):
	await process_frame
	await RenderingServer.frame_post_draw
	images[title] = root.get_texture().get_image()
	print(title," phase ",game.phase," fps ",Engine.get_frames_per_second())

func key(code):
	var event = InputEventKey.new()
	event.pressed = true
	event.keycode = code
	game._unhandled_key_input(event)

func run():
	await create_timer(.8).timeout
	key(KEY_SPACE)
	var demo = game.rehearsal
	key(KEY_1)
	key(KEY_E)
	key(KEY_A)
	key(KEY_2)
	key(KEY_B)
	key(KEY_3)
	key(KEY_C)
	key(KEY_4)
	key(KEY_A)
	await create_timer(2.).timeout
	await snap("vote")
	if demo.state.votes!=[0,1,2,0]: failed = true
	key(KEY_SPACE)
	await create_timer(1.3).timeout
	await snap("countdown")
	await create_timer(2.6).timeout
	if not game.coins.lens.current or not game.coins.visible: failed = true
	var actor = game.coins.crew[3]
	var before = actor.position
	Input.action_press("ui_right")
	await create_timer(.21).timeout
	Input.action_release("ui_right")
	if actor.position.x<=before.x: failed = true
	await snap("pickup")
	await create_timer(2.).timeout
	await snap("coins")
	if not demo.state.players.any(func(p): return p.score>0): failed = true
	demo.elapsed = 32.99
	await process_frame
	await process_frame
	if demo.state.phase!=4 or demo.state.match.standings[0].points!=1: failed = true
	await create_timer(.32).timeout
	await snap("victory")
	demo.elapsed = 2.
	await snap("coin-results")
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_SPACE)
	key(KEY_C)
	key(KEY_SPACE)
	demo.elapsed = 3.
	await create_timer(.76).timeout
	await snap("Hot Potato")
	if not game.potato.lens.current or game.coins.visible: failed = true
	var first = demo.state.bomb.holder
	var timeout = 0.
	while first==demo.state.bomb.holder and timeout<6.:
		await create_timer(.05).timeout
		timeout += .05
	if first==demo.state.bomb.holder or game.potato.flight>=1.: failed = true
	await create_timer(.08).timeout
	await snap("transfer")
	demo.elapsed = 3.+demo.fuse_seconds-.6
	await create_timer(.12).timeout
	await snap("danger")
	await create_timer(.73).timeout
	await snap("blast")
	if demo.state.phase!=4 or demo.state.result.winners.size()!=3: failed = true
	await create_timer(.87).timeout
	await snap("survivors")
	await create_timer(.7).timeout
	await snap("bomb-results")
	if game.potato.visible: failed = true
	demo.elapsed = 5.
	for i in [1,4]:
		demo.state.last_game = i
		demo.state.phase = game.orbit.PHASE_MODE.find_key(i)
		await snap(game.orbit.NAMES[i])
	demo.state.phase = 7
	demo.state.match.standings[1].active = false
	await snap("offline")
	demo.state.match.standings[1].active = true
	demo.state.phase = 4
	demo.elapsed = 0.
	await snap("results")
	key(KEY_ESCAPE)
	await snap("return")
	if game.phase!=0 or not game.camera.current: failed = true
	# Save after the simulation so PNG compression cannot stall the countdown.
	var folder = ProjectSettings.globalize_path("res://../captures/")
	DirAccess.make_dir_recursive_absolute(folder)
	for title in images:
		if images[title].save_png(folder.path_join(title+".png"))!=OK: failed = true
	quit(1 if failed else 0)
