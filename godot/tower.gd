extends "res://arena3d.gd"

var rockets = []
var arrows = []
var palette = []

func missile():
	var node = mount(self,Vector3.ZERO)
	shape(node,Vector3.ZERO,Vector3(.4,.99,.4),"f9faff")
	shape(node,Vector3.UP*.37,Vector3(.37,.45,.37),"ff294b")
	for side in [-1,1]:
		box(node,Vector3(side*.2,-.28,0),Vector3(.13,.33,.2),"ff294b")
	disc(node,-.43,.34,.14,gold)
	halo(node,-.55,.29,.035,gold)
	rockets.append(node)
	return node
var supply = []
var bases = []
var loads = []
var stacks = []
var sparks = []
var zoom = 0.

func brick(parent):
	var node = mount(parent,Vector3.ZERO)
	box(node,Vector3.UP*.13,Vector3(1.13,.25,.69),steel)
	for i in 3:
		for side in [-1,1]:
			var stud = disc(node,.285,.215,.085,steel)
			stud.position.x = (i-1)*.36
			stud.position.z = side*.17
	return node

func set_kind(node,kind):
	if node.get_meta("kind",-1)==kind: return
	node.set_meta("kind",kind)
	for part in node.get_children(): part.material_override = palette[int(kind)]

func build(texture,environment):
	super.build(texture,environment)
	position.x = 1300
	palette = [steel,paint("ff395e"),paint("219cff"),paint("11e697"),paint("ad55ff"),paint("ffcb27",true)]
	for i in 13:
		missile()
		var node = brick(self)
		supply.append(node)
	for i in 4:
		var actor = crew[i]
		missile()
		missile()
		var arrow = mount(self,Vector3.ZERO)
		box(arrow,Vector3(0,0,.98),Vector3(.13,.08,.88),gold)
		for side in [-1,1]:
			box(arrow,Vector3(.17*side,0,1.35),Vector3(.13,.1,.56),gold).rotation.y = -side*.74
		halo(arrow,.0,.22,.04,actor.ring_color)
		arrows.append(arrow)
		actor.show_rewards = false
		var base = mount(self,Vector3.ZERO)
		disc(base,.014,2.77,.035,"101734")
		halo(base,.047,1.34,.04,actor.ring_color)
		halo(base,.05,1.19,.015,actor.ring_color)
		bases.append(base)
		stacks.append([])
		var held = brick(actor)
		held.scale = Vector3.ONE*.72
		held.position = Vector3(0,1.46,0)
		loads.append(held)
		var burst = []
		for j in 9: burst.append(box(self,Vector3.ZERO,Vector3.ONE*.12,actor.ring_color))
		sparks.append(burst)
	for side in [-1,1]:
		for i in 8:
			box(self,Vector3((i-3.5)*.86,.014,side*2.7),Vector3(.58,.018,.072),gold if i%2 else ice)

func play(state,dt,t):
	super.play(state,dt,t)
	for rocket in rockets: rocket.visible = false
	for arrow in arrows: arrow.visible = false
	var height = 0
	for k in supply.size():
		var item = state.tower.bricks[k]
		var node = supply[k]
		if item.kind==6:
			node.visible = false
			var pickup = rockets[k]
			pickup.visible = true
			pickup.position = place(item)+Vector3.UP*(.83+.13*sin(t*5))
			pickup.rotation.y = t*3
			continue
		node.visible = item.kind>0
		if node.visible:
			set_kind(node,item.kind)
			node.position = place(item)+Vector3.UP*(.15+.09*sin(t*4+k))
			node.rotation.y = .3*sin(t*2+k)
			node.scale = Vector3.ONE*(.99 if item.kind==5 else .77)
	for i in 4:
		bases[i].visible = false
		for bit in sparks[i]: bit.visible = false
	for p in state.players:
		var i = int(p.id)
		var b = state.tower.builders[i]
		var actor = crew[i]
		var base = bases[i]
		base.visible = true
		base.position = place(b)
		var layers = stacks[i]
		var changed = layers.size()!=b.stack.length()
		while layers.size()>b.stack.length(): layers.pop_back().queue_free()
		while layers.size()<b.stack.length():
			var layer = brick(base)
			layer.set_meta("born",t)
			layers.append(layer)
		var y = .07
		for j in layers.size():
			var layer = layers[j]
			var kind = int(b.stack[j])
			set_kind(layer,kind)
			var h = 3 if kind==5 else 1
			var age = minf(1.,(t-layer.get_meta("born"))*3.5)
			layer.position = Vector3(-.74 if i%2==0 else .74,y+1.15*(1.-age*age),-.27)
			layer.rotation.y = PI*.5 if j%2 else 0.
			layer.scale = Vector3(1.,h*.78,1.)
			y += h*.21
		height = maxi(height,int(p.score))
		loads[i].visible = b.carry>0 and b.carry!=6
		if loads[i].visible: set_kind(loads[i],b.carry)
		if b.carry==6:
			var held = rockets[13+i*2]
			held.visible = true
			held.position = place(p)+Vector3.UP*1.6
			if b.aim>=0:
				var arrow = arrows[i]
				var delta_pos = place(state.tower.builders[int(b.aim)])-place(p)
				arrow.visible = true
				arrow.position = place(p)+Vector3.UP*.48
				arrow.rotation.y = atan2(delta_pos.x,delta_pos.z)
		if b.get("flight",0)>0:
			var shot = rockets[14+i*2]
			var end = place(state.tower.builders[int(b.victim)])
			var start = place(b.launch)
			var u = 1.-b.flight/30.
			shot.visible = true
			shot.position = start.lerp(end,u)+Vector3.UP*(1.4+2.*sin(PI*u))
			shot.rotation.y = atan2(end.x-start.x,end.z-start.z)
			shot.rotation.x = PI*.5-.6*cos(PI*u)
		actor.badge.position.y = 1.99 if b.carry else 1.54
		actor.body.rotation.z = -1.32 if b.stun else (.32 if b.dash else 0.)
		actor.suit.albedo_color = Color.WHITE if b.stun and int(t*12)%2 else actor.tint
		if changed: base.set_meta("burst",t)
		var age = t-base.get_meta("burst",-10.)
		if age<.46:
			for j in sparks[i].size():
				var piece = sparks[i][j]
				piece.visible = true
				piece.position = base.position+Vector3(sin(j*2.4)*age*3,y+age*(4+j%3)-12*age*age,cos(j*2.4)*age*3)
				piece.rotation = Vector3(age*8,j,t)
	zoom = lerpf(zoom,maxf(0.,height*.21-1.),1.-exp(-dt*3.))
	lens.size = 13.65+.72*zoom
	lens.v_offset = .35+.31*zoom
	lens.get_child(0).scale = Vector3(29,16.5,1)*(lens.size/13.65)

func leave():
	super.leave()
	zoom = 0.
	for layers in stacks:
		for layer in layers: layer.queue_free()
		layers.clear()
