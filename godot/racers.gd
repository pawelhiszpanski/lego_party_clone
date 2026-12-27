extends "res://parts.gd"

const Moon = preload("res://moon.gd")
const Pilot = preload("res://astronaut.gd")
var lens = Camera3D.new()
var karts = []
var lime = paint("beff44",true)
var blue = paint("39eaff",true)
var white = paint("fff7de",true)
var dark = paint("12182e",true)
var marks = []
var cursor = 0
var crates = []
var hazards = []
var bubbles = []
var warning = paint("ff3557",true)

var item_icons = [null]

func build_items():
	# Same silhouettes as the phone controls.
	var paths = ["M29 2Q17 2 11 13L4 14 1 20 9 21 11 23 12 31 18 28 19 21Q30 15 29 2ZM20 8A3 3 0 1 0 20 14A3 3 0 1 0 20 8ZM8 24 1 31 8 29Z","M14 1H18V6L22 8 26 4 29 7 25 11 27 14H32V18H27L25 22 29 26 26 29 22 25 18 27V32H14V27L10 25 6 29 3 26 7 22 5 18H0V14H5L7 10 3 6 6 3 10 7 14 5ZM16 10A6 6 0 1 0 16 22A6 6 0 1 0 16 10Z","M16 1C13 7 5 14 5 20A11 11 0 0 0 27 20C27 14 19 7 16 1ZM9 19Q8 27 17 27V24Q12 24 12 19Z","M16 1 29 6V15Q29 25 16 31Q3 25 3 15V6ZM16 5 7 9V15Q7 22 16 27Z","M17 1 4 19H14L11 31 29 11H18L23 1Z"]
	var colors = ["ff475f","f17b20","9251df","148de5","00a278"]
	for i in paths.size():
		var image = Image.new()
		var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="-6 -6 44 44"><circle cx="16" cy="16" r="20" stroke="white" stroke-width="2" fill="#%s"/><path fill="white" fill-rule="evenodd" d="%s"/></svg>'
		image.load_svg_from_string(svg%[colors[i],paths[i]])
		item_icons.append(ImageTexture.create_from_image(image))
	var violet = paint("9747ff",true)
	for u in [2,8,14]:
		for side in [-1,1]:
			var crate = mount(self,track(u,side*21,.36))
			box(crate,Vector3.ZERO,Vector3.ONE*.39,violet)
			box(crate,Vector3.ZERO,Vector3(.34,.34,.405),dark)
			var mark = Label3D.new()
			mark.text = "?"
			mark.font_size = 60
			mark.pixel_size = .006
			mark.outline_size = 5
			crate.add_child(mark)
			mark.position.z = .211
			crate.rotation.x = -.99
			crates.append(crate)
		var bar = mount(self,track(u,0,.03))
		bar.rotation.y = -Moon.angle(u)
		box(bar,Vector3.ZERO,Vector3(.052,.026,1.63),violet)
	for i in 4:
		var bubble = mount(self,Vector3.ZERO)
		shape(bubble,Vector3.ZERO,Vector3.ONE*1.14,paint("53ddff44",true))
		halo(bubble,0,.57,.023,blue)
		bubbles.append(bubble)

func new_hazard():
	var root = mount(self,Vector3.ZERO)
	var missile = mount(root,Vector3.UP*.32)
	box(missile,Vector3.ZERO,Vector3(.21,.21,.56),white)
	shape(missile,Vector3.FORWARD*-.26,Vector3(.23,.23,.3),warning)
	box(missile,Vector3(0,0,-.17),Vector3(.48,.08,.19),warning)
	box(missile,Vector3(0,0,-.46),Vector3(.12,.12,.43),lime)
	var mine = mount(root,Vector3.UP*.1)
	disc(mine,0,.46,.14,dark)
	halo(mine,.07,.22,.036,warning)
	disc(mine,.09,.16,.08,white)
	var oil = mount(root,Vector3.UP*.04)
	disc(oil,0,.82,.028,paint("08091a",true))
	halo(oil,.016,.34,.019,paint("bd74fa",true))
	disc(oil,.02,.22,.012,paint("44315f",true))
	oil.scale.z = .77
	hazards.append(root)

