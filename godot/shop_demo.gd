extends RefCounted

var action = false
var human = -1
var ticks = 0

func arrange(d):
	d.stock.resize(16)
	for q in 4:
		var goods = [0,1,2,3]
		goods.shuffle()
		for j in 4: d.stock[q%2*2+int(q/2)*8+j%2+4*int(j/2)] = goods[j]

func home(c):
	return Vector2(715 if c%2 else 85,520 if c>=2 else 80)

func start(state):
	state.time_left = 48
	state.shop = {"left":360,"buyers":[],"stock":[],"drops":[]}
	arrange(state.shop)
	state.shop.layout = state.shop.stock.duplicate()
	var first = randi()%4
	for i in 4: state.shop.buyers.append({})
	for i in state.players.size():
		var p = state.players[i]
		var c = [0,3,1,2][i]
		state.shop.buyers[p.id] = {"near":-1,"cool":0,"hit":0,"order":(first+i)%4,"carry":-1,"corner":c}
		p.x = home(c).x
		p.y = home(c).y

func advance(state,u,selected):
	var stick = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if stick or action: human = selected
	var d = state.shop
	while ticks<int(u*60):
		ticks += 1
		while d.drops and d.drops[0].expires<=ticks: d.drops.pop_front()
		for p in state.players:
			var b = d.buyers[p.id]
			b.cool = maxi(0,b.cool-1)
			var pos = Vector2(p.x,p.y)
			var target = home(b.corner)
			var best = 1000.
			var near = 68.
			b.near = -1
			for k in 16:
				if d.stock[k]<0: continue
				var spot = Vector2(235+110*(k%4),150+100*int(k/4))
				var dist = spot.distance_to(pos)
				if dist<near:
					b.near = k
					near = dist
				if b.carry<0 and d.stock[k]==b.order and dist<best:
					best = dist
					target = spot
			for drop in d.drops:
				var spot = Vector2(drop.x,drop.y)
				var dist = spot.distance_to(pos)
				if dist<near:
					b.near = drop.id
					near = dist
				if b.carry<0 and drop.kind==b.order and dist<best:
					best = dist
					target = spot
			var bot = p.id!=human
			pos += (pos.direction_to(target)*(3.6+p.id*.25) if bot else stick*5)
			p.x = clampf(pos.x,26,774)
			p.y = clampf(pos.y,26,574)
			if not bot and action and b.carry>=0:
				d.drops.append({"id":16+ticks,"kind":b.carry,"x":p.x,"y":p.y,"expires":ticks+360})
				b.carry = -1
			elif b.carry<0 and b.near>=0 and (best<49 if bot else action):
				if b.near<16:
					b.carry = d.stock[b.near]
					d.stock[b.near] = -1
				else:
					for drop in d.drops:
						if drop.id!=b.near: continue
						b.carry = drop.kind
						d.drops.erase(drop)
						break
			if b.carry>=0 and pos.distance_to(home(b.corner))<=74:
				b.hit = 3 if b.carry==b.order else -2
				if b.hit>0: b.order = (b.order+1)%4
				b.cool = 35
				b.carry = -1
				if not state.practice: p.score += b.hit
		action = false
		d.left = 360-ticks%360
		if not state.practice:
			state.time_left = 48-int(ticks/60)
			if ticks>=2880: return true
		if ticks%360==0:
			for k in 16:
				if d.stock[k]<0: d.stock[k] = d.layout[k]
	return false
