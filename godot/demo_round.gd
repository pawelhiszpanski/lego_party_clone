extends RefCounted

const Map = preload("res://orbit.gd")
var state
var elapsed = 0.
var controlled = -1

func start(crew):
	if crew.is_empty(): return
	var rows = []
	var players = []
	for id in crew:
		var p = crew[id].duplicate()
		p.merge({"id":id,"x":80+640*(id%2),"y":100+400*int(id/2),"score":0,"team":id%2})
		players.append(p)
		rows.append({"id":id,"name":p.name,"color":p.color,"points":0,"rank":1,"active":true,"gained":0})
	state = {"players":players,"phase":1,"votes":[-1,-1,-1,-1],"vote_left":10,"last_game":0,
		"match":{"round":1,"total":5,"standings":rows,"wait_left":30},
		"time_left":30,"countdown_ticks":0,"result_seconds":5,
		"coins":[],"pong":{"s0":0,"s1":1},"bomb":{"holder":players[0].id,"time_left":20},
		"floor":{"alive":15,"ticks":0,"tiles":"s".repeat(48)}}
	for i in 6: state.coins.append({"x":185+i%3*215,"y":185+int(i/3)*230})
	controlled = -1
	elapsed = 0.

func resolve():
	var options = []
	var high = 0
	for mode in Map.ORDER:
		var n = state.votes.count(mode)
		if n>high:
			options.clear()
			high = n
		if n==high: options.append(mode)
	var chosen = options.pick_random()
	if chosen==3: chosen = [0,1,2,4].pick_random()
	state.last_game = chosen
	state.phase = Map.PHASE_MODE.find_key(chosen)
	state.countdown_ticks = 180
	elapsed = 0.

func advance(dt,selected):
	elapsed += dt
	if state.phase==1:
		state.vote_left = ceili(10.-elapsed)
		if elapsed>=10.: resolve()
	elif state.phase in Map.PHASE_MODE:
		state.countdown_ticks = maxi(0,ceili(180.-elapsed*60))
		var u = maxf(0.,elapsed-3.)
		state.time_left = ceili(30.-u)
		if state.phase==2:
			if u>0: move_coins(dt,selected)
			if u>=30.: finish_coins()
			return
		state.bomb.time_left = ceili(20.-u)
		state.bomb.holder = state.players[int(u/2)%state.players.size()].id
		state.floor.ticks = int(u*60)
		state.floor.tiles = "x".repeat(int(u))+"ww"+"s".repeat(46-int(u))
		state.pong.merge({"bx":400+335*sin(u*2),"by":300+180*cos(u*3),
			"py0":300+140*cos(u*3),"py1":300+140*cos(u*3)},true)
		for p in state.players:
			p.x = 400+300*cos(u+p.id*1.57)
			p.y = 300+215*sin(u+p.id*1.57)
			p.score = int(u*(4-state.players.find(p))*.5)
		if u>=10.:
			state.phase = 4
			state.match.standings[0].points = 1
			state.match.standings[0].gained = 1
			for i in range(1,state.match.standings.size()): state.match.standings[i].rank = 2
			elapsed = 0.
	elif state.phase==4:
		state.result_ticks = int(elapsed*60)
		state.result_seconds = ceili(5.-elapsed)
		if elapsed>=5.: state = null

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

func finish_coins():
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
