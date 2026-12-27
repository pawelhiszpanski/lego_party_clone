extends RefCounted

var pick = false
var charge = false
var human = -1
var ticks = 0

func supply(k):
	return {"x":270+85*(k%4)+randi_range(0,16),"y":225+130*int(k/4)+randi_range(0,20),
		"kind":5 if randi()%6==0 else randi_range(1,4),"timer":0}

func start(state):
	state.time_left = 60
	state.tower = {"bricks":[],"builders":[]}
	for i in 4:
		state.tower.builders.append({"x":80+640*(i%2),"y":100+400*int(i/2),"stack":"","carry":0,
			"aim":-1,"flight":0,"cooldown":0,"stun":0,"guard":0,"dash":0,"lock":0,"grab":0,"dir":Vector2(.8 if i%2==0 else -.8,.6 if i<2 else -.6)})
	for i in 8: state.tower.bricks.append(supply(i))
	state.tower.bricks[randi()%8].kind = 5
	for i in 4: state.tower.bricks.append({"kind":0,"timer":0,"x":0,"y":0})

	state.tower.bricks.append({"kind":0,"timer":0,"x":400,"y":300})

func pos(p):
	return Vector2(p.x,p.y)

func advance(state,u,selected):
	var stick = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if stick or pick or charge: human = selected
	while ticks<mini(int(u*60),3600):
		ticks += 1
		step(state,stick)
		pick = false
		charge = false
	state.time_left = ceili((3600-ticks)/60.)

func nearest(bricks,p):
	var best = INF
	var target = null
	for brick in bricks:
		if not brick.kind: continue
		var distance = pos(p).distance_to(pos(brick))
		if distance<best:
			best = distance
			target = brick
	return target

func step(state,stick):
	var blocks = state.tower.bricks
	var team = state.tower.builders
	if ticks%900==600: blocks[12] = {"kind":6,"timer":840,"x":400,"y":300}
	for k in blocks.size():
		if blocks[k].timer:
			blocks[k].timer -= 1
			if not blocks[k].timer:
				if k<8: blocks[k] = supply(k)
				else: blocks[k].kind = 0
	for p in state.players:
		var b = team[p.id]
		for key in ["lock","guard","cooldown","stun"]:
			if b[key]: b[key] -= 1
		if b.stun: continue
		var dir = stick
		var attack = charge
		if p.id!=human:
			var target = b if b.carry else nearest(blocks,p)
			if not b.carry:
				for rival in state.players:
					var other = team[rival.id]
					if p!=rival and not other.lock and other.stack.ends_with("5") and ticks%600<210: target = other
			dir = pos(p).direction_to(pos(target)) if target else Vector2.ZERO
			attack = target and pos(p).distance_to(pos(target))>180
		if not b.carry and (pick or p.id!=human): b.grab = 12
		if not b.dash and dir: b.dir = dir.normalized()
		if attack and not b.cooldown:
			b.cooldown = 150
			b.dash = 11
		var point = (pos(p)+(b.dir*11 if b.dash else dir*4.7)).clamp(Vector2(20,20),Vector2(780,580))
		p.x = point.x
		p.y = point.y
	var hits = {}
	for p in state.players:
		var b = team[p.id]
		if not b.dash: continue
		b.dash -= 1
		for rival in state.players:
			if p.id!=rival.id and not team[rival.id].guard and pos(p).distance_to(pos(rival))<46: hits[rival.id] = true
	for k in state.players.size():
		var p = state.players[(k+ticks)%state.players.size()]
		var b = team[p.id]
		if hits.has(p.id):
			b.stun = 33
			b.guard = 90
			b.dash = 0
			b.grab = 0
			if b.carry==6: blocks[8+p.id] = {"x":p.x,"y":p.y,"kind":b.carry,"timer":360}
			b.carry = 0
		if b.flight:
			b.flight -= 1
			if not b.flight:
				var victim = team[b.victim]
				for rival in state.players:
					if rival.id!=b.victim: continue
					for j in mini(5,victim.stack.length()):
						rival.score -= 3 if victim.stack.ends_with("5") else 1
						victim.stack = victim.stack.left(-1)
		if b.stun: continue
		if b.grab and not b.carry:
			b.grab -= 1
			var block = nearest(blocks,p)
			if block and pos(p).distance_to(pos(block))<56:
				b.carry = block.kind
				block.kind = 0
				block.timer = 45
			else:
				for rival in state.players:
					var other = team[rival.id]
					if rival.id==p.id or other.lock or not other.stack or pos(p).distance_to(pos(other))>69: continue
					b.carry = int(other.stack[-1])
					other.stack = other.stack.left(-1)
					other.lock = 120
					rival.score -= 3 if b.carry==5 else 1
					break
			if b.carry: b.grab = 0
		if b.carry==6:
			var best = -2.
			b.aim = -1
			for rival in state.players:
				if rival.id==p.id or not team[rival.id].stack: continue
				var dot = b.dir.dot(pos(p).direction_to(pos(team[rival.id])))
				if dot>best:
					best = dot
					b.aim = rival.id
			if b.aim>=0 and not b.flight and (pick if human==p.id else true):
				b.victim = b.aim
				b.launch = {"x":p.x,"y":p.y}
				b.flight = 30
				b.carry = 0
		elif b.carry and pos(p).distance_to(pos(b))<=69:
			p.score += 3 if b.carry==5 else 1
			b.stack += str(b.carry)
			b.carry = 0
