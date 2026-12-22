extends RefCounted

const Map = preload("res://orbit.gd")
var state
var elapsed = 0.

func start(crew):
	if crew.is_empty(): return
	var rows = []
	var players = []
	for id in crew:
		var p = crew[id].duplicate()
		p.merge({"id":id,"x":0,"y":0,"score":0,"team":id%2})
		players.append(p)
		rows.append({"id":id,"name":p.name,"color":p.color,"points":0,"rank":1,"active":true,"gained":0})
	state = {"players":players,"phase":1,"votes":[-1,-1,-1,-1],"vote_left":10,"last_game":0,
		"match":{"round":1,"total":5,"standings":rows,"wait_left":30},
		"time_left":30,"countdown_ticks":0,"result_seconds":5,
		"coins":[],"pong":{"s0":0,"s1":1},"bomb":{"holder":players[0].id,"time_left":20},
		"floor":{"alive":15,"ticks":0,"tiles":"s".repeat(48)}}
	for i in 6: state.coins.append({"x":90+i*120,"y":180+(i%2)*240})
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

func advance(dt):
	elapsed += dt
	if state.phase==1:
		state.vote_left = ceili(10.-elapsed)
		if elapsed>=10.: resolve()
	elif state.phase in Map.PHASE_MODE:
		state.countdown_ticks = maxi(0,ceili(180.-elapsed*60))
		var u = maxf(0.,elapsed-3.)
		state.time_left = ceili(30.-u)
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
		state.result_seconds = ceili(5.-elapsed)
		if elapsed>=5.: state = null
