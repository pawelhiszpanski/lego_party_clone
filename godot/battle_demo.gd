extends RefCounted

var ticks = 0
var human = -1
var spawn = {}
var cover = [[205,100,43],[595,100,43],[80,220,43],[720,220,43],[400,300,61],[80,380,43],[720,380,43],[205,500,43],[595,500,43]]

func start(state):
	state.time_left = 60
	state.battle = {"cover":cover,"guns":[{},{},{},{}]}
	for i in 4:
		state.battle.guns[i] = {"hp":4,"shield":0,"dodge":0,"cooldown":0,"reload":0,"out":0,"hit":0,"beam":0,"aim":-1,"dir":Vector2.RIGHT if i%2==0 else Vector2.LEFT}
	for p in state.players: spawn[p.id] = Vector2(p.x,p.y)

func visible_target(a,b):
	for wall in cover:
		var center = Vector2(wall[0],wall[1])
		if center.distance_to(Geometry2D.get_closest_point_to_segment(center,a,b))<=wall[2]: return false
	return true

func advance(state,u,selected):
	var stick = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var fire = Input.is_key_pressed(KEY_SPACE)
	var evade = Input.is_key_pressed(KEY_SHIFT)
	if stick or fire or evade: human = selected
	while ticks<mini(int(u*60),3600):
		ticks += 1
		step(state,stick,fire,evade)
	state.time_left = ceili((3600-ticks)/60.)

func step(state,stick,fire,evade):
	var guns = state.battle.guns
	for p in state.players:
		var g = guns[p.id]
		if g.out:
			g.out -= 1
			if not g.out:
				p.x = spawn[p.id].x
				p.y = spawn[p.id].y
				g.hp = 4
				g.shield = 90
			continue
		var pos = Vector2(p.x,p.y)
		var a = ticks*.013+p.id*1.57
		var dir = stick if p.id==human else pos.direction_to(Vector2(400+320*cos(a),300+230*sin(a)))
		if dir and not g.dodge: g.dir = dir.normalized()
		if not g.cooldown and (evade if human==p.id else (ticks+41*p.id)%179==0):
			g.cooldown = 120
			g.dodge = 12
		pos += g.dir*10 if g.dodge else dir*4.2
		pos = pos.clamp(Vector2(20,20),Vector2(780,580))
		for wall in cover:
			var center = Vector2(wall[0],wall[1])
			if center.distance_to(pos)<wall[2]+21: pos = center+center.direction_to(pos)*(wall[2]+21)
		p.x = pos.x
		p.y = pos.y
	var shots = []
	for p in state.players:
		var g = guns[p.id]
		g.aim = -1
		if g.out or g.dodge: continue
		var best = INF
		var a = Vector2(p.x,p.y)
		for q in state.players:
			var v = guns[q.id]
			if p.id==q.id or v.out or v.dodge or v.shield: continue
			var b = Vector2(q.x,q.y)
			if a.distance_to(b)<best and visible_target(a,b):
				best = a.distance_to(b)
				g.aim = q.id
				if not g.beam: g.ray = [p.x,p.y,q.x,q.y]
		if g.aim>=0 and not g.reload and (fire or human!=p.id):
			g.reload = 23
			g.beam = 8
			shots.append(p)
	for p in shots:
		var g = guns[p.id]
		g.shield = 0
		var victim = guns[g.aim]
		if victim.hp<=0: continue
		victim.hp -= 1
		victim.hit = 10
		if victim.hp==0:
			p.score += 1
			victim.out = 91
			victim.cooldown = 0
	for g in guns:
		for key in ["shield","dodge","cooldown","reload","hit","beam"]:
			if g[key]: g[key] -= 1
