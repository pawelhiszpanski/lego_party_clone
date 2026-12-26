extends RefCounted

var jump = false
var human = -1

func start(state):
	state.time_left = 45
	state.run = {"ticks":0,"runners":[]}
	for i in 4:
		state.run.runners.append({"distance":0.,"lane":(i-1.5)*34,"jump":0,"queued":0,"pad":-1,"boost":0,"stun":0,"guard":0})
	for p in state.players: place(p,state.run.runners[p.id])

func place(p,r):
	var row = int(r.distance/830.)
	var d = r.distance-row*830
	p.x = 720-minf(d,640) if row==1 else 80+minf(d,640)
	p.y = 110+190*row+maxf(0,d-640)+r.lane
	p.score = int(r.distance)

func advance(state,u,selected):
	var steer = Input.get_axis("ui_up","ui_down")
	if steer or jump: human = selected
	while state.run.ticks<mini(2700,int(u*60)):
		state.run.ticks += 1
		var t = state.run.ticks
		state.time_left = ceili((2700-t)/60.)
		var done = t>=2700
		for p in state.players:
			var r = state.run.runners[p.id]
			var row = int(r.distance/830.)
			var d = r.distance-row*830
			var manual = p.id==human
			var move = steer
			if manual:
				if jump: r.queued = 9
			else:
				var target = (38 if row==1 else -38) if d>144 and d<245 else (p.id-1.5)*31
				move = clampf((target-r.lane)/4.,-1.,1.)
				if (absf(d-87)<1. or absf(d-282)<1.5 or absf(d-480)<1.) and (row+p.id+int(d/150))%4!=0: r.queued = 9
			for k in ["guard","jump","queued"]: r[k] = maxi(0,r[k]-1)
			if r.stun:
				r.stun -= 1
				continue
			if r.queued and not r.jump:
				r.jump = 44
				r.queued = 0
			var angle = t*.044+row
			var dx = d-320
			var lane = r.lane+move*3.4
			var direction = -1 if row==1 else 1
			if not r.jump and Vector2(dx,lane).length()<70: lane -= dx*.044*direction
			lane = clampf(lane,-52,52)
			r.lane = lane
			if r.pad!=row and absf(d-222)<19 and absf(lane-(38 if row==1 else -38))<20 and not r.jump:
				r.pad = row
				r.boost = 52
			var low = r.jump<6 or r.jump>38
			var hammer = absf(d-120)<25 and absf(lane-52*sin(t*.058+row*2))<30
			var sweep = Vector2(dx,lane).length()<72 and absf(lane*cos(angle)+dx*direction*sin(angle))<16
			if not r.guard and ((hammer and (r.jump<12 or r.jump>32)) or (low and (sweep or absf(d-512)<13))):
				r.stun = 46
				r.guard = 154
				r.jump = 0
				r.boost = 0
				r.distance -= 20
			else:
				r.distance = minf(2300,r.distance+(2.65 if r.boost else 1.65))
				r.boost = maxi(0,r.boost-1)
			place(p,r)
			if p.score==2300: done = true
		jump = false
		if done: return true
	return false
