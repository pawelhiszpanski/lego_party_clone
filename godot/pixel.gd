extends "res://parts.gd"

const Pad = preload("res://pad.gd")
var lens = Camera3D.new()
var stations = []
var navy = paint("101833",true)
var rim = paint("415684",true)
var empty = paint("233058",true)
var white = paint("ffffff",true)

func grid(parent,step):
	var tiles = []
	var width = step*5
	box(parent,Vector3(0,0,-.17),Vector3(width+.44,width+.44,.32),rim)
	box(parent,Vector3.ZERO,Vector3(width+.13,width+.13,.12),navy)
	for j in 25:
		var pos = Vector3(j%5-2,2-int(j/5),0)*step
		tiles.append(box(parent,pos,Vector3(step*.93,step*.93,.13),empty))
	return tiles

func build(texture,environment):
	position.x = 1650
	add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 13.65
	lens.position.z = 20
	lens.environment = environment
	var sky = paint("725eab",true)
	sky.albedo_texture = texture
	shape(self,Vector3(0,0,-10),Vector3(25,14,1),sky,"plane")
	for i in 4:
		var station = mount(self,Vector3.ZERO)
		var tint = paint("ffffff",true)
		var top = mount(station,Vector3(0,3.01,0))
		var goal = grid(top,.57)
		var deck = mount(station,Vector3(0,-2.14,0))
		for side in [-1,1]:
			var engine = mount(deck,Vector3(side*1.88,-2.53,-.25))
			disc(engine,-.10,.66,.28,navy)
			disc(engine,-.26,.49,.08,tint)
			disc(engine,-.33,.27,.11,white)
		deck.rotation.x = -.52
		var tiles = grid(deck,.94)
		for frame in [top,deck]:
			var width = 3.34 if frame==top else 5.19
			box(frame,Vector3(0,0,-.32),Vector3(width,width,.25),tint)
			for side in [-1,1]:
				box(frame,Vector3(side*(width*.5-.13),0,.021),Vector3(.058,width*.48,.04),tint)
		var cursor = mount(deck,Vector3.ZERO)
		for side in [-1,1]:
			box(cursor,Vector3(.44*side,0,0),Vector3(.084,.94,.085),white)
			box(cursor,Vector3(0,.44*side,0),Vector3(.94,.084,.085),white)
		var lamps = []
		for j in 3:
			var lamp = mount(station,Vector3((j-1)*.52,.98,0))
			shape(lamp,Vector3.ZERO,Vector3(.42,.42,.18),rim)
			lamps.append(shape(lamp,Vector3(0,0,.08),Vector3(.29,.29,.12),navy))
		var tag = Label3D.new()
		station.add_child(tag)
		tag.position.y = -5.15
		tag.pixel_size = .008
		tag.font_size = 61
		tag.outline_size = 14
		tag.outline_modulate = Color("101330")
		stations.append({"node":station,"goal":goal,"tiles":tiles,"cursor":cursor,"lamps":lamps,"tag":tag,"tint":tint})
	visible = false

func play(state,dt,t):
	for s in stations: s.node.visible = false
	for index in state.players.size():
		var p = state.players[index]
		var a = state.pixel[int(p.id)]
		var s = stations[int(p.id)]
		s.node.visible = true
		s.node.position.x = (index-(state.players.size()-1)*.5)*5.84
		s.tint.albedo_color = Color(Pad.COLORS[p.color]).lightened(.1)
		s.tag.modulate = s.tint.albedo_color.lightened(.23)
		s.tag.text = p.name
		s.tag.scale = Vector3.ONE*minf(1.,13./maxi(1,p.name.length()))
		for j in 25:
			var lit = int(a.board)&(1<<j)
			s.goal[j].position.z = .12
			s.goal[j].material_override = s.tint if int(a.target)&(1<<j) else empty
			s.tiles[j].material_override = s.tint if lit else empty
			s.tiles[j].position.z = move_toward(s.tiles[j].position.z,.235 if lit else .11,dt*1.6)
		for j in 3: s.lamps[j].material_override = s.tint if j<a.stage else navy
		var cell = int(a.cursor)
		s.cursor.position = Vector3((cell%5-2)*.94,(2-int(cell/5))*.94,.36)
		s.cursor.scale = Vector3.ONE*(1.+.04*sin(t*7))
		s.cursor.visible = a.stage<3

func leave():
	visible = false
