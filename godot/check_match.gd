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
	await create_timer(2.2).timeout
	await snap("coins")
	for i in [1,2,4]:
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