func show_items(r,t):
	for i in crates.size():
		crates[i].position.y = .34+.075*sin(t*4+i)
		crates[i].rotation.z = .23*sin(t*3+i)
	while hazards.size()<r.objects.size(): new_hazard()
	for i in hazards.size():
		var root = hazards[i]
		root.visible = i<r.objects.size()
		if not root.visible: continue
		var o = r.objects[i]
		root.position = track(o.u,o.lane)
		root.rotation.y = PI/2-Moon.angle(o.u)
		for j in 3: root.get_child(j).visible = j+1==o.type
	for i in 4:
		var c = r.cars[i]
		bubbles[i].visible = karts[i].root.visible and (c.shield or c.flash)
		bubbles[i].position = karts[i].root.position+Vector3.UP*.25
		bubbles[i].scale = Vector3.ONE*(1.+c.get("flash",0)*.03)


func xyz(p,h=0.):
	return Vector3((p.x-400)*.02,h,(p.y-300)*.02)

func track(u,lane,h=0.):
	return xyz(Moon.at(u,lane),h)

# Batch the tarmac, split kerbs, lane markings and barrier faces in one mesh.
func strip(mesh,u,v,a,b,h,k,color):
	var corners = [track(u,a,h),track(u,b,k),track(v,b,k),track(v,a,h)]
	for i in [0,1,2,0,2,3]:
		mesh.set_color(Color(color))
		mesh.add_vertex(corners[i])

func build(texture,environment):
	position.x = 1000
	add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.environment = environment
	lens.size = 14.35
	lens.position = Vector3(0,22,14)
	lens.look_at(global_position,Vector3.UP)
	var sky = paint("817bb4",true)
	sky.albedo_texture = texture
	shape(lens,Vector3(0,0,-46),Vector3(29,16.5,1),sky,"plane")
	var mesh = SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat = paint("ffffff",true)
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.set_material(mat)
	for i in Moon.N*20:
		var u = i/20.
		var v = (i+1)/20.
		strip(mesh,u,v,-48,48,0,0,"303954")
		if i%6<3: strip(mesh,u,v,-.8,.8,.008,.008,"929bb2")
		for side in [-1,1]:
			strip(mesh,u,v,40*side,42*side,.01,.01,"dee7fd")
			strip(mesh,u,v,42*side,48*side,.012,.012,"f95665" if i%4<2 else "fff6da")
			strip(mesh,u,v,48*side,52*side,.072,.072,"7eefff" if side==1 else "beff44")
			strip(mesh,u,v,52*side,52*side,.072,-.26,"47538b")
			strip(mesh,u,v,52*side,52*side,-.26,-.32,"39cdff")
			strip(mesh,u,v,52*side,52*side,-.32,-.63,"131934")
	var road = MeshInstance3D.new()
	road.mesh = mesh.commit()
	add_child(road)
	for i in 12:
		for j in 3:
			box(self,track(0,i*7-38.5,.024)+Vector3.RIGHT*(j-1)*.14,Vector3(.142,.016,.142),white if (i+j)%2 else dark)
	for u in [1,7,13]:
		var pad = mount(self,track(u+.12,18 if u==7 else -18,.035))
		pad.rotation.y = -Moon.angle(u+.12)
		box(pad,Vector3.ZERO,Vector3(.67,.03,.62),paint("175ad3",true))
		for j in [-1,0,1]:
			for side in [-1,1]:
				box(pad,Vector3(.19*j,.025,side*.116),Vector3(.065,.024,.274),blue).rotation.y = -side*.48
	for u in [0,2,4,6,8,10,12,14,16]:
		for side in [-1,1]:
			var lamp = mount(self,track(u,side*54))
			disc(lamp,.03,.26,.24,"2d375c")
			disc(lamp,.21,.17,.13,blue if side==1 else lime)
	for side in [-1,1]:
		var tower = mount(self,track(0,side*56))
		disc(tower,.35,.21,.82,"222b4a")
		for j in 3: disc(tower,.4+.13*j,.23,.065,lime)
	# Rocky satellite with a solar array in the infield.
	var island = mount(self,Vector3(-.14,-.6,-.46))
	shape(island,Vector3.ZERO,Vector3(3.95,1.52,3.54),"636886","rock")
	for j in 7:
		var rock = mount(island,Vector3(sin(j*2.4)*1.32,.46,cos(j*2.4)*1.19))
		shape(rock,Vector3.ZERO,Vector3.ONE*(.45+.12*(j%3)),"8b8eac","rock")
	disc(island,.78,1.28,.52,"263355")
	halo(island,1.03,.62,.045,blue)
	shape(island,Vector3.UP*1.04,Vector3(1.14,1.,1.14),"d5e6f4")
	for side in [-1,1]:
		box(island,Vector3(side*.97,.94,0),Vector3(1.03,.09,.83),"acbade")
		for x in 3:
			for z in 2:
				box(island,Vector3(side*(.65+x*.32),1.,z*.38-.19),Vector3(.29,.06,.34),"3453b4")
	for i in 32:
		var rock = shape(self,Vector3(sin(i*2.4)*10,-2.5,cos(i*2.4)*7),Vector3.ONE*(.26+i%5*.19),"626688","rock")
		rock.rotation = Vector3(i*.5,i,0)
	build_items()
	for i in 4: kart()
	for i in 72:
		var mark = box(self,Vector3.ZERO,Vector3(.06,.01,.15),dark)
		mark.visible = false
		marks.append(mark)
	visible = false
	lens.current = false

