extends RefCounted

var velocity = Vector2(6.5,2.1)
var controlled = -1
var accumulator = 0.

func start(state):
	state.pong = {"bx":400.,"by":300.,"py0":300.,"py1":300.,"s0":0,"s1":0,"win":-1,"spd":6.5}
	for i in state.players.size(): state.players[i].team = i%2

func advance(state,dt,selected):
	var axis = Input.get_axis("ui_up","ui_down")
	if axis:
		for p in state.players:
			if p.id==selected: controlled = p.team
	accumulator += dt
	while accumulator>=1./60. and state.phase==3:
		accumulator -= 1./60.
		step(state,axis)

func step(state,axis):
	var pg = state.pong
	for team in 2:
		var key = "py"+str(team)
		var target = pg.by if velocity.x*(2*team-1)>0 else 300.
		var speed = 3.8 if team==0 else 4.1
		var y = move_toward(pg[key],target,speed)
		if team==controlled: y = pg[key]+axis*14.
		pg[key] = clampf(y,44.,556.)
	var old = pg.bx
	pg.bx += velocity.x
	pg.by += velocity.y
	if pg.by<10. or pg.by>590.:
		pg.by = clampf(pg.by,10.,590.)
		velocity.y *= -1.
	var left = velocity.x<0.
	var face = 38. if left else 762.
	var offset = pg.by-(pg.py0 if left else pg.py1)
	if (old-face)*(pg.bx-face)<=0 and absf(offset)<=54.:
		pg.spd = minf(28.,pg.spd*1.055)
		var angle = clampf(offset/44.,-1.,1.)*PI/3.
		velocity = Vector2(cos(angle)*(1 if left else -1),sin(angle))*pg.spd
		pg.bx = face+(2 if left else -2)
	if pg.bx>=0. and pg.bx<=800.: return
	var scorer = 1 if pg.bx<0. else 0
	var key = "s"+str(scorer)
	pg[key] += 1
	if pg[key]<3:
		pg.bx = 400.
		pg.by = 300.
		pg.spd = 6.5
		velocity = Vector2(1 if scorer else -1,randf_range(-.35,.35)).normalized()*pg.spd
		return
	pg.win = scorer
	state.phase = 4
	state.result_ticks = 0
	state.result = {"winners":[]}
	for p in state.players:
		if p.team==scorer: state.result.winners.append(p.name)
	for row in state.match.standings:
		row.gained = int(row.name in state.result.winners)
		row.points = row.gained
		row.rank = 1 if row.gained else state.result.winners.size()+1
	state.match.standings.sort_custom(func(a,b): return a.rank<b.rank)
