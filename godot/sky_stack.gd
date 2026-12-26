extends "res://parts.gd"

const Suit = preload("res://astronaut.gd")
const UNIT = .026
var lens = Camera3D.new()
var sites = []
var glass = paint("141d44")
var pearl = paint("cefaff",true)
var gold = paint("ffce54",true)

func build(texture,environment):
	position.x = 2500
	add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 14.
	lens.environment = environment
	lens.position.z = 24
	var sky = paint("8076b5",true)
	sky.albedo_texture = texture
	shape(self,Vector3(0,0,-12),Vector3(26,15,1),sky,"plane")
	shape(self,Vector3(7,3,-10),Vector3.ONE*3.8,paint("ffc68d",true))
	var rng = RandomNumberGenerator.new()
	rng.seed = 713
	for layer in 2:
		var night = paint("252550" if layer else "4a4079",true)
		var lights = paint("7978c1" if layer else "c587b7",true)
		for j in 28:
			var x = j*.97-13
			var y = rng.randf_range(-4.,.45)-layer*1.6
			var z = -9+layer
			box(self,Vector3(x,y-4,z),Vector3(.92,8,.35),night)
			for k in 5:
				box(self,Vector3(x,y-.22-k*.34,z+.19),Vector3(.61,.05,.03),lights)
	for i in 4:
		var lane = mount(self,Vector3.ZERO)
		lane.rotation.x = .5
		var root = mount(lane,Vector3.ZERO)
		root.rotation.y = PI/4
		var tint = paint("ffffff")
		var trim = paint("ffffff",true)
		var base = mount(root,Vector3.ZERO)
		box(base,Vector3.DOWN*.32,Vector3(3.2,.52,3.2),glass)
		box(base,Vector3.DOWN*.13,Vector3(3.26,.08,3.26),trim)
		var rows = []
		for j in 13:
			var floor_node = mount(root,Vector3.ZERO)
			box(floor_node,Vector3.ZERO,Vector3(1,.49,1),tint)
			box(floor_node,Vector3.UP*.184,Vector3(1.015,.055,1.015),trim)
			box(floor_node,Vector3.ZERO,Vector3(1.006,.17,1.006),glass)
			for k in 4:
				var a = k*.22-.33
				box(floor_node,Vector3(a,0,.506),Vector3(.135,.09,.01),pearl if k!=1 else gold)
				box(floor_node,Vector3(-.506,0,a),Vector3(.01,.09,.135),pearl if k!=2 else gold)
			rows.append(floor_node)
		var guide = box(root,Vector3.ZERO,Vector3.ONE,paint("050921aa",true))
		sites.append({"lane":lane,"base":base,"tint":tint,"trim":trim,"rows":rows,"guide":guide,"rise":0.})

func play(state,dt,_t):
	for i in 4:
		var site = sites[i]
		site.lane.visible = i<state.players.size()
		if not site.lane.visible: continue
		var p = state.players[i]
		var s = state.stack[int(p.id)]
		var color = Color(Suit.COLORS[p.color])
		site.tint.albedo_color = color
		site.trim.albedo_color = color.lightened(.42)
		var height = int(s.height)
		var rise = minf(height,10)*.51
		site.rise = lerpf(site.rise,rise,1.-exp(-dt*15.))
		site.lane.position = Vector3((i-(state.players.size()-1)*.5)*6.07,-2.62,0)
		var top = site.rise
		var count = s.rows.size()
		site.base.position.y = top-(count-1)*.51
		for j in 13:
			var brick = site.rows[j]
			var flying = j==12
			brick.visible = (not s.cool and state.phase!=4) if flying else j<count
			if not brick.visible: continue
			var row = s.rows.back() if flying else s.rows[j]
			var y = top+1.02 if flying else top-(count-1-j)*.51
			var at = Vector3(row[0]*UNIT,y,row[1]*UNIT)
			brick.scale = Vector3(row[2]*UNIT,1,row[3]*UNIT)
			if flying:
				at[int(s.side)%2*2] += s.offset*UNIT
				site.guide.position = Vector3(at.x,top+.256,at.z)
				site.guide.scale = Vector3(brick.scale.x,.012,brick.scale.z)
			elif j==count-1 and s.cool and s.hit>0:
				at.y += .56*pow(s.cool/12.,3.)
			brick.position = at
		site.guide.visible = site.rows[12].visible

func leave():
	visible = false
	for site in sites: site.rise = 0.
