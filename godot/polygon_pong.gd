extends "res://pong.gd"

const Pad = preload("res://pad.gd")
var rails = []
var frame
var hits = 0
var losses = 0

func build_surface():
	position.x = 700
	lens.position = Vector3(0,30,9)
	lens.look_at(global_position,Vector3.UP)
	lens.size = 15.1
	lens.v_offset = .24
	surface = shader_mat(preload("res://polygon.gdshader"))
	shape(self,Vector3.ZERO,Vector3(16,12,1),surface,"plane").rotation.x = -PI/2
	build_ball()

func prepare(state):
	frame = mount(self,Vector3.ZERO)
	var edges = PackedVector4Array()
	var sides = state.pong.sides
	for s in sides:
		var row = state.match.standings.filter(func(p): return p.id==s.id).front()
		var tint = Color(Pad.COLORS[row.color]).lightened(.15)
		var a = Vector2(s.x-400,s.y-300)*.02
		var b = Vector2(s.ex-400,s.ey-300)*.02
		var axis = (b-a).normalized()
		var n = axis.orthogonal()
		if n.dot(-a)<0: n = -n
		edges.append(Vector4(a.x,a.y,n.x,n.y))
		var mid = (a+b)*.5-n*.56
		var rail = mount(frame,Vector3(mid.x,0,mid.y))
		rail.rotation.y = -axis.angle()
		var length = a.distance_to(b)+(1.94 if sides.size()==3 else 1.12)
		var trim = paint(tint,true)
		var plasma = paint(tint.lightened(.7),true)
		box(rail,Vector3.DOWN*.36,Vector3(length,.88,.25),"243266")
		box(rail,Vector3.UP*.1,Vector3(length,.09,.16),trim)
		box(rail,Vector3.DOWN*.53,Vector3(length,.08,.28),trim)
		for j in 17:
			box(rail,Vector3((j-8)*length/18.,.16,0),Vector3(.2,.04,.08),plasma)
		var wall = box(rail,Vector3(0,.27,rail.transform.basis.z.dot(Vector3(n.x,0,n.y))*.28),Vector3(length,.48,.16),steel)
		var paddle = mount(frame,Vector3.ZERO)
		paddle.rotation.y = rail.rotation.y
		box(paddle,Vector3.ZERO,Vector3(2.16,.42,.24),trim)
		box(paddle,Vector3.UP*.22,Vector3(1.96,.04,.15),plasma)
		for sign_x in [-1,1]:
			var cap = mount(paddle,Vector3(sign_x,0,0))
			disc(cap,0,.37,.45,"29365c")
			disc(cap,.24,.28,.05,plasma)
		rails.append({"paddle":paddle,"trim":trim,"wall":wall,"tint":tint})
	while edges.size()<4: edges.append(Vector4.ZERO)
	surface.set_shader_parameter("edges",edges)
	surface.set_shader_parameter("count",sides.size())
	hits = state.pong.hits
	losses = state.pong.losses

func play(state,dt,_t):
	if rails.is_empty(): prepare(state)
	var pg = state.pong
	var colors = PackedVector3Array()
	for i in pg.sides.size():
		var s = pg.sides[i]
		var rail = rails[i]
		rail.paddle.visible = s.lives>0
		rail.wall.visible = s.lives==0
		rail.paddle.position = Vector3((s.px-400)*.02,.26,(s.py-300)*.02)
		var tint = rail.tint if s.lives else Color("69739a")
		rail.trim.albedo_color = tint
		colors.append(Vector3(tint.r,tint.g,tint.b))
	while colors.size()<4: colors.append(Vector3.ZERO)
	surface.set_shader_parameter("colors",colors)
	var pos = Vector3((pg.bx-400)*.02,.25,(pg.by-300)*.02)
	if hits!=pg.hits or losses!=pg.losses:
		var missed = losses!=pg.losses
		impact.position = previous_pos
		impact_age = 0.
		flash = 1. if missed else 0.
		goal_color.albedo_color = rails[int(pg.missed)].tint if missed else Color("ffe477")
		if missed: history.clear()
		hits = pg.hits
		losses = pg.losses
	previous_pos = pos
	flash = maxf(0.,flash-dt*1.45)
	ball.position = pos
	ball.visible = state.phase==3
	surface.set_shader_parameter("ball",Vector2(pos.x,pos.z))
	animate_ball(pos,dt)

func leave():
	super.leave()
	frame.queue_free()
	rails.clear()
