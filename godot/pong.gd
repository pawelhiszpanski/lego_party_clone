extends "res://arena3d.gd"

const TEAMS = [Color("46ceff"),Color("ff4968")]
var surface = shader_mat(preload("res://court.gdshader"))
var paddles = []
var goals = []
var ball
var trail = []
var history = []
var debris = []
var impact
var impact_age = 1.
var previous_score = Vector2i(-1,-1)
var previous_dx = 0.
var previous_pos = Vector3.ZERO
var flash = 0.
var last_team = 0
var goal_color = paint("ffffff",true)

func build_surface():
	position.x = 500
	lens.position = Vector3(0,23,13)
	lens.look_at(global_position,Vector3.UP)
	lens.size = 15.1
	lens.v_offset = .22
	box(self,Vector3.DOWN*.43,Vector3(16.55,.83,12.58),"131731")
	box(self,Vector3.DOWN*.45,Vector3(16.6,.062,12.64),"4d5896")
	shape(self,Vector3.ZERO,Vector3(16,12,1),surface,"plane").rotation.x = -PI/2
	for team in 2:
		var side = team*2-1
		var light = paint(TEAMS[team],true)
		var plasma = paint(TEAMS[team].lightened(.67),true)
		var goal = mount(self,Vector3(8.13*side,0,0))
		goals.append(goal)
		box(goal,Vector3.ZERO,Vector3(.19,.12,12),light)
		for j in 17:
			box(goal,Vector3(.22*side,.025,(j-8)*.68),Vector3(.22,.15,.29),light if j%2 else "647abd")
		for end in [-1,1]:
			var rail_base = mount(self,Vector3(4*side,.02,6.14*end))
			box(rail_base,Vector3.ZERO,Vector3(8,.28,.29),steel)
			box(rail_base,Vector3.UP*.15,Vector3(7.85,.024,.094),light)
			for j in 5:
				box(rail_base,Vector3(side*(2.-j*.27),.17,0),Vector3(.12,.05,.32),plasma).rotation.y = .42*side*end
			var post = mount(self,Vector3(8.18*side,.02,6.14*end))
			disc(post,-.13,.91,.89,"232743")
			halo(post,.23,.46,.046,light)
			disc(post,.34,.7,.12,steel)
			disc(post,.411,.45,.04,plasma)
		var paddle = mount(self,Vector3(side*7.58,.26,0))
		paddles.append(paddle)
		box(paddle,Vector3.ZERO,Vector3(.28,.45,1.76),light)
		box(paddle,Vector3.UP*.229,Vector3(.18,.034,1.54),plasma)
		box(paddle,Vector3(-side*.147,0,0),Vector3(.02,.36,1.64),plasma)
		for end in [-1,1]:
			var cap = mount(paddle,Vector3(0,0,.81*end))
			disc(cap,0,.42,.49,"344269")
			disc(cap,.26,.29,.05,light)
			disc(cap,.3,.16,.03,plasma)
	build_ball()

func build_ball():
	ball = mount(self,Vector3.ZERO)
	shape(ball,Vector3.ZERO,Vector3.ONE*.42,shine)
	halo(ball,0,.237,.024,gold).rotation.x = -.52
	var glow = shader_mat(preload("res://bloom.gdshader"))
	glow.set_shader_parameter("tint",Color("ffb63698"))
	shape(ball,Vector3.DOWN*.21,Vector3(1.47,1.47,1),glow,"plane").rotation.x = -PI/2
	for i in 12:
		var mat = paint(Color(1.,.68,.16,.78-i*.06),true)
		trail.append(shape(self,Vector3.ZERO,Vector3.ONE*.2,mat))
	impact = mount(self,Vector3.ZERO)
	for i in 24:
		debris.append(box(impact,Vector3.ZERO,Vector3.ONE*.08,goal_color if i%3 else shine))

func play(state,dt,_t):
	var pg = state.pong
	var pos = Vector3((pg.bx-400.)*.02,.25,(pg.by-300.)*.02)
	var score = Vector2i(pg.s0,pg.s1)
	var dx = pos.x-previous_pos.x
	var scored = previous_score.x>=0 and previous_score!=score
	if scored:
		last_team = 0 if score.x>previous_score.x else 1
		flash = 1.
		impact_age = 0.
		impact.position = Vector3(8.-16.*last_team,.25,previous_pos.z)
		goal_color.albedo_color = TEAMS[last_team]
		history.clear()
		previous_dx = 0.
	elif previous_dx*dx<0 and absf(previous_pos.x)>6.:
		impact_age = 0.
		impact.position = previous_pos
		goal_color.albedo_color = Color("ffe477")
	if previous_score==score and dx!=0: previous_dx = dx
	previous_pos = pos
	previous_score = score
	ball.position = pos
	ball.visible = state.phase==3
	paddles[0].position.z = (pg.py0-300.)*.02
	paddles[1].position.z = (pg.py1-300.)*.02
	surface.set_shader_parameter("paddles",Vector2(paddles[0].position.z,paddles[1].position.z))
	surface.set_shader_parameter("ball",Vector2(pos.x,pos.z))
	surface.set_shader_parameter("charge",clampf((pg.spd-6.5)/15.,0.,1.))
	flash = maxf(0.,flash-dt*1.45)
	surface.set_shader_parameter("goal",flash*(1.-2.*last_team))
	for i in 2:
		goals[i].scale.x = 1.+(flash*1.38 if i!=last_team else 0.)
	animate_ball(pos,dt)

func animate_ball(pos,dt):
	if history.is_empty() or pos!=history.front():
		history.push_front(pos)
		if history.size()>13: history.pop_back()
	for i in trail.size():
		var dot = trail[i]
		dot.visible = ball.visible and history.size()>i+1
		if not dot.visible: continue
		var diff = history[i]-history[i+1]
		dot.position = history[i+1]+diff*.5
		dot.rotation.y = atan2(diff.x,diff.z)
		var width = .30*(1.-i/13.)
		dot.scale = Vector3(width,width,diff.length()+width)
	impact_age += dt
	var u = minf(1.,impact_age/(.58 if flash>0 else .22))
	impact.visible = u<1.
	if impact.visible:
		for i in debris.size():
			var a = TAU*i/debris.size()
			var reach = u*(1.+i%4)*(.77 if flash>0 else .27)
			debris[i].position = Vector3(cos(a)*reach,sin(u*PI)*(.3+i%3*.25),sin(a)*reach)
			debris[i].rotation = Vector3(a,u*9.,a)
			debris[i].scale = Vector3(.055,.19,.075)*(1.-u)

func leave():
	super.leave()
	history.clear()
	previous_score = Vector2i(-1,-1)
	previous_dx = 0.
	flash = 0.
	impact_age = 1.
