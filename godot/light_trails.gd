extends "res://parts.gd"

const Pilot = preload("res://astronaut.gd")
const DIRECTIONS = [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]
var lens = Camera3D.new()
var bikes = []
var white = paint("ecffff",true)
var dark = paint("11152c")
var cyan = paint("35eaff",true)

func build(texture,environment):
	position.x = 1200
	add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.environment = environment
	lens.size = 14.8
	lens.position = Vector3(0,27,13)
	lens.look_at(global_position,Vector3.UP)
	var sky = paint("705ca4",true)
	sky.albedo_texture = texture
	shape(lens,Vector3(0,0,-46),Vector3(29,16.5,1),sky,"plane")
	box(self,Vector3.DOWN*.39,Vector3(16.52,.68,12.52),dark)
	box(self,Vector3.DOWN*.51,Vector3(16.56,.055,12.56),cyan)
	shape(self,Vector3.ZERO,Vector3(16,12,1),shader_mat(preload("res://trail_grid.gdshader")),"plane").rotation.x = -PI/2
	for side in [-1,1]:
		for vertical in [true,false]:
			var rail = mount(self,Vector3.ZERO)
			if vertical: rail.rotation.y = PI/2
			var z = side*(8.13 if vertical else 6.13)
			var n = 6 if vertical else 8
			for i in n:
				var pos = Vector3(2*i+1-n,0,z)
				box(rail,pos,Vector3(1.97,.23,.26),"495782")
				box(rail,pos+Vector3.UP*.13,Vector3(1.82,.05,.083),cyan if i%2 else white)
		for j in [-1,1]:
			var post = mount(self,Vector3(side*8.1,0,j*6.1))
			disc(post,-.13,.77,.94,dark)
			halo(post,.33,.32,.045,cyan)
			disc(post,.34,.44,.05,white)
	for id in 4: build_bike(id)
	visible = false
	lens.current = false

func build_bike(id):
	var root = mount(self,Vector3.ZERO)
	var mat = paint("ffffff",true)
	var pilot = Pilot.new()
	root.add_child(pilot)
	pilot.build_suit()
	pilot.scale = Vector3.ONE*.225
	pilot.position = Vector3(0,.15,-.08)
	pilot.rotation.x = .33
	pilot.head.rotation.x = -.97
	box(root,Vector3.UP*.25,Vector3(.32,.23,.78),mat)
	box(root,Vector3(0,.34,.36),Vector3(.24,.17,.22),dark)
	box(root,Vector3(0,.35,.48),Vector3(.21,.08,.04),white)
	for z in [-.36,.36]:
		var wheel = mount(root,Vector3(0,.19,z))
		wheel.rotation.z = PI/2
		disc(wheel,0,.39,.2,dark)
		for side in [-1,1]: halo(wheel,side*.11,.14,.026,mat)
	for side in [-1,1]:
		box(root,Vector3(side*.1,.045,.71),Vector3(.071,.058,.32),mat).rotation.y = -side*.74
	var tag = Label3D.new()
	root.add_child(tag)
	tag.text = str(id+1)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.position.y = .96
	tag.font_size = 52
	tag.pixel_size = .007
	tag.outline_size = 19
	tag.outline_modulate = Color("101431")
	var wall = MultiMeshInstance3D.new()
	wall.multimesh = MultiMesh.new()
	wall.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	wall.multimesh.mesh = BoxMesh.new()
	wall.multimesh.instance_count = 1201
	wall.multimesh.visible_instance_count = 0
	wall.material_override = shader_mat(preload("res://trail_wall.gdshader"))
	add_child(wall)
	var sparks = []
	for j in 16:
		sparks.append(box(self,Vector3.ZERO,Vector3(.064,.064,.23),mat if j%2 else white))
	bikes.append({"root":root,"pilot":pilot,"tag":tag,"mat":mat,"wall":wall,"path":"","sparks":sparks,"ready":false})

func segment(mesh,index,a,b):
	var size = (b-a).abs()+Vector3(.12,.34,.12)
	mesh.set_instance_transform(index,Transform3D(Basis.from_scale(size),(a+b)*.5+Vector3.UP*.18))

func play(state,dt,t):
	for p in state.players:
		var id = int(p.id)
		var bike = bikes[id]
		var r = state.trails.riders[id]
		var pos = Vector3((p.x-400.)*.02,0,(p.y-300.)*.02)
		var spawn = Vector3(r.sx*.4-7.8,0,r.sy*.4-5.8)
		# Practice restarts and the scored round can reuse the same scene.
		if not bike.ready or bike.spawn!=spawn or not r.path.begins_with(bike.path) or bike.practice!=state.get("practice",false) or bike.tick>state.trails.ticks:
			bike.spawn = spawn
			bike.practice = state.get("practice",false)
			bike.path = ""
			bike.wall.multimesh.visible_instance_count = 0
			bike.ready = true
			bike.pilot.customize(p)
			bike.mat.albedo_color = bike.pilot.tint
			bike.tag.modulate = bike.pilot.tint.lightened(.5)
			bike.wall.material_override.set_shader_parameter("tint",bike.pilot.tint)
			bike.end = spawn
			bike.root.rotation.y = PI/2-r.dir*PI/2
		var mesh = bike.wall.multimesh
		bike.tick = state.trails.ticks
		for index in range(bike.path.length(),r.path.length()):
			var next = bike.end+DIRECTIONS[int(r.path[index])]*.4
			segment(mesh,index,bike.end,next)
			bike.end = next
		bike.path = r.path
		# Only draw the partial step along the current heading.
		var dir = DIRECTIONS[int(r.dir)]
		var head = bike.end+dir*clampf((pos-bike.end).dot(dir),0.,.4)
		segment(mesh,bike.path.length(),bike.end,head)
		mesh.visible_instance_count = bike.path.length()+1
		bike.root.position = pos
		bike.root.visible = bool(r.alive)
		bike.root.rotation.y = lerp_angle(bike.root.rotation.y,PI/2-r.dir*PI/2,1.-exp(-dt*38))
		var age = (state.trails.ticks+state.get("result_ticks",0)-r.crash)/60.
		for i in bike.sparks.size():
			var spark = bike.sparks[i]
			spark.visible = not r.alive and age<.62
			if not spark.visible: continue
			spark.position = pos+Vector3(sin(i*2.4)*age*2.6,.18+age*(4.+i%3)-9*age*age,cos(i*2.4)*age*2.6)
			spark.rotation = Vector3(i,age*7,i*age)

func leave():
	visible = false
	for bike in bikes:
		bike.ready = false
		bike.path = ""
		bike.root.visible = false
		bike.wall.multimesh.visible_instance_count = 0
		for spark in bike.sparks: spark.visible = false
