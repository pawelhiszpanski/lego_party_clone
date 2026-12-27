extends "res://parts.gd"

const Suit = preload("res://astronaut.gd")
const UNIT = .029
var lens = Camera3D.new()
var ships = []
var pads = []
var castaway = Suit.new()
var arrow
var beacon_lights = []
var frost = paint("88faff",true)
var sun = paint("ffb642",true)
var white = paint("ffffff",true)

func build(texture,environment):
	position.x = 3600
	add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 14.
	lens.environment = environment
	lens.position.z = 24
	var sky = paint("7096b5",true)
	sky.albedo_texture = texture
	shape(self,Vector3(0,0,-13),Vector3(26,15,1),sky,"plane")
	shape(self,Vector3(-7.3,2.4,-9),Vector3.ONE*4.55,"34bcd8")
	var ring = halo(self,0,2.95,.095,frost)
	ring.position = Vector3(-7.3,2.4,-9)
	ring.rotation = Vector3(.26,0,.37)
	for j in 35:
		var peak = shape(self,Vector3(j*.79-13,-5,-5),Vector3(2.4,6.+3.*sin(j*.8),2.3),"263565","rock")
		peak.rotation.z = .3*sin(j)
	for i in 7:
		var pad = mount(self,Vector3.ZERO)
		box(pad,Vector3.DOWN*3.6,Vector3(2.74,7.,1.55),"54216e")
		for j in 7:
			var gem = shape(pad,Vector3((j%3-1)*.84,-1.92-int(j/3)*1.8,.66),Vector3(1.33,3.54,1.3),["b243b8","762e94","e556ab"][(i+j)%3],"rock")
			gem.rotation.z = .19*sin(i+j*4)
		var mat = paint("fa78cd",true)
		box(pad,Vector3.DOWN*.22,Vector3(2.94,.075,2.1),mat)
		box(pad,Vector3.DOWN*.12,Vector3(2.82,.24,1.94),mat)
		for j in 3:
			box(pad,Vector3((j-1)*.51,-.39,1.35),Vector3(.32,.08,.08),mat)
		var lights = mount(pad,Vector3.ZERO)
		for edge in [-1,1]:
			box(lights,Vector3(edge*1.35,.27,0),Vector3(.075,.62,.12),white)
			shape(lights,Vector3(edge*1.35,.6,0),Vector3.ONE*.2,white)
		beacon_lights.append(lights)
		pads.append({"root":pad,"mat":mat})
	add_child(castaway)
	castaway.build_suit()
	castaway.customize({"color":"cyan","face":"smile"})
	castaway.suit.albedo_color = Color.WHITE
	castaway.scale = Vector3.ONE*.32
	arrow = mount(self,Vector3.ZERO)
	for side in [-1,1]:
		box(arrow,Vector3(.21*side,0,0),Vector3(.62,.15,.13),white).rotation.z = side*.63
	for i in 4:
		var ship = mount(self,Vector3.ZERO)
		var hull = paint("ffffff")
		shape(ship,Vector3.UP*.13,Vector3(.98,1.45,.94),hull)
		disc(ship,-.26,.84,.21,"141a32")
		shape(ship,Vector3(0,.15,.32),Vector3(.74,.7,.42),"eefaff")
		shape(ship,Vector3(0,.15,.39),Vector3(.62,.58,.41),"111933")
		for side in [-1,1]:
			shape(ship,Vector3(.13*side,.17,.59),Vector3(.06,.14,.035),frost)
			box(ship,Vector3(.33*side,-.41,0),Vector3(.11,.54,.16),hull).rotation.z = side*.36
			box(ship,Vector3(.42*side,-.64,0),Vector3(.29,.11,.31),white)
		var jet = mount(ship,Vector3.DOWN*.36)
		shape(jet,Vector3.DOWN*.48,Vector3(.35,1.15,.33),sun)
		shape(jet,Vector3(0,-.3,.14),Vector3(.22,.72,.24),white)
		ships.append({"root":ship,"jet":jet,"hull":hull})

func play(state,dt,t):
	var r = state.rescue
	for ship in ships: ship.root.visible = false
	for p in state.players:
		var id = int(p.id)
		var s = r.ships[id]
		var ship = ships[id]
		ship.root.visible = true
		ship.hull.albedo_color = Color(Suit.COLORS[p.color])
		ship.root.position = Vector3((p.x-400)*UNIT,p.y*UNIT-5.8,2)
		ship.root.rotation.z = -s.tilt
		ship.jet.visible = bool(s.jet)
		ship.jet.scale.y = .93+.19*sin(46*t+id)
	castaway.visible = r.target>=0 and r.winner<0
	arrow.visible = castaway.visible
	for i in 7:
		var pad = pads[i]
		pad.root.position = Vector3((64+112*i-400)*UNIT,r.pads[i]*UNIT-5.8,0)
		var col = Color("e166ca")
		beacon_lights[i].visible = i==r.target and r.winner<0
		if i==r.target:
			if r.winner>=0: col = ships[int(r.winner)].hull.albedo_color
			else:
				col = Color("7468bc").lerp(Color.WHITE,clampf(.78+.55*sin(t*7),0,1))
				castaway.position = pad.root.position+Vector3(-.98,0,1.12)
				castaway.arms[1].rotation.z = 2.3+.38*sin(t*8)
				castaway.blink_eyes(t)
				arrow.position = pad.root.position+Vector3(-.98,1.41+.13*sin(t*7),2.5)
		pad.mat.albedo_color = col

func leave():
	visible = false
