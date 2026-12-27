extends SceneTree

func _initialize():
	create_timer(15.).timeout.connect(func(): quit(1))
	run.call_deferred()

func run():
	var game = preload("res://lobby.gd").new()
	game.demo = true
	root.add_child(game)
	await process_frame
	var demo = game.rehearsal
	demo.start(game.crew)
	var state = demo.state
	state.practice = true
	demo.load_mode(9)
	var player = state.players[0]
	var bike = game.trails.bikes[player.id]
	for practice in [true,false]:
		state.trails.riders[player.id].path = "000111"
		state.trails.ticks = 60
		player.x = 170
		player.y = 170
		game.trails.play(state,.016,1.)
		assert(bike.wall.multimesh.visible_instance_count==7)
		state.practice = practice
		demo.load_mode(9)
		game.trails.play(state,.016,2.)
		assert(bike.wall.multimesh.visible_instance_count==1)
		assert(bike.end.is_equal_approx(bike.root.position))
	demo.load_mode(18)
	player.x = 235
	player.y = 150
	for tick in [1,2,3]:
		demo.action_demo.action = true
		demo.action_demo.advance(state,tick/60.,player.id)
		game.shop.play(state,.016,3.)
		assert(game.shop.loose.size()==int(tick==2))
	demo.load_mode(13)
	player.x = 366
	player.y = 152
	demo.ice_demo.setup(state,2)
	assert(player.x==366 and player.y==152)
	demo.load_mode(20)
	assert(state.time_left==45)
	print("Round reset and shopping checks passed")
	quit()
