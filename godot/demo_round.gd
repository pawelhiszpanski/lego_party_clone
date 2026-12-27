extends RefCounted

const Map = preload("res://orbit.gd")
var state
var elapsed = 0.
var practice_enabled = true
var fresh_round
var controlled = -1
var held = 0.
var fuse_seconds = 20
var action_demo
var ice_demo
var pixel_demo
var run_demo
var tower_demo
var trail_demo
var battle_demo
var race_demo
var rush_demo
var sumo_demo
var floor_demo
var pong_demo

func start(crew):
	if crew.is_empty(): return
	var rows = []
	var players = []
	for id in crew:
		var p = crew[id].duplicate()
		p.merge({"id":id,"x":80+640*(id%2),"y":100+400*int(id/2),"score":0,"team":id%2})
		players.append(p)
		rows.append({"id":id,"name":p.name,"color":p.color,"face":p.face,"hat":p.get("hat","none"),"points":0,"rank":1,"active":true,"gained":0})
	state = {"players":players,"phase":1,"votes":[-1,-1,-1,-1],"vote_left":10,"last_game":0,
		"match":{"round":1,"total":5,"standings":rows,"wait_left":30},
		"time_left":30,"countdown_ticks":0,"result_seconds":5,
		"coins":[],"pong":{"s0":0,"s1":1},"bomb":{"holder":players[0].id},
		"floor":{"alive":15,"ticks":0,"tiles":"s".repeat(48)}}
	var bag = Map.POOL.duplicate()
	bag.shuffle()
	state.choices = bag.slice(0,3)+[3]
	for i in 6: state.coins.append({"x":185+i%3*215,"y":185+int(i/3)*230})
	controlled = -1
	elapsed = 0.

func resolve():
	var options = []
	var high = 0
	for mode in 4:
		var n = state.votes.count(mode)
		if n>high:
			options.clear()
			high = n
		if n==high: options.append(mode)
	var chosen = state.choices[options.pick_random()]
	if chosen==3: chosen = Map.POOL.pick_random()
	state.last_game = chosen
	fresh_round = state.duplicate(true)
	load_mode(chosen)
	state.practice = practice_enabled

func restart_attempt(scored):
	state = fresh_round.duplicate(true)
	controlled = -1
	load_mode(state.last_game)
	state.practice = not scored
	state.flight_ticks = 0
	state.expand_ticks = 36 if scored else 0
	elapsed = 0.

func load_mode(chosen):
	if chosen==1:
		pong_demo = preload("res://pong_demo.gd").new()
		pong_demo.start(state)
	if chosen==17:
		action_demo = preload("res://rocket_demo.gd").new()
		action_demo.start(state)
	if chosen==18:
		action_demo = preload("res://shop_demo.gd").new()
		action_demo.start(state)
	if chosen==19:
		action_demo = preload("res://rescue_demo.gd").new()
		action_demo.start(state)
	if chosen==20:
		action_demo = preload("res://alien_demo.gd").new()
		action_demo.start(state)
	if chosen==16:
		action_demo = preload("res://stack_demo.gd").new()
		action_demo.start(state)
	if chosen in [14,15]:
		action_demo = preload("res://crown_demo.gd").new() if chosen==14 else preload("res://lava_demo.gd").new()
		action_demo.start(state)
	if chosen==13:
		ice_demo = preload("res://ice_demo.gd").new()
		ice_demo.setup(state,1)
	if chosen==12:
		pixel_demo = preload("res://pixel_demo.gd").new()
		pixel_demo.start(state)
	if chosen==11:
		run_demo = preload("res://run_demo.gd").new()
		run_demo.start(state)
	if chosen==10:
		tower_demo = preload("res://tower_demo.gd").new()
		tower_demo.start(state)
	if chosen==9:
		trail_demo = preload("res://trail_demo.gd").new()
		trail_demo.start(state)
	if chosen==8:
		battle_demo = preload("res://battle_demo.gd").new()
		battle_demo.start(state)
	if chosen==7:
		race_demo = preload("res://moon.gd").new()
		race_demo.start(state)
	if chosen==6:
		rush_demo = preload("res://rush_demo.gd").new()
		rush_demo.start(state)
	if chosen==5:
		state.time_left = 75
		sumo_demo = preload("res://sumo_demo.gd").new()
		sumo_demo.start(state)
	if chosen==4:
		floor_demo = preload("res://floor_demo.gd").new()
		floor_demo.start(state)
	if chosen==2:
		held = 0.
		fuse_seconds = randi_range(15,30)
		state.bomb.holder = state.players.pick_random().id
	state.phase = Map.PHASE_MODE.find_key(chosen)
	state.countdown_ticks = 180
	state.flight_ticks = Map.FLIGHT_TICKS
	elapsed = -Map.FLIGHT_TICKS/60.

