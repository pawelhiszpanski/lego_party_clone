extends RefCounted

var velocity = Vector2(6.5,2.1)
var controlled = -1
var accumulator = 0.

var serve = 0
var delay = 0

func start(state):
	state.pong = {"bx":400.,"by":300.,"py0":300.,"py1":300.,"s0":0,"s1":0,"win":-1,"spd":6.5}
	var n = state.players.size()
	var pg = state.pong
	for i in n: state.players[i].team = i
	if n<3: return
	var edges = [[150,50,150,550],[650,50,650,550],[150,550,650,550],[150,50,650,50]]
	if n==3: edges = [[400,50,100,550],[400,50,700,550],[100,550,700,550]]
	pg.merge({"sides":[],"hits":0,"losses":0,"missed":-1})
	for i in n:
		var e = edges[i]
		var a = Vector2(e[0],e[1])
		var line = Vector2(e[2],e[3])-a
		var normal = line.normalized().orthogonal()
		if normal.dot(Vector2(400,300)-a)<0: normal = -normal
		var side = {"id":state.players[i].id,"x":e[0],"y":e[1],"ex":e[2],"ey":e[3],
			"a":a,"axis":line.normalized(),"normal":normal,"length":line.length(),"lives":3,"pad":300.}
		position_pad(side)
		pg.sides.append(side)
	serve = randi()%n
	serve_ball(pg)

func position_pad(s):
	s.mid = 54.+(s.pad-44.)/512.*(s.length-108.)
	var pos = s.a+s.axis*s.mid-s.normal*16.
	s.px = pos.x
	s.py = pos.y

func serve_ball(pg):
	pg.bx = 400.
	pg.by = 390. if pg.sides.size()==3 else 300.
	pg.spd = 4.8
	serve = (serve+1)%pg.sides.size()
	while not pg.sides[serve].lives: serve = (serve+1)%pg.sides.size()
	var s = pg.sides[serve]
	velocity = (s.a+s.axis*s.length*randf_range(.24,.76)-Vector2(pg.bx,pg.by)).normalized()*pg.spd

func polygon_step(state,axis):
	var pg = state.pong
	var pos = Vector2(pg.bx,pg.by)
	var first = 1.
	var edge = -1
	for i in pg.sides.size():
		var s = pg.sides[i]
		var rel = pos-s.a
		var approach = -velocity.dot(s.normal)
		if s.lives:
			var target = 44.+512.*(rel.dot(s.axis)-54.)/(s.length-108.) if approach>0 else 300.
			s.pad = clampf(s.pad+axis*18. if i==controlled else move_toward(s.pad,target,3.2),44.,556.)
			position_pad(s)
		if approach<=0: continue
		var u = maxf(0.,rel.dot(s.normal)/approach)
		if u<=first:
			first = u
			edge = i
	if delay>0:
		delay -= 1
		return
	pos += velocity*first
	pg.bx = pos.x
	pg.by = pos.y
	if edge<0: return
	var side = pg.sides[edge]
	var offset = (pos-side.a).dot(side.axis)-side.mid
	if not side.lives: velocity = velocity.bounce(side.normal)
	elif absf(offset)<=64.:
		pg.spd = minf(14.,pg.spd*1.055)
		var angle = clampf(offset/54.,-1.,1.)*.96
		velocity = (side.normal*cos(angle)+side.axis*sin(angle))*pg.spd
	else:
		side.lives -= 1
		pg.missed = edge
		pg.losses += 1
		var alive = pg.sides.filter(func(s): return s.lives>0)
		if alive.size()==1: finish(state,pg.sides.find(alive[0]))
		else:
			serve_ball(pg)
			delay = 28
		return
	pg.hits += 1
	pg.bx += (400.-pg.bx)*.001
	pg.by += (300.-pg.by)*.001

func advance(state,dt,selected):
	var axis = Input.get_axis("ui_up","ui_down")
	for p in state.players:
		if p.id==selected and p.team>=2: axis = Input.get_axis("ui_left","ui_right")
	if axis:
		for p in state.players:
			if p.id==selected: controlled = p.team
	accumulator += dt
	while accumulator>=1./60. and state.phase==3:
		accumulator -= 1./60.
		if state.pong.has("sides"): polygon_step(state,axis)
		else: step(state,axis)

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
	finish(state,scorer)

func finish(state,scorer):
	state.pong.win = scorer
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
