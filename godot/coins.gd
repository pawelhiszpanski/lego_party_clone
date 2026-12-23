extends "res://arena3d.gd"

var tokens = []
var spins = []

func build(texture,environment):
	super.build(texture,environment)
	for i in 6: make_token()

func make_token():
	var token = mount(self,Vector3.ZERO,"Coin")
	tokens.append(token)
	var glow = shader_mat(preload("res://bloom.gdshader"))
	glow.set_shader_parameter("tint",Color("ffb31f98"))
	shape(token,Vector3.UP*.017,Vector3(1.52,1.52,1),glow,"plane").rotation.x = -PI/2
	halo(token,.032,.285,.014,gold)
	var spin = mount(token,Vector3.UP*.48)
	spins.append(spin)
	var medal = mount(spin,Vector3.ZERO)
	medal.rotation.x = PI/2
	disc(medal,0,.68,.13,gold)
	for side in [-1,1]:
		halo(medal,.07*side,.289,.036,shine)
		disc(medal,.074*side,.5,.015,paint("ed8817",true))
		box(medal,Vector3.UP*.093*side,Vector3(.24,.041,.24),shine).rotation.y = PI/4

func play(state,dt,t):
	super.play(state,dt,t)
	for i in tokens.size():
		var token = tokens[i]
		token.visible = state.phase==2 and i<state.coins.size()
		if not token.visible: continue
		token.position = place(state.coins[i])
		spins[i].rotation = Vector3(-.72,0,0)
		spins[i].rotate_object_local(Vector3.UP,t*3.4+i*.7)
		spins[i].position.y = .47+.068*sin(t*4+i)