func advance(dt,selected):
	if state.get("expand_ticks",0)>0:
		state.expand_ticks = maxf(0.,state.expand_ticks-dt*60.)
		return
	var training = state.get("practice",false)
	if training:
		for p in state.players: p.ready = p.id!=selected
	step(dt,selected)
	if training and state.phase==4: restart_attempt(false)

func step(dt,selected):
	elapsed += dt
	if state.phase==1:
		if elapsed<8. and state.players.all(func(p): return state.votes[p.id]>=0):
			elapsed = 8.
		state.vote_left = ceili(10.-elapsed)
		if elapsed>=10.: resolve()
	elif state.phase in Map.PHASE_MODE:
		state.flight_ticks = maxi(0,ceili(-elapsed*60))
		state.countdown_ticks = clampi(ceili(180.-elapsed*60),0,180)
		var u = maxf(0.,elapsed-3.)
		if state.get("practice",false):
			state.countdown_ticks = 0
			u = maxf(0.,elapsed)
		if state.phase==2:
			state.time_left = ceili(30.-u)
			if u>0: move_coins(dt,selected)
			if u>=30. and not state.practice: finish_by_score()
			return
		if state.phase==5:
			if u>0: move_bomb(dt,selected)
			if u>=fuse_seconds and not state.practice: finish_bomb()
			return
		if state.phase in [18,19,20,21,22,23,24]:
			if u>0 and action_demo.advance(state,u,selected): finish_by_score()
			return
		if state.phase==17:
			if u>0 and ice_demo.advance(state,u,selected): finish_by_score()
			return
		if state.phase==16:
			if u>0 and pixel_demo.advance(state,u): finish_by_score()
			return
		if state.phase==15:
			if run_demo.advance(state,u,selected): finish_by_score()
			return
		if state.phase==14:
			tower_demo.advance(state,u,selected)
			if u>=60.: finish_by_score()
			return
		if state.phase==13:
			if trail_demo.advance(state,u,selected): finish_by_score()
			return
		if state.phase==12:
			battle_demo.advance(state,u,selected)
			if u>=60.: finish_by_score()
			return
		if state.phase==11:
			if race_demo.advance(state,u,selected): finish_by_score()
			return
		if state.phase==10:
			rush_demo.advance(state,u,selected)
			if u>=45.: finish_by_score()
			return
		if state.phase==9:
			if u>0: sumo_demo.advance(state,minf(dt,u),selected)
			if state.phase==4: elapsed = 0.
			return
		if state.phase==8:
			floor_demo.advance(state,u,selected)
			if state.phase==4: elapsed = 0.
			return
		if state.phase==3 and u>0:
			pong_demo.advance(state,minf(dt,u),selected)
			if state.phase==4: elapsed = 0.
	elif state.phase==4:
		state.result_ticks = int(elapsed*60)
		if state.last_game==2: state.bomb.blast_progress = minf(1.,elapsed/.9)
		state.result_seconds = ceili(5.-elapsed)
		if elapsed>=5.: finale()
	elif state.phase==6:
		state.match.podium_ticks = int(elapsed*60)
		state.match.lobby_ready = elapsed>=4.
		if elapsed>=15.: state = null

