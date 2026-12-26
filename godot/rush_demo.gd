extends RefCounted

var ticks = 0
var targets = {}
var human = -1

func start(state):
	state.time_left = 45
	state.rush = {"cells":".".repeat(192),"pickup":-1,"kind":0,"boost":[0,0,0,0]}
	for p in state.players: targets[p.id] = Vector2(p.x,p.y)

func advance(state,seconds,selected):
	var stick = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if stick: human = selected
	while ticks<mini(2700,int(seconds*60)):
		ticks += 1
		step(state,stick)
	state.time_left = ceili((2700-ticks)/60.)

func step(state,stick):
	var r = state.rush
	if ticks%420==180:
		r.pickup = randi_range(1,10)*16+randi_range(1,14)
		r.kind = [-1,1].pick_random()
	var claims = {}
	var collecting = []
	for p in state.players:
		var id = p.id
		var pos = Vector2(p.x,p.y)
		if pos.distance_to(targets[id])<6.:
			targets[id] = Vector2(randf_range(30,770),randf_range(30,570))
		if r.pickup>=0 and id==int(ticks/420)%state.players.size():
			targets[id] = Vector2(r.pickup%16*50+25,int(r.pickup/16)*50+25)
		var dir = stick if id==human else pos.direction_to(targets[id])
		pos = (pos+dir*(6.5 if r.boost[id]>0 else 4.25)).clamp(Vector2(20,20),Vector2(780,580))
		p.x = pos.x
		p.y = pos.y
		var cell = int(p.x/50)+16*int(p.y/50)
		if cell==r.pickup: collecting.append(id)
		var brush = [cell]
		if r.boost[id]<0:
			if cell%16>0: brush.append(cell-1)
			if cell%16<15: brush.append(cell+1)
			if cell>=16: brush.append(cell-16)
			if cell<176: brush.append(cell+16)
		for index in brush:
			claims[index] = "." if claims.has(index) else str(id)
		r.boost[id] -= signi(r.boost[id])
	if collecting.size()==1:
		r.boost[collecting[0]] = r.kind*240
		r.pickup = -1
	for i in claims:
		if claims[i]!=".": r.cells[i] = claims[i]
	for p in state.players: p.score = r.cells.count(str(p.id))
