extends RefCounted

const DIR = [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
var occupied = {}
var human = -1
var step = 0

func start(state):
	var grid = [[5,5,0],[34,24,2],[34,5,1],[5,24,3]]
	state.trails = {"ticks":0,"period":10,"riders":[]}
	for i in 4: state.trails.riders.append({"alive":false,"crash":0})
	for i in state.players.size():
		var p = state.players[i]
		var s = grid[i]
		var cell = Vector2i(s[0],s[1])
		state.trails.riders[p.id] = {"sx":s[0],"sy":s[1],"cell":cell,"dir":s[2],"alive":true,"turn":0,"path":"","crash":0}
		occupied[cell] = true
		p.x = 10+20*cell.x
		p.y = 10+20*cell.y

func turn(state,id,value):
	var bike = state.trails.riders[id]
	if bike.alive and not bike.turn:
		human = id
		bike.turn = value

func clear_cell(cell):
	return Rect2i(0,0,40,30).has_point(cell) and not occupied.has(cell)

func choose(bike):
	var best = -1.
	var choice = 0
	for delta in [0,-1,1]:
		var dir = DIR[(bike.dir+delta+4)%4]
		var space = 0
		while space<12 and clear_cell(bike.cell+dir*(space+1)): space += 1
		var score = space+randf()*3.+(1.7 if not delta else 0.)
		if space and score>best:
			best = score
			choice = delta
	return choice

func advance(state,u,selected):
	var r = state.trails
	while r.ticks<int(u*60):
		r.ticks += 1
		step += 1
		var targets = {}
		for p in state.players:
			var b = r.riders[p.id]
			if not b.alive: continue
			var dir = DIR[b.dir]
			var pos = Vector2(b.cell)+Vector2(dir)*step/r.period
			p.x = 10+pos.x*20
			p.y = 10+pos.y*20
			var next = b.cell+dir
			targets[next] = targets.get(next,0)+1
		if step<r.period: continue
		step = 0
		r.period = maxi(5,10-int(r.ticks/360))
		var survivors = 0
		for p in state.players:
			var b = r.riders[p.id]
			if not b.alive: continue
			var next = b.cell+DIR[b.dir]
			if targets[next]>1 or not clear_cell(next):
				b.alive = false
				b.crash = r.ticks
				p.x = 10+20*b.cell.x
				p.y = 10+20*b.cell.y
			else:
				survivors += 1
				b.path += str(b.dir)
				b.cell = next
				occupied[next] = true
		if survivors<=1:
			for p in state.players:
				var b = r.riders[p.id]
				p.score = int(b.alive or (not survivors and b.crash==r.ticks))
			return true
		for p in state.players:
			var b = r.riders[p.id]
			if not b.alive: continue
			if p.id!=human and (p.id!=selected or r.ticks>=150): b.turn = choose(b)
			b.dir = (b.dir+b.turn+4)%4
			b.turn = 0
	return false
