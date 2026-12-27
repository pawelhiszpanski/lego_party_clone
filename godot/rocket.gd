extends "res://parts.gd"

const Suit = preload("res://astronaut.gd")
const UNIT = .027
var lens = Camera3D.new()
var rocks = []
var ships = []
var shuttle
var frost = paint("86faff",true)
var sun = paint("ffae32",true)

func build(texture,environment):
	position.x = 2800
	add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 14
	lens.position.z = 24
	lens.environment = environment
	var sky = paint("9286bd",true)
	sky.albedo_texture = texture
	shape(self,Vector3(0,0,-12),Vector3(26,15,1),sky,"plane")
	for side in [-1,1]:
		box(self,Vector3(side*10.88,0,1),Vector3(.055,14,.05),frost)
	for i in 4:
		var row = []
		for j in 8:
			var stone = mount(self,Vector3.ZERO)
			shape(stone,Vector3.ZERO,Vector3.ONE*2.12,["74699c","525683","9286bc"][j%3],"rock")
			for a in 3:
				shape(stone,Vector3(.54*sin(a*2+j),.54*cos(a*2+j),.72),Vector3(.49,.39,.33),"45416a","rock")
			row.append(stone)
		rocks.append(row)
		var ship = mount(self,Vector3.ZERO)
		var pilot = Suit.new()
		ship.add_child(pilot)
		pilot.build_suit()
		pilot.scale = Vector3.ONE*.32
		pilot.position = Vector3(0,-.55,.37)
		for side in [-1,1]:
			shape(ship,Vector3(.32*side,-.13,0),Vector3(.36,.95,.45),pilot.suit)
			box(ship,Vector3(side*.32,-.49,0),Vector3(.31,.18,.36),"192044")
		shape(ship,Vector3.ZERO,Vector3(.7,1.53,.61),pilot.suit)
		var plume = mount(ship,Vector3.DOWN*.54)
		for side in [-1,1]:
			shape(plume,Vector3(side*.32,-.37,0),Vector3(.21,1,.22),frost)
			shape(plume,Vector3(side*.32,-.17,.09),Vector3(.15,.55,.16),sun)
		var marker = Label3D.new()
		add_child(marker)
		marker.text = "▼"
		marker.font_size = 82
		marker.pixel_size = .012
		marker.outline_size = 22
		marker.no_depth_test = true
		ships.append({"marker":marker,"root":ship,"pilot":pilot,"plume":plume})
	shuttle = mount(self,Vector3.ZERO)
	shape(shuttle,Vector3.UP*.85,Vector3(6,1.58,1.68),"eefaff")
	shape(shuttle,Vector3(-1.75,1.04,.49),Vector3(1.39,.81,.82),"1a356c")
	for side in [-1,1]:
		box(shuttle,Vector3(1.39,.85+side*.8,0),Vector3(.81,1.65,.3),"ff653e").rotation.z = side*.59
		shape(shuttle,Vector3(3,.85+side*.3,0),Vector3(1.4,.37,.45),frost)
	box(shuttle,Vector3(0,.27,.68),Vector3(3.62,.65,.3),"142446")
	box(shuttle,Vector3(0,0,.92),Vector3(3.62,.1,.13),frost)
	for i in 6: box(shuttle,Vector3(i*.59-1.5,.4,.9),Vector3(.32,.08,.08),sun)

func play(state,dt,t):
	var data = state.rocket
	var center = data.floor+183.
	var slot = 0
	for k in 14:
		var y = (200*(k+1)-center)*UNIT
		if abs(y)>8: continue
		for j in 8:
			var stone = rocks[slot][j]
			var side = 1 if j%2 else -1
			var index = int(j/2)
			var x = data.gaps[k]+side*(106+index*52) if index<2 else 400+side*(400-(index-2)*44)
			stone.visible = x>=-36 and x<=836
			stone.position = Vector3((x-400)*UNIT,y,0)
			stone.rotation = Vector3(sin(j+k)*.54,j*.87,j*4+k+t*.43)
			stone.scale = Vector3(1.,.86+.15*sin(j+k),1.)
		slot += 1
	for k in range(slot,4):
		for stone in rocks[k]: stone.visible = false
	shuttle.position.y = (3000-center)*UNIT
	for ship in ships:
		ship.root.visible = false
		ship.marker.visible = false
	var markers = []
	for p in state.players:
		var s = data.pilots[int(p.id)]
		var ship = ships[int(p.id)]
		ship.root.visible = p.y>=data.floor
		ship.root.position = Vector3((p.x-400)*UNIT,(p.y-center)*UNIT,1.4)
		ship.root.rotation.z = -.1*s.vx+.04*s.bump*sin(t*65)
		ship.pilot.customize(p)
		ship.marker.visible = not ship.root.visible
		ship.marker.modulate = ship.pilot.tint
		if ship.marker.visible:
			var spot = Vector3(ship.root.position.x,-4.76+.08*sin(t*6),2)
			for row in 3:
				if not markers.any(func(other): return other.distance_to(spot)<.75): break
				spot.y += .8
			markers.append(spot)
			ship.marker.position = spot
		ship.pilot.blink_eyes(t)
		ship.plume.visible = bool(s.jet)
		ship.plume.scale.y = 1+.21*sin(t*48+p.id)

func leave():
	visible = false
