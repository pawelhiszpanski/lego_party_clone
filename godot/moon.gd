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
	state.race = {"ticks":0,"objects":[],"cars":[{},{},{},{}]}
	for i in state.players.size():
		var p = state.players[i]
		var car = {"u":-.18-.45*int(i/2),"lane":21. if i%2 else -21.,"speed":0.,"slide":0.,"steer":0.,"drift":false,"rank":i+1,"boost":0,"bump":0,"charge":0,"pad":-1,
			"item":0,"gate":-1,"shield":0,"spin":0,"slip":0,"immune":0,"flash":0,"aim":-1,"use_at":0}
		state.race.cars[p.id] = car
		locate(p,car)

func locate(p,c):
	var pos = at(c.u,c.lane)
	p.x = pos.x
	p.y = pos.y
	c.angle = angle(c.u)+c.slide*.13+c.steer*(.43 if c.drift else .12)
	c.lap = clampi(1+floori(c.u/N),1,3)

enum { EMPTY, ROCKET, MINE, OIL, SHIELD, NITRO }
var fire = false
var bot_items = true

func target(r,id):
	var aim = -1
	for j in 4:
		if not r.cars[j] or r.cars[j].u<=r.cars[id].u: continue
		if aim<0 or r.cars[j].u<r.cars[aim].u: aim = j
	return aim

func use_item(r,id):
	var c = r.cars[id]
	if not c.item or c.spin: return
	if c.item==SHIELD: c.shield = 240
	elif c.item==NITRO: c.boost = 120
	else:
		var missile = c.item==ROCKET
		if missile and c.aim<0: return
		r.objects.append({"type":c.item,"owner":id,"target":c.aim if missile else -1,
			"life":246 if missile else 360,"u":c.u if missile else c.u-.32,"lane":c.lane})
	c.item = EMPTY

func hit(c,type):
	if c.immune: return
	c.immune = 72
	if c.shield:
		c.shield = 0
		c.flash = 18
		return
	c.boost = 0
	c.charge = 0
	if type==OIL:
		c.slip = 45
		c.slide = -4. if c.lane>0 else 4.
	else:
		c.spin = 42 if type==MINE else 32
		c.speed *= .24

func update_objects(r):
	for i in range(r.objects.size()-1,-1,-1):
		var o = r.objects[i]
		o.life -= 1
		if o.type==ROCKET:
			if o.life>=210:
				o.u = r.cars[o.owner].u
				o.lane = r.cars[o.owner].lane
				continue
			var victim = r.cars[o.target]
			var gap = wrapf(victim.u-o.u,-N*.5,N*.5)
			var speed = maxf(.108,absf(gap)/(o.life+1))
			o.u = move_toward(o.u,o.u+gap,speed)
			o.lane = move_toward(o.lane,victim.lane,maxf(5.,absf(victim.lane-o.lane)/(o.life+1)))
			if absf(gap)<=speed and absf(victim.lane-o.lane)<12:
				hit(victim,ROCKET)
				o.life = 0
		else:
			for j in 4:
				var c = r.cars[j]
				if not c or j==o.owner or c.immune: continue
				if absf(wrapf(c.u-o.u,-N*.5,N*.5))<.195 and absf(c.lane-o.lane)<(27 if o.type==OIL else 21):
					hit(c,o.type)
					if o.type==MINE:
						o.life = 0
						break
		if o.life<=0: r.objects.remove_at(i)

func drive(c,id):
	for key in ["spin","slip","immune","shield","flash"]:
		c[key] = maxi(0,c[key]-1)
	var u = c.u
	var span = maxf(35,point(u-.06).distance_to(point(u+.06))/.12)
	var bend = clampf(angle_difference(angle(u-.06),angle(u+.06))/(.12*span),-.019,.019)
	var steer = clampf(bend*50.-(c.lane-18*sin(u*1.6+id*2.))*.045,-1,1)
	var drift = absf(bend)>.006 and id%2==0
	if human==id:
		steer = Input.get_axis("ui_left","ui_right")
		drift = Input.is_action_pressed("ui_accept")
	if c.spin or c.slip:
		drift = false
		c.charge = 0
		steer *= 0. if c.spin else .17
	c.drift = drift
	c.bump = maxi(0,c.bump-1)
	c.boost = maxi(0,c.boost-1)
	c.steer = lerpf(c.steer,steer,.24)
	if not drift:
		if c.charge>=15: c.boost = maxi(45,c.boost)
		c.charge = 0
	elif bend*c.steer>.0018 and c.speed>1.5: c.charge = mini(30,c.charge+1)
	var goal = (5.25 if c.boost else 3.38)-absf(bend)*(14 if drift else 42)
	if drift and absf(bend)<.003: goal -= .55
	if c.spin: goal = .64
	if c.slip: goal = 2.2
	c.speed = lerpf(c.speed,goal,.105 if c.speed>goal else .045)
	c.slide = lerpf(c.slide,c.steer*(2.45 if drift else 1.87)-bend*c.speed*c.speed*11,.085 if drift else .19)
	if c.slip: c.slide += .49*sin(c.slip*.22)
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
		if not c.spin and not c.slip: c.boost = maxi(40,c.boost)
		c.pad = section

func advance(state,seconds,selected):
	if fire or Input.get_axis("ui_left","ui_right") or Input.is_action_pressed("ui_accept"): human = selected
	var r = state.race
	while r.ticks<int(seconds*60):
		r.ticks += 1
		for p in state.players:
			var c = r.cars[p.id]
			c.aim = target(r,p.id)
			if (fire if human==p.id else bot_items and r.ticks>=c.use_at): use_item(r,p.id)
			drive(c,p.id)
			var section = floori(c.u)
			if section!=c.gate and section%N in [2,8,14]:
				c.gate = section
				if not c.item:
					c.item = randi_range(MINE if c.aim<0 else ROCKET,NITRO)
					c.use_at = r.ticks+randi_range(38,88)
			locate(p,c)
		fire = false
		update_objects(r)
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