func finale(preview=false):
	elapsed = 0.
	state.phase = 6
	var m = state.match
	m.podium_ticks = 0
	m.lobby_ready = false
	m.completed = m.total if preview else 1
	if preview:
		for i in m.standings.size():
			m.standings[i].rank = i+1
			m.standings[i].points = 5-i

# Local rehearsal only. Network games always receive positions and scores from C.
func move_coins(dt,selected):
	var direction = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if direction: controlled = selected
	for p in state.players:
		var pos = Vector2(p.x,p.y)
		var nearest = Vector2.INF
		for coin in state.coins:
			var delta = Vector2(coin.x,coin.y)-pos
			if delta.length_squared()<nearest.length_squared(): nearest = delta
		var human = controlled==p.id
		var velocity = direction*280 if human else nearest.normalized()*(129+p.id*8)
		pos = (pos+velocity*dt).clamp(Vector2(20,20),Vector2(780,580))
		p.x = pos.x
		p.y = pos.y
		for coin in state.coins:
			if pos.distance_to(Vector2(coin.x,coin.y))<35:
				p.score += 1
				coin.x = randi_range(60,739)
				coin.y = randi_range(60,539)

func finish_by_score():
	state.phase = 4
	state.result_ticks = 0
	state.result = {"winners":[]}
	elapsed = 0.
	var scores = {}
	for p in state.players: scores[p.id] = p.score
	var best = scores.values().max()
	var winners = scores.values().count(best)
	for row in state.match.standings:
		row.gained = int(scores[row.id]==best)
		if row.gained: state.result.winners.append(row.name)
		row.points = row.gained
		row.rank = 1 if row.gained else winners+1
	state.match.standings.sort_custom(func(a,b): return a.rank<b.rank)

func move_bomb(dt,selected):
	held += dt
	var direction = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if direction: controlled = selected
	var holder
	for p in state.players:
		if p.id==state.bomb.holder: holder = p
	var origin = Vector2(holder.x,holder.y)
	var chase = Vector2.ZERO
	for p in state.players:
		if p.id==holder.id: continue
		var delta = Vector2(p.x,p.y)-origin
		if chase==Vector2.ZERO or delta.length()<chase.length(): chase = delta
	for p in state.players:
		var pos = Vector2(p.x,p.y)
		var away = (pos-origin).normalized()
		# Patrol the inner deck when safe, steer away from walls while fleeing.
		var angle = elapsed*.86+p.id*PI*.5
		var waypoint = Vector2(400+246*cos(angle),300+182*sin(angle))
		var escape = 1.-smoothstep(100.,310.,pos.distance_to(origin))
		var velocity = (waypoint-pos).normalized()*142.
		velocity = velocity.lerp(away*135.+away.orthogonal()*68.,escape)
		velocity += (pos.clamp(Vector2(105,105),Vector2(695,495))-pos)*2.
		if p.id==holder.id: velocity = chase.normalized()*224
		if p.id==controlled: velocity = direction*280
		pos = (pos+velocity*dt).clamp(Vector2(20,20),Vector2(780,580))
		p.x = pos.x
		p.y = pos.y
	if held<1.5: return
	var best = 60.
	for p in state.players:
		if p.id==holder.id: continue
		var distance = Vector2(p.x-holder.x,p.y-holder.y).length()
		if distance<best:
			best = distance
			state.bomb.holder = p.id
			held = 0.

func finish_bomb():
	state.phase = 4
	state.result_ticks = 0
	state.result = {"winners":[]}
	elapsed = 0.
	for p in state.players:
		if p.id==state.bomb.holder:
			state.result.eliminated = p.name
			state.bomb.merge({"exploded":1,"blast_progress":0.,"blast_x":p.x,"blast_y":p.y},true)
		else:
			p.score = 1
			state.result.winners.append(p.name)
	for row in state.match.standings:
		row.gained = int(row.id!=state.bomb.holder)
		row.points = row.gained
		row.rank = 1 if row.gained else state.players.size()
	state.match.standings.sort_custom(func(a,b): return a.rank<b.rank)
