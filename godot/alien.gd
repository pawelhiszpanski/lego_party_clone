extends "res://parts.gd"

const Suit = preload("res://astronaut.gd")
const CREAM = "fff4de"
const INK = "171932"
var lens = Camera3D.new()
var saucers = []
var pets = []
var rotor
var glow = paint("aeffff",true)
var gold = paint("ffce29",true)
var shade = paint("17263775",true)

func build(texture,environment):
	position.x = 4010
	add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 14.5
	lens.environment = environment
	lens.position = Vector3(0,22,18)
	lens.look_at(global_position,Vector3.UP)
	lens.v_offset = .86
	var sky = paint("717bbb",true)
	sky.albedo_texture = texture
	shape(lens,Vector3(0,0,-46),Vector3(29,17,1),sky,"plane")
	box(self,Vector3(0,-.8,0),Vector3(17,1.3,12.85),"753f45")
	box(self,Vector3(0,-.27,0),Vector3(17.2,.46,13),"72b645")
	for j in 8:
		box(self,Vector3(-7+j*2,-.04,0),Vector3(2,.08,12.4),paint("57b753" if j%2 else "68c45c",true))
	var rng = RandomNumberGenerator.new()
	rng.seed = 193
	for j in 125:
		var pos = Vector3(rng.randf_range(-8,8),.02,rng.randf_range(-6,6))
		if j%4: box(self,pos,Vector3(.1,.04,.22),"a5e065").rotation.y = j*.6
		else:
			shape(self,pos,Vector3(.19,.13,.19),CREAM)
			shape(self,pos+Vector3(.13,0,.12),Vector3(.14,.11,.14),gold)
	for side in [-1,1]:
		for i in 2:
			var fence = mount(self,Vector3.ZERO)
			fence.rotation.y = PI*.5*i
			var n = 8-2*i
			var z = (6.2+2*i)*side
			for j in range(-n,n+1,2):
				box(fence,Vector3(j,.22,z),Vector3(.16,.53,.16),"fecc86")
			box(fence,Vector3(0,.27,z),Vector3(2*n,.14,.12),"ffe0a6")
		for i in 5:
			var tree = mount(self,Vector3(8.35*side,0,-5.7+i*2.7))
			disc(tree,.38,.26,.88,"784429")
			shape(tree,Vector3.UP*.99,Vector3(1.,1.55,1.),"189356" if i%2 else "28bb70","rock")
	var barn = mount(self,Vector3(-5.4,0,-6.2))
	box(barn,Vector3.UP*.59,Vector3(2.42,1.2,1.52),"e23442")
	for side in [-1,1]:
		box(barn,Vector3(.62*side,1.43,0),Vector3(1.58,.18,1.88),"293352").rotation.z = -.48*side
		box(barn,Vector3(0,.46,.79),Vector3(.085,1.25,.04),CREAM).rotation.z = side*.76
		box(barn,Vector3(.53*side,.5,.8),Vector3(.1,1,.05),CREAM)
	var mill = mount(self,Vector3(5.8,0,-6.35))
	disc(mill,.78,.88,1.6,CREAM)
	shape(mill,Vector3.UP*1.6,Vector3(1.13,.77,1.13),"ef4a39")
	rotor = mount(mill,Vector3(0,1.44,.58))
	for j in 4:
		var arm = mount(rotor,Vector3.ZERO)
		arm.rotation.z = j*PI/2
		box(arm,Vector3.UP*.72,Vector3(.17,1.15,.08),CREAM)
	shape(rotor,Vector3.ZERO,Vector3.ONE*.32,gold)
	for k in 13: make_pet(3 if k==12 else k%3)
	for i in 4: make_ship()
	visible = false

