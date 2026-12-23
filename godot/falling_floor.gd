extends "res://arena3d.gd"

# Match server.c. Rendering reads the actual tile states even if frames are skipped.
const FIRST_DROP = 180
const INTERVAL = 145
const WARNING = 90
const COLS = 8
const ROWS = 6

var blocks = []
var previous = ""
var dropped = {}
var warning = shader_mat(preload("res://fracture.gdshader"))
var broken = shader_mat(preload("res://fracture.gdshader"))
var amber = paint("ff7820",true)
var falling = {}

static func until_drop(ticks):
	if ticks<FIRST_DROP: return FIRST_DROP-ticks
	return INTERVAL-(int(ticks)-FIRST_DROP)%INTERVAL

static func index_at(x,y):
	return int(y/100)*COLS+int(x/100)

static func center(index):
	return Vector2(index%COLS*100+50,int(index/COLS)*100+50)

func build_surface():
	position.x = 400
	lens.size = 13.95
	lens.v_offset = .52
	lens.get_child(0).material_override.albedo_color = Color("574e86")
	warning.set_shader_parameter("unstable",true)
	broken.set_shader_parameter("unstable",true)
	broken.set_shader_parameter("progress",1.)
	var violet = paint("b392ff",true)
	var dark = paint("242553")
	dark.roughness = .71
	for i in COLS*ROWS:
		var pos = center(i)
		var base = place({"x":pos.x,"y":pos.y})
		var tile = mount(self,base,"Platform")
		var mat = shader_mat(preload("res://fracture.gdshader"))
		var odd = (i+int(i/COLS))%2
		mat.set_shader_parameter("variation",float(odd))
		var trim = violet if odd else ice
		box(tile,Vector3.DOWN*.205,Vector3(1.91,.37,1.91),dark)
		box(tile,Vector3.DOWN*.42,Vector3(1.64,.18,1.64),dark)
		var band = box(tile,Vector3.DOWN*.196,Vector3(1.93,.062,1.93),trim)
		var top = shape(tile,Vector3.ZERO,Vector3(1.91,1.91,1),mat,"plane")
		top.rotation.x = -PI/2
		blocks.append({"root":tile,"base":base,"top":top,"band":band,"mat":mat,"trim":trim})
	# Lights stay in place after the deck falls, marking the original bounds.
	for x in [-8.35,8.35]:
		for z in [-6.35,6.35]:
			var buoy = mount(self,Vector3(x,-.3,z))
			disc(buoy,0,.68,.5,dark)
			halo(buoy,.24,.31,.05,violet)
			disc(buoy,.28,.31,.05,ice)
			beacons.append(box(buoy,Vector3.UP*.36,Vector3(.68,.045,.06),shine))

func play(state,dt,t):
	var f = state.floor
	var ticks = int(f.ticks)+(int(state.result_ticks) if state.phase==4 else 0)
	var progress = clampf(1.-until_drop(f.ticks)/float(WARNING),0.,1.)
	warning.set_shader_parameter("progress",progress)
	for i in blocks.size():
		var tile = blocks[i]
		var code = f.tiles[i]
		if previous=="" or previous[i]!=code:
			tile.top.material_override = tile.mat if code=="s" else (broken if code=="x" else warning)
			tile.band.material_override = tile.trim if code=="s" else amber
			tile.root.visible = code!="x" or previous!=""
			if code=="x" and previous!="":
				dropped[i] = int(f.ticks)+until_drop(f.ticks)-INTERVAL
		if not tile.root.visible: continue
		if code=="x":
			var u = clampf((ticks-dropped[i])/57.,0.,1.)
			tile.root.position = tile.base+Vector3.DOWN*(10.*u*u)
			tile.root.rotation = Vector3(sin(i+1)*u*2.,.4*u,cos(i)*1.6*u)
			tile.root.scale = Vector3.ONE*maxf(.001,1.-u*1.04)
			tile.root.visible = u<1.
		elif code=="w":
			tile.root.position.y = -.05+sin(i+t*35)*.053*progress
			tile.root.rotation.z = .045*progress*sin(t*24+i)
	previous = f.tiles
	super.play(state,dt,t)

func animate_fall(state,p,actor):
	var id = int(p.id)
	if int(state.floor.alive)&(1<<id): return false
	var start = state.floor.fell_at[id]
	var ticks = state.floor.ticks+(state.result_ticks if state.phase==4 else 0)
	var u = clampf((ticks-start)/58.,0.,1.)
	if start<0 or u>=1.:
		actor.visible = false
		return true
	if not falling.has(id):
		actor.enter(p,place(p))
		falling[id] = true
		actor.badge.visible = false
		actor.points.visible = false
		for bit in actor.sparks: bit.visible = false
	actor.position = place(p)+Vector3.DOWN*(8.*u*u)
	actor.body.position.y = .3*sin(u*PI)
	actor.body.rotation = Vector3(1.8*u,5.*u,1.3*u)
	actor.arms[0].rotation.z = -2.35+.4*sin(u*28)
	actor.arms[1].rotation.z = 2.35+.4*sin(u*28)
	actor.scale = Vector3.ONE*maxf(.001,1.-u*u)
	return true

func leave():
	super.leave()
	previous = ""
	dropped.clear()
	falling.clear()
	for tile in blocks:
		tile.root.transform = Transform3D(Basis.IDENTITY,tile.base)
	for actor in crew:
		actor.scale = Vector3.ONE
		actor.body.rotation = Vector3.ZERO
