extends "res://arena3d.gd"

var stalls = []
var loose = {}
var bases = []
var cargo = []
var paints = [paint("51eeff",true),paint("ffb833",true),paint("78ff84",true),paint("ff75db",true)]
var dark = paint("151534")
var silver = paint("c7d7f3")

func build(texture,environment):
	super.build(texture,environment)
	position.x = 3200
	deck_mesh.material_override = shader_mat(preload("res://market.gdshader"))
	for i in 4:
		var base = mount(self,Vector3(6.3 if i%2 else -6.3,0,4.4 if i>=2 else -4.4))
		var tint = paint("ffffff",true)
		disc(base,.035,3.04,.07,dark)
		halo(base,.095,1.46,.068,tint)
		halo(base,.09,1.21,.025,tint)
		for a in 8:
			var pole = mount(base,Vector3.ZERO)
			pole.rotation.y = TAU*a/8
			box(pole,Vector3(0,.15,1.41),Vector3(.32,.14,.12),tint)
		bases.append({"root":base,"tint":tint})
	for k in 16:
		var root = mount(self,Vector3(k%4*2.2-3.3,0,int(k/4)*2.-3.))
		disc(root,.06,1.65,.12,dark)
		var rim = halo(root,.14,.78,.038,ice)
		var goods = []
		for kind in 4:
			var item = mount(root,Vector3.UP*.87)
			goods.append(item)
			item.scale = Vector3.ONE*.8
			match kind:
				0:
					for side in [-1,1]:
						var gem = box(item,Vector3(side*.2,0,0),Vector3(.34,.81,.34),paints[0] if side==1 else "2288ff")
						gem.rotation.z = -side*.36
					box(item,Vector3.UP*.18,Vector3(.38,.94,.38),silver).rotation.y = .76
				1:
					shape(item,Vector3.ZERO,Vector3.ONE*.92,"ff7d18")
					halo(item,0,.7,.073,paints[1]).rotation.z = .38
				2:
					disc(item,0,.56,.91,paints[2])
					for side in [-1,1]: disc(item,.43*side,.65,.16,dark)
					disc(item,.56,.25,.13,silver)
					for a in 4:
						var pivot = mount(item,Vector3.ZERO)
						pivot.rotation.y = a*PI/2
						box(pivot,Vector3(0,0,.28),Vector3(.095,.49,.04),dark).rotation.z = -.34
				3:
					shape(item,Vector3.UP*.14,Vector3(.84,.72,.84),"ae36d9")
					disc(item,0,1.35,.2,silver)
					halo(item,0,.65,.065,paints[3])
					for a in 5:
						shape(item,Vector3(.5*sin(a*TAU/5),.11,.5*cos(a*TAU/5)),Vector3.ONE*.13,paints[3])
		stalls.append({"goods":goods,"rim":rim})
	for i in 4:
		crew[i].show_rewards = false
		var carry = []
		var order = []
		for model in stalls[0].goods:
			var clone = model.duplicate()
			crew[i].add_child(clone)
			clone.position = Vector3(.56,1.23,.38)
			clone.scale = Vector3.ONE*.6
			carry.append(clone)
			var sample = model.duplicate()
			bases[i].root.add_child(sample)
			sample.position = Vector3(0,1.84,0)
			order.append(sample)
		bases[i].order = order
		cargo.append(carry)

func play(state,dt,t):
	super.play(state,dt,t)
	for base in bases: base.root.visible = false
	for k in 16:
		var slot = stalls[k]
		var kind = int(state.shop.stock[k])
		slot.rim.material_override = dark if kind<0 else paints[kind]
		for j in 4:
			var item = slot.goods[j]
			item.visible = j==kind
			if not item.visible: continue
			item.rotation.y = t*1.6+k
			item.position.y = .89+.1*sin(t*3+k)
	var active = {}
	for drop in state.shop.get("drops",[]):
		var key = Vector2i(drop.id,drop.kind)
		active[key] = true
		if not loose.has(key):
			var model = stalls[0].goods[int(drop.kind)].duplicate()
			add_child(model)
			model.visible = true
			loose[key] = model
		loose[key].position = place(drop)+Vector3.UP*(.54+.07*sin(t*4))
		loose[key].rotation.y = t*2
	for key in loose.keys():
		if not active.has(key):
			loose[key].queue_free()
			loose.erase(key)
	for p in state.players:
		var b = state.shop.buyers[int(p.id)]
		var base = bases[int(b.corner)]
		base.root.visible = true
		base.tint.albedo_color = crew[int(p.id)].tint
		for j in 4:
			base.order[j].visible = j==b.order
			base.order[j].rotation.y = t
			cargo[int(p.id)][j].visible = j==b.carry
		if b.near>=0 and b.near<16 and b.carry<0: stalls[int(b.near)].rim.material_override = crew[int(p.id)].ring_color