func make_pet(kind):
	var pet = mount(self,Vector3.ZERO)
	var mat = gold if kind==3 else CREAM
	var head = INK if kind==1 else mat
	var feet = []
	for side in [-1,1]:
		for z in [-1,1]:
			if kind==0 and z<0: continue
			feet.append(box(pet,Vector3(.18*side,.15,z*.25),Vector3(.13,.3,.14),"ffa51f" if kind==0 else INK))
	shape(pet,Vector3.UP*.51,Vector3(.81,.8,1.07),mat)
	box(pet,Vector3(0,.74,.48),Vector3(.62,.58,.54),head)
	for side in [-1,1]:
		shape(pet,Vector3(.19*side,.82,.755),Vector3(.09,.11,.06),glow if kind==1 else INK)
		if kind:
			box(pet,Vector3(.36*side,.89,.45),Vector3(.24,.13,.21),head).rotation.z = side*.38
		if kind>=2:
			box(pet,Vector3(.23*side,1.08,.44),Vector3(.1,.22,.11),"c28b4b")
			shape(pet,Vector3(.32*side,.62,-.13),Vector3(.22,.38,.4),INK if kind==2 else "f69b19")
		if kind==1:
			for z in 3: shape(pet,Vector3(.27*side,.62,z*.28-.34),Vector3.ONE*.46,CREAM)
	if kind==0:
		box(pet,Vector3(0,.69,.83),Vector3(.23,.13,.21),"ff8b18")
		box(pet,Vector3(0,1.11,.46),Vector3(.16,.24,.34),"ff2a39")
	elif kind>=2:
		box(pet,Vector3(0,.59,.78),Vector3(.54,.24,.19),"ff9d9a")
		for side in [-1,1]: box(pet,Vector3(side*.12,.59,.89),Vector3(.06,.07,.02),INK)
	if kind==3: halo(pet,1.42,.42,.053,gold)
	pets.append({"node":pet,"feet":feet,"shadow":disc(self,.016,.79,.015,shade)})

func make_ship():
	var root = mount(self,Vector3.ZERO)
	var hull = mount(root,Vector3.UP*1.84)
	var mat = paint("ffffff",true)
	var glass = paint("ffffff52",true)
	disc(hull,-.08,1.52,.23,INK)
	disc(hull,.04,1.69,.13,mat)
	shape(hull,Vector3.UP*.16,Vector3(1.31,.45,1.31),"364577")
	shape(hull,Vector3.UP*.38,Vector3(.93,.73,.93),glass)
	shape(hull,Vector3.UP*.42,Vector3.ONE*.56,mat)
	for j in 9:
		box(hull,Vector3(.74*sin(j*.698),.121,.74*cos(j*.698)),Vector3(.105,.058,.105),glow)
	var cone = CylinderMesh.new()
	cone.top_radius = .28
	cone.bottom_radius = 1.24
	cone.height = 1.72
	var beam = MeshInstance3D.new()
	beam.mesh = cone
	beam.material_override = glass
	root.add_child(beam)
	beam.position.y = .87
	var ring = halo(root,.05,1.21,.04,mat)
	disc(root,.028,1.24,.018,shade)
	saucers.append({"node":root,"hull":hull,"tint":mat,"glass":glass,"beam":beam,"ring":ring})

func at(p):
	return Vector3((p.x-400)*.02,0,(p.y-300)*.02)

func play(state,dt,t):
	rotor.rotation.z = t*.8
	var d = state.alien
	for ship in saucers: ship.node.visible = false
	for p in state.players:
		var i = int(p.id)
		var s = d.craft[i]
		var ship = saucers[i]
		ship.node.visible = true
		ship.node.position = at(p)
		var tint = Color(Suit.COLORS[p.color])
		ship.tint.albedo_color = Color.WHITE if s.flash>29 else tint
		ship.glass.albedo_color = Color(tint.lightened(.36),.51)
		ship.hull.rotation = Vector3(.02*s.stun*sin(t*34),t*1.8,.02*s.stun*cos(t*34))
		ship.hull.position.y = 1.84+.06*sin(t*5+i)
		ship.beam.visible = bool(s.beam)
		ship.ring.scale = Vector3.ONE*(1. if s.beam else .61)
	for k in 13:
		var a = d.animals[k]
		var pet = pets[k]
		var node = pet.node
		node.visible = not a.wait
		pet.shadow.visible = node.visible
		if not node.visible: continue
		var h = d.craft[int(a.owner)].progress*.01 if a.owner>=0 else 0.
		var pos = at(a)
		if a.owner>=0: pos = pos.lerp(saucers[int(a.owner)].node.position,h)
		pet.shadow.position = pos+Vector3.UP*.018
		node.position = pos+Vector3.UP*(1.71*h+.035*abs(sin(t*8+k)))
		node.rotation.y = PI/2-a.angle+6*h
		node.scale = Vector3.ONE*[.72,.92,1.03,1.14][int(a.kind)]*(1.-.67*h)
		for j in pet.feet.size(): pet.feet[j].rotation.x = .42*sin(t*9+j*PI+k)

func leave():
	visible = false
