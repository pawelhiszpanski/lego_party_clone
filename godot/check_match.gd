extends SceneTree

var game
var failed = false
var images = {}
var cues = []

func _initialize():
	game = preload("res://lobby.gd").new()
	game.demo = true
	game.sound.cue_played.connect(func(cue): cues.append(cue))
	root.add_child(game)
	run.call_deferred()

func check_preview(board,title):
	game.rehearsal.elapsed = .25
	await snap(title+"-countdown")
	if not board.lens.current or game.rehearsal.state.countdown_ticks<=0:
		push_error("Missing countdown preview for "+title)
		failed = true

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
	key(KEY_M)
	if game.sound.voices.lobby.playing:
		push_error("Music continued while muted")
		failed = true
	key(KEY_M)
	key(KEY_L)
	await snap("lobby-en")
	for batch in 4:
		for i in 4:
			game.crew[i].hat = game.pads[i].HATS[(batch*4+i+1)%15]
		game.refresh()
		await create_timer(.35).timeout
		await snap("hats-"+str(batch))
		for i in 4:
			if game.pads[i].hat != game.crew[i].hat:
				push_error("Missing headwear")
				failed = true
	if not game.info.text.begins_with("CREW"):
		push_error("English lobby missing")
		failed = true
	key(KEY_SPACE)
	var demo = game.rehearsal
	key(KEY_1)
	demo.state.choices = [0,1,2,3]
	key(KEY_A)
	key(KEY_2)
	key(KEY_B)
	key(KEY_3)
	key(KEY_C)
	key(KEY_4)
	key(KEY_A)
	await create_timer(2.).timeout
	await snap("vote")
	if demo.state.votes!=[0,1,2,0]:
		push_error("Check failed: demo.state.votes!=[0,1,2,0]")
		failed = true
	key(KEY_SPACE)
	await create_timer(.48).timeout
	await snap("planet-flight")
	await create_timer(.84).timeout
	if not demo.state.practice or demo.state.countdown_ticks: failed = true
	await snap("practice")
	if not game.overlay.preview.visible:
		push_error("Practice window missing")
		failed = true
	key(KEY_R)
	await create_timer(.3).timeout
	await snap("practice-expand")
	await create_timer(.4).timeout
	demo.practice_enabled = false
	await snap("countdown")
	if not game.coins.lens.current or demo.state.countdown_ticks<=120:
		push_error("Missing arena during countdown")
		failed = true
	await create_timer(1.).timeout
	await create_timer(2.6).timeout
	if not game.coins.lens.current or not game.coins.visible:
		push_error("Check failed: not game.coins.lens.current or not game.coins.visible")
		failed = true
	var actor = game.coins.crew[3]
	var before = actor.position
	Input.action_press("ui_right")
	await create_timer(.21).timeout
	Input.action_release("ui_right")
	if actor.position.x<=before.x:
		push_error("Check failed: actor.position.x<=before.x")
		failed = true
	await snap("pickup")
	await create_timer(2.).timeout
	await snap("coins")
	if not demo.state.players.any(func(p): return p.score>0):
		push_error("Check failed: not demo.state.players.any(func(p): return p.score>0)")
		failed = true
	demo.elapsed = 32.99
	await process_frame
	await process_frame
	if demo.state.phase!=4 or demo.state.match.standings[0].points!=1:
		push_error("Check failed: demo.state.phase!=4 or demo.state.match.standings[0].points!=1")
		failed = true
	await create_timer(.32).timeout
	await snap("victory")
	demo.elapsed = 2.
	await snap("coin-results")
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_SPACE)
	demo.state.choices = [5,4,2,3]
	key(KEY_C)
	key(KEY_SPACE)
	await check_preview(game.potato,"potato")
	demo.elapsed = 3.
	await create_timer(.76).timeout
	await snap("Hot Potato")
	if demo.fuse_seconds<15 or demo.fuse_seconds>30 or demo.state.bomb.has("time_left"):
		push_error("Bomb fuse must be hidden and last 15–30 seconds")
		failed = true
	var start_ticks = cues.count("tick")
	if not game.potato.lens.current or game.coins.visible:
		push_error("Check failed: not game.potato.lens.current or game.coins.visible")
		failed = true
	var first = demo.state.bomb.holder
	var timeout = 0.
	while first==demo.state.bomb.holder and timeout<6.:
		await create_timer(.05).timeout
		timeout += .05
	if first==demo.state.bomb.holder or game.potato.flight>=1.:
		push_error("Check failed: first==demo.state.bomb.holder or game.potato.flight>=1.")
		failed = true
	await create_timer(.08).timeout
	await snap("transfer")
	demo.elapsed = 3.+demo.fuse_seconds-.6
	await create_timer(.12).timeout
	await snap("danger")
	if demo.state.phase!=5 or cues.count("tick")!=start_ticks:
		push_error("Premature explosion or audible countdown")
		failed = true
	await create_timer(.73).timeout
	await snap("blast")
	if demo.state.phase!=4 or demo.state.result.winners.size()!=3:
		push_error("Check failed: demo.state.phase!=4 or demo.state.result.winners.size()!=3")
		failed = true
	await create_timer(.87).timeout
	await snap("survivors")
	await create_timer(.7).timeout
	await snap("bomb-results")
	if game.potato.visible:
		push_error("Check failed: game.potato.visible")
		failed = true
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_SPACE)
	demo.state.choices = [5,2,4,3]
	await create_timer(1.3).timeout
	await snap("sumo-vote")
	key(KEY_A)
	key(KEY_SPACE)
	await check_preview(game.sumo,"sumo")
	demo.elapsed = 3.
	await create_timer(.4).timeout
	await snap("sumo")
	demo.sumo_demo.queued = true
	await create_timer(.08).timeout
	await snap("dash")
	if not demo.state.sumo.fighters[game.selected].cooldown:
		push_error("Missing dash cooldown")
		failed = true
	var steps = 0
	while demo.state.phase==9 and steps<4500:
		steps += 1
		demo.sumo_demo.step(demo.state,game.selected)
	if demo.state.phase!=4 or demo.state.result.winners.is_empty():
		push_error("Sumo result missing")
		failed = true
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_SPACE)
	for mode in [20,19,18,17,16,14,15]:
		var title = ["crown-chase","lava-climb","sky-stack","rocket-rush","shopping-chaos","lunar-rescue","alien-abduction"][mode-14]
		demo.state.choices = [mode,9,7,3]
		key(KEY_A)
		key(KEY_SPACE)
		await check_preview([game.chase,game.climb,game.skyline,game.rocket,game.shop,game.rescue,game.alien][mode-14],title)
		await create_timer(1.7).timeout
		demo.elapsed = 10.
		await create_timer(1.3).timeout
		await snap(title)
		demo.elapsed = 65.
		await snap(title+"-results")
		if mode in [19,20] and not demo.state.players.any(func(p): return p.score>0):
			push_error("No score in "+title)
			failed = true
		if demo.state.phase!=4 or demo.state.result.winners.is_empty():
			push_error("Missing result "+title)
			failed = true
		key(KEY_ESCAPE)
		await process_frame
		key(KEY_SPACE)
	demo.state.choices = [13,9,7,3]
	key(KEY_A)
	key(KEY_SPACE)
	await check_preview(game.frost,"frost")
	await create_timer(1.7).timeout
	demo.elapsed = 3.92
	await snap("frost-drift")
	demo.elapsed = 6.1
	await create_timer(.14).timeout
	await snap("frost-slide")
	await create_timer(1.15).timeout
	await snap("frost-glide")
	demo.elapsed = 36.
	await snap("frost-result")
	if demo.state.phase!=4 or demo.state.result.winners.is_empty():
		push_error("Frost Drift result missing")
		failed = true
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_SPACE)
	demo.state.choices = [12,9,7,3]
	key(KEY_A)
	key(KEY_SPACE)
	await check_preview(game.pixel,"pixel")
	demo.elapsed = 3.
	for i in 45: demo.advance(.11,game.selected)
	await snap("pixel-pulse")
	for i in 260:
		if demo.state.phase==4: break
		demo.advance(.31,game.selected)
	if demo.state.phase!=4 or demo.state.result.winners.is_empty():
		push_error("Pixel Pulse result missing")
		failed = true
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_SPACE)
	demo.state.choices = [11,9,7,3]
	key(KEY_A)
	key(KEY_SPACE)
	await check_preview(game.course,"run")
	demo.elapsed = 14.
	await create_timer(.5).timeout
	await snap("cosmic-run")
	if not game.course.visible or not demo.state.players.any(func(p): return p.score>0):
		push_error("Missing runner progress")
		failed = true
	demo.elapsed = 48.
	await snap("run-results")
	if demo.state.phase!=4 or demo.state.result.winners.is_empty():
		push_error("Missing run results")
		failed = true
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_SPACE)
	demo.state.choices = [10,9,7,3]
	key(KEY_A)
	key(KEY_SPACE)
	await check_preview(game.tower,"tower")
	demo.elapsed = 18.
	await create_timer(.65).timeout
	await snap("tower-trouble")
	if not game.tower.visible or not demo.state.players.any(func(p): return p.score>0):
		push_error("Missing tower construction")
		failed = true
	key(KEY_E)
	key(KEY_SPACE)
	await snap("tower-dash")
	demo.elapsed = 63.
	await snap("tower-results")
	if demo.state.phase!=4 or demo.state.result.winners.is_empty():
		push_error("Missing tower results")
		failed = true
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_SPACE)
	demo.state.choices = [9,7,5,3]
	key(KEY_A)
	key(KEY_SPACE)
	await check_preview(game.trails,"trail")
	demo.elapsed = 3.25
	await snap("trail-start")
	var bike = demo.state.trails.riders[game.selected]
	var expected = (bike.dir+1)%4
	key(KEY_RIGHT)
	demo.elapsed = 4.
	await snap("trail-turn")
	if not game.trails.visible or demo.trail_demo.human!=game.selected or bike.dir!=expected:
		push_error("Trail steering failed")
		failed = true
	demo.trail_demo.human = -1
	demo.elapsed = 7.
	await create_timer(3.).timeout
	await snap("light-trails")
	demo.elapsed = 210.
	await snap("trail-end")
	if demo.state.phase!=4 or demo.state.result.winners.is_empty():
		push_error("Trail results missing")
		failed = true
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_SPACE)
	demo.state.choices = [8,7,5,3]
	key(KEY_A)
	key(KEY_SPACE)
	await check_preview(game.battle,"battle")
	var spawns = demo.battle_demo.spawn.values()
	for a in spawns:
		for b in spawns:
			if a!=b and demo.battle_demo.visible_target(a,b):
				push_error("Exposed Blaster Battle spawn")
				failed = true
	demo.elapsed = 3.
	await snap("blaster-battle")
	if not game.battle.visible or game.battle.beams.any(func(beam): return beam.visible):
		push_error("Unexpected beam at spawn")
		failed = true
	demo.elapsed = 63.
	await snap("battle-end")
	if demo.state.phase!=4 or demo.state.result.winners.is_empty():
		push_error("Missing battle results")
		failed = true
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_SPACE)
	demo.state.choices = [7,5,0,3]
	await create_timer(1.3).timeout
	await snap("race-vote")
	key(KEY_A)
	key(KEY_SPACE)
	await check_preview(game.racers,"race")
	# Keep random bot hits out of the scripted shield/impact sequence.
	demo.race_demo.bot_items = false
	demo.elapsed = 3.
	await create_timer(3.2).timeout
	await snap("moon-circuit")
	var race = demo.state.race
	var driver = race.cars[game.selected]
	driver.item = 4
	key(KEY_E)
	await create_timer(.08).timeout
	if not driver.shield or driver.item:
		push_error("Shield activation failed")
		failed = true
	driver.item = 2
	key(KEY_E)
	await create_timer(.06).timeout
	await snap("race-items")
	demo.race_demo.hit(driver,2)
	demo.race_demo.bot_items = true
	if driver.shield or driver.spin:
		push_error("Shield did not block mine")
		failed = true
	if not game.racers.visible or demo.state.race.ticks<100:
		push_error("Race start failed")
		failed = true
	demo.elapsed = 120.
	await snap("race-finish")
	if demo.state.phase!=4 or demo.state.result.winners.is_empty():
		push_error("Race finish failed")
		failed = true
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_SPACE)
	demo.state.choices = [6,5,0,3]
	await create_timer(1.3).timeout
	await snap("rush-vote")
	key(KEY_A)
	key(KEY_SPACE)
	await check_preview(game.rush,"rush")
	demo.elapsed = 17.
	await snap("color-rush")
	if demo.state.rush.cells.count(".")==192 or not game.rush.visible:
		push_error("Missing painted tiles")
		failed = true
	demo.elapsed = 48.
	await snap("rush-results")
	if demo.state.phase!=4 or demo.state.result.winners.is_empty():
		push_error("Missing rush results")
		failed = true
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_SPACE)
	demo.state.choices = [4,5,0,3]
	key(KEY_A)
	key(KEY_SPACE)
	await check_preview(game.platforms,"platforms")
	demo.elapsed = 3.
	Input.action_press("ui_left")
	await create_timer(.17).timeout
	Input.action_release("ui_left")
	if demo.state.players[3].x>=750:
		push_error("Check failed: demo.state.players[3].x>=750")
		failed = true
	demo.controlled = -1
	await create_timer(2.25).timeout
	await snap("Falling Floor")
	if not game.platforms.lens.current or demo.state.floor.tiles.count("w")!=17:
		push_error("Check failed: not game.platforms.lens.current or demo.state.floor.tiles.count(\"w\")!=17")
		failed = true
	await create_timer(.89).timeout
	await snap("collapse")
	if demo.state.floor.tiles.count("x")!=17:
		push_error("Check failed: demo.state.floor.tiles.count(\"x\")!=17")
		failed = true
	await create_timer(1.38).timeout
	await snap("island")
	# Force a simultaneous fall on the same tick, then verify the tie.
	for p in demo.state.players:
		p.x = 50
		p.y = 50
	demo.state.floor.tiles[0] = "x"
	demo.state.floor.alive = 15
	await create_timer(.23).timeout
	await snap("fall")
	if demo.state.phase!=4 or demo.state.result.winners.size()!=4:
		push_error("Check failed: demo.state.phase!=4 or demo.state.result.winners.size()!=4")
		failed = true
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_4)
	key(KEY_3)
	key(KEY_SPACE)
	demo.state.choices = [5,1,4,3]
	key(KEY_2)
	key(KEY_B)
	key(KEY_SPACE)
	await create_timer(1.1).timeout
	await check_preview(game.pong,"pong")
	demo.elapsed = 3.
	Input.action_press("ui_up")
	await create_timer(.24).timeout
	Input.action_release("ui_up")
	if not game.pong.lens.current or demo.state.pong.py1>=300:
		push_error("Check failed: not game.pong.lens.current or demo.state.pong.py1>=300")
		failed = true
	await create_timer(.67).timeout
	await snap("Pong")
	var pg = demo.state.pong
	pg.bx = 759.
	pg.by = pg.py1
	demo.pong_demo.velocity = Vector2(8,0)
	await create_timer(.07).timeout
	if demo.pong_demo.velocity.x>=0:
		push_error("Check failed: demo.pong_demo.velocity.x>=0")
		failed = true
	pg.s0 = 2
	pg.bx = 781.
	pg.by = 510.
	demo.pong_demo.velocity = Vector2(8,0)
	await create_timer(.19).timeout
	await snap("goal")
	if demo.state.phase!=4 or pg.win!=0 or pg.s0!=3:
		push_error("Check failed: demo.state.phase!=4 or pg.win!=0 or pg.s0!=3")
		failed = true
	demo.state.phase = 7
	demo.state.match.standings[1].active = false
	await snap("offline")
	demo.state.match.standings[1].active = true
	demo.state.phase = 4
	demo.elapsed = 0.
	await snap("results")
	for n in [3,4]:
		key(KEY_ESCAPE)
		await process_frame
		key(KEY_3 if n==3 else KEY_4)
		key(KEY_SPACE)
		demo.state.choices = [2,1,5,3]
		key(KEY_B)
		key(KEY_SPACE)
		await create_timer(.95).timeout
		await check_preview(game.polygon,"polygon"+str(n))
		demo.elapsed = 3.
		Input.action_press("ui_left")
		await create_timer(.15).timeout
		Input.action_release("ui_left")
		pg = demo.state.pong
		if not game.polygon.lens.current or pg.sides.size()!=n or pg.sides.back().pad>=300:
			push_error("Polygon player control failed")
			failed = true
		await snap("pong-"+str(n))
		await create_timer(2.2).timeout
		await snap("rally-"+str(n))
		for side in pg.sides: side.lives = 3
		for i in range(1,n):
			var s = pg.sides[i]
			for life in 3:
				s.pad = 556.
				var pos = s.a+s.axis*95.+s.normal
				pg.bx = pos.x
				pg.by = pos.y
				demo.pong_demo.velocity = -s.normal*10.
				demo.pong_demo.delay = 0
				demo.pong_demo.polygon_step(demo.state,0)
			if i==1: await snap("wall-"+str(n))
		if demo.state.phase!=4 or pg.win!=0 or demo.state.result.winners.size()!=1:
			push_error("Polygon winner failed")
			failed = true
		demo.elapsed = 0.
		await snap("winner-"+str(n))
	# Exercise a shared podium independently of the Pong winner.
	for i in 4:
		demo.state.match.standings[i].rank = 1 if i<2 else 3
		demo.state.match.standings[i].points = 1 if i<2 else 0
	demo.elapsed = 5.
	await create_timer(.14).timeout
	demo.elapsed = 4.3
	await snap("podium-tie")
	if not game.podium.lens.current or game.podium.stands.size()!=4 or not demo.state.match.lobby_ready:
		push_error("Shared podium failed")
		failed = true
	key(KEY_SPACE)
	await process_frame
	if demo.state.phase!=1 or demo.state.match.standings[0].points!=0:
		push_error("Rematch failed")
		failed = true
	key(KEY_ESCAPE)
	await process_frame
	key(KEY_P)
	key(KEY_SPACE)
	if demo.state.phase!=6:
		push_error("Skipped ceremony before rematch unlock")
		failed = true
	await create_timer(1.95).timeout
	await snap("reveal")
	await create_timer(2.6).timeout
	await snap("podium")
	if game.podium.stands.size()!=3 or game.podium.stands[1].rank!=1:
		push_error("Podium order failed")
		failed = true
	demo.elapsed = 15.
	await snap("return")
	key(KEY_L)
	await snap("lobby-pl")
	print("Audio cues ",cues)
	for cue in game.sound.LEVELS:
		if not cues.has(cue):
			push_error("Missing cue "+cue)
			failed = true
	if not game.info.text.begins_with("ZAŁOGA"):
		push_error("Polish lobby missing")
		failed = true
	if game.phase!=0 or not game.camera.current:
		push_error("Check failed: game.phase!=0 or not game.camera.current")
		failed = true
	# Save after the simulation so PNG compression cannot stall the countdown.
	var folder = ProjectSettings.globalize_path("res://../captures/")
	DirAccess.make_dir_recursive_absolute(folder)
	for title in images:
		if images[title].save_png(folder.path_join(title+".png"))!=OK:
			push_error("Check failed: images[title].save_png(folder.path_join(title+\".png\"))!=OK")
			failed = true
	quit(1 if failed else 0)
