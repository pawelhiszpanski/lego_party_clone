extends RefCounted

const Tiles = preload("res://falling_floor.gd")
var order = []
var goals = {}
var next_drop = Tiles.FIRST_DROP
var controlled = -1

func neighbors(i):
	var cells = []
	if i%8>0: cells.append(i-1)
	if i%8<7: cells.append(i+1)
	if i>=8: cells.append(i-8)
	if i<40: cells.append(i+8)
	return cells

func start(state):
	var f = state.floor
	f.alive = 0
	f.fell_at = [-1,-1,-1,-1]
	for p in state.players:
		f.alive |= 1<<p.id
		p.x = 50+700*(p.id%2)
		p.y = 50+500*int(p.id/2)
	# Grow a connected island and peel it away in reverse, as in server.c.
	order = [randi_range(0,47)]
	while order.size()<48:
		var frontier = []
		for i in order:
			for n in neighbors(i):
				if n not in order and n not in frontier: frontier.append(n)
		order.append(frontier.pick_random())

func step_to_safety(i,tiles):
	var queue = [i]
	var first = {i:i}
	while queue:
		var cell = queue.pop_front()
		if tiles[cell]=="s": return first[cell]
		for n in neighbors(cell):
			if tiles[n]!="x" and not first.has(n):
				first[n] = n if cell==i else first[cell]
				queue.append(n)
	return i

func advance(state,seconds,selected):
	var f = state.floor
	var direction = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if direction: controlled = selected
	while f.ticks<int(seconds*60) and state.phase==8:
		f.ticks += 1
		if f.ticks==next_drop-Tiles.WARNING:
			for j in range(1,int(order.size()/3)+2):
				f.tiles[order[-j]] = "w"
		if f.ticks==next_drop:
			while order and f.tiles[order.back()]=="w":
				f.tiles[order.pop_back()] = "x"
			next_drop += Tiles.INTERVAL
		var survivors = []
		var fallen = []
		for p in state.players:
			if not (f.alive & (1<<p.id)): continue
			var pos = Vector2(p.x,p.y)
			var cell = Tiles.index_at(p.x,p.y)
			if p.id==controlled:
				pos = (pos+direction*(280./60.)).clamp(Vector2(20,20),Vector2(780,580))
			elif f.tiles[cell]!="x":
				if not goals.has(p.id) or pos.distance_to(goals[p.id])<.1:
					var target = step_to_safety(cell,f.tiles)
					goals[p.id] = Tiles.center(target)
				pos = pos.move_toward(goals[p.id],(129.+12*p.id)/60.)
			p.x = pos.x
			p.y = pos.y
			if f.tiles[Tiles.index_at(p.x,p.y)]=="x":
				f.alive &= ~(1<<p.id)
				f.fell_at[p.id] = f.ticks
				fallen.append(p.name)
			else: survivors.append(p.name)
		if survivors.size()<=1 and (state.players.size()>1 or not survivors):
			var winners = survivors if survivors else fallen
			state.phase = 4
			state.result_ticks = 0
			state.result = {"winners":winners}
			for row in state.match.standings:
				row.gained = int(row.name in winners)
				row.points = row.gained
				row.rank = 1 if row.gained else winners.size()+1
			state.match.standings.sort_custom(func(a,b): return a.rank<b.rank)
