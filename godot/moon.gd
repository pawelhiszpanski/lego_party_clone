extends RefCounted

# Identical Moon Circuit control polygon and lane units to racers.h.
const POINTS = [Vector2(410,495),Vector2(588,487),Vector2(691,470),Vector2(733,387),Vector2(688,304),Vector2(581,239),Vector2(543,168),Vector2(462,106),Vector2(328,114),Vector2(230,89),Vector2(101,129),Vector2(77,198),Vector2(119,251),Vector2(235,293),Vector2(272,346),Vector2(286,427),Vector2(323,481)]
const N = 17

static func point(u):
	var i = floori(u)
	return POINTS[posmod(i,N)].cubic_interpolate(POINTS[posmod(i+1,N)],POINTS[posmod(i-1,N)],POINTS[posmod(i+2,N)],u-i)

static func angle(u):
	return (point(u+.01)-point(u-.01)).angle()

static func at(u,lane):
	return point(u)+Vector2.from_angle(angle(u)+PI/2)*lane

var human = -1

func start(state):
	state.race = {"ticks":0,"cars":[{},{},{},{}]}
	for i in state.players.size():
		var p = state.players[i]
		var car = {"u":-.18-.45*int(i/2),"lane":21. if i%2 else -21.,"speed":0.,"slide":0.,"steer":0.,"drift":false,"rank":i+1,"boost":0,"bump":0,"charge":0,"pad":-1}
		state.race.cars[p.id] = car
		locate(p,car)

func locate(p,c):
	var pos = at(c.u,c.lane)
	p.x = pos.x
	p.y = pos.y
	c.angle = angle(c.u)+c.slide*.13+c.steer*(.43 if c.drift else .12)
	c.lap = clampi(1+floori(c.u/N),1,3)

func drive(c,id):
	var u = c.u
	var span = maxf(35,point(u-.06).distance_to(point(u+.06))/.12)
	var bend = clampf(angle_difference(angle(u-.06),angle(u+.06))/(.12*span),-.019,.019)
	var steer = clampf(bend*50.-(c.lane-18*sin(u*1.6+id*2.))*.045,-1,1)
	var drift = absf(bend)>.006 and id%2==0
	if human==id:
		steer = Input.get_axis("ui_left","ui_right")
		drift = Input.is_action_pressed("ui_accept")
	c.drift = drift
	c.bump = maxi(0,c.bump-1)
	c.boost = maxi(0,c.boost-1)
	c.steer = lerpf(c.steer,steer,.24)
	if not drift:
		if c.charge>=15: c.boost = 45
		c.charge = 0
	elif bend*c.steer>.0018 and c.speed>1.5: c.charge = mini(30,c.charge+1)
	var goal = (5.25 if c.boost else 3.38)-absf(bend)*(14 if drift else 42)
	if drift and absf(bend)<.003: goal -= .55
	c.speed = lerpf(c.speed,goal,.105 if c.speed>goal else .045)
	c.slide = lerpf(c.slide,c.steer*(2.45 if drift else 1.87)-bend*c.speed*c.speed*11,.085 if drift else .19)
	c.lane += c.slide
	if absf(c.lane)>35:
		c.lane = signf(c.lane)*35
		c.slide *= -.4
		if not c.bump:
			c.speed *= .58
			c.bump = 17
			c.charge = 0
	c.u += c.speed/(span*maxf(.66,1.-bend*c.lane))
	var section = floori(c.u)
	var seg = section%N
	if section!=c.pad and seg in [1,7,13] and c.u-section<.24 and absf(c.lane-(18 if seg==7 else -18))<15:
		c.boost = 40
		c.pad = section

func advance(state,seconds,selected):
	if Input.get_axis("ui_left","ui_right") or Input.is_action_pressed("ui_accept"): human = selected
	var r = state.race
	while r.ticks<int(seconds*60):
		r.ticks += 1
		for p in state.players:
			var c = r.cars[p.id]
			drive(c,p.id)
			locate(p,c)
		var best = -INF
		for p in state.players:
			var a = r.cars[p.id]
			best = maxf(best,a.u)
			a.rank = 1
			for q in state.players:
				var b = r.cars[q.id]
				if b.u>a.u: a.rank += 1
				if q.id<=p.id or Vector2(p.x,p.y).distance_to(Vector2(q.x,q.y))>=33: continue
				a.slide = -2.7 if a.lane<b.lane else 2.7
				b.slide = -a.slide
				if not a.bump and not b.bump:
					var impulse = (a.speed-b.speed)*.65
					a.speed -= impulse
					b.speed += impulse
					a.bump = 10
					b.bump = 10
		if best>=N*3:
			for p in state.players: p.score = int(r.cars[p.id].rank==1)
			return true
	return false