func kart():
	var root = mount(self,Vector3.ZERO)
	root.scale = Vector3.ONE*.89
	var shell = paint("ffffff",true)
	var pilot = Pilot.new()
	root.add_child(pilot)
	pilot.build_suit()
	pilot.scale = Vector3.ONE*.225
	pilot.position = Vector3(0,.1,-.05)
	pilot.head.rotation.x = -.52
	box(root,Vector3.UP*.13,Vector3(.46,.19,.74),shell)
	box(root,Vector3(0,.21,.26),Vector3(.12,.06,.25),white)
	box(root,Vector3(0,.29,-.34),Vector3(.69,.065,.14),shell)
	box(root,Vector3(0,.28,-.35),Vector3(.43,.055,.16),dark)
	box(root,Vector3(0,.14,.38),Vector3(.54,.075,.05),white)
	var wheels = []
	var jets = []
	var sparks = []
	for side in [-1,1]:
		for z in [-.24,.24]:
			var wheel = mount(root,Vector3(.267*side,.115,z))
			var tire = mount(wheel,Vector3.ZERO)
			tire.rotation.z = PI/2
			disc(tire,0,.235,.148,dark)
			disc(tire,-side*.077,.144,.02,shell)
			box(tire,Vector3(0,-side*.09,0),Vector3(.11,.014,.028),white)
			wheels.append(wheel)
		jets.append(box(root,Vector3(.14*side,.14,-.57),Vector3(.073,.073,.45),blue))
		for j in 4:
			sparks.append(box(root,Vector3(.32*side,.12,-.3),Vector3(.045,.045,.11),lime))
	var tag = Label3D.new()
	root.add_child(tag)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.font_size = 58
	tag.pixel_size = .006
	tag.outline_size = 22
	tag.outline_modulate = Color("07102d")
	tag.text = str(karts.size()+1)
	tag.position.y = .94
	root.visible = false
	var icon = Sprite3D.new()
	root.add_child(icon)
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.no_depth_test = true
	icon.pixel_size = .0065
	icon.position.y = 1.53
	karts.append({"icon":icon,"root":root,"pilot":pilot,"shell":shell,"tag":tag,"jets":jets,"sparks":sparks,"wheels":wheels})

func play(state,dt,t):
	for p in state.players:
		var id = int(p.id)
		var k = karts[id]
		var car = state.race.cars[id]
		k.icon.visible = car.item>0
		k.icon.texture = item_icons[int(car.item)]
		var pos = xyz(Vector2(p.x,p.y),.035)
		var yaw = PI/2-car.angle
		if car.spin: yaw += TAU*car.spin/32.
		elif car.slip: yaw += .66*sin(car.slip*.22)
		if not k.root.visible:
			k.root.visible = true
			k.root.position = pos
			k.root.rotation.y = yaw
			k.pilot.customize(p)
			k.shell.albedo_color = k.pilot.tint
			k.tag.modulate = k.pilot.tint.lightened(.42)
		k.root.position = k.root.position.lerp(pos,1.-exp(-dt*38))
		k.root.rotation.y = lerp_angle(k.root.rotation.y,yaw,1.-exp(-dt*28))
		for wheel in k.wheels: wheel.rotation.x += car.speed*dt*10
		for jet in k.jets: jet.visible = car.boost>0
		for i in k.sparks.size():
			var spark = k.sparks[i]
			spark.visible = car.spin or car.bump or car.charge>=15
			var age = fposmod(t*5+i*.23,1.)
			spark.position = Vector3((.28+.17*age)*(-1 if i<4 else 1),.1+.25*sin(PI*age),-.27-age*.53)
		if (car.drift or car.slip) and car.speed>1 and state.phase==11:
			for side in [-1,1]:
				var mark = marks[cursor]
				mark.visible = true
				mark.position = k.root.transform*Vector3(.26*side,-.015,-.26)
				mark.rotation.y = k.root.rotation.y
				cursor = (cursor+1)%marks.size()

	show_items(state.race,t)

func leave():
	visible = false
	for k in karts: k.root.visible = false
	for mark in marks: mark.visible = false
