extends "res://parts.gd"

const POOL = [0,1,2,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20]
const ORDER = [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20]
const COLORS = ["ffca53","5df3ff","ff795a","74ffbe","d69bff","ff7940","ff59d8","a3ff3a","ff386d","3effdd","ffa331","8cff32","ff78bf","79eaff","ffce34","ff5732","42e1ca","52baff","ff6595","7affdd","c6fd54"]
const NAMES = ["Coins","Pong","Hot Potato","Random","Falling Floor","Cosmic Sumo","Color Rush","Cosmic Racers","Blaster Battle","Light Trails","Tower Trouble","Cosmic Run","Pixel Pulse","Frost Drift","Crown Chase","Lava Climb","Sky Stack","Rocket Rush","Shopping Chaos","Lunar Rescue","Alien Abduction"]
const PHASE_MODE = {2:0,3:1,5:2,8:4,9:5,10:6,11:7,12:8,13:9,14:10,15:11,16:12,17:13,18:14,19:15,20:16,21:17,22:18,23:19,24:20}
const RULES = [
	"Zbierz najwięcej monet w 30 sekund.",
	"Poruszaj paletką w górę i w dół. Zdobądź 3 punkty.",
	"Dotknij rywala, żeby przekazać bombę przed wybuchem.",
	"",
	"Uciekaj z pomarańczowych pól. Przetrwaj do końca.",
	"Zepchnij rywali z areny. Masz 3 życia. Szarża co 2,5 s.",
	"Zamaluj jak najwięcej pól w 45 sekund. Przejmuj też pola rywali!",
	"3 okrążenia. Trzymaj DRIFT na zakręcie i puść, gdy naładujesz turbo!",
	"Przytrzymaj STRZAŁ. Chowaj się za osłonami. Zdobądź najwięcej eliminacji!",
	"Skręcaj w lewo i prawo. Unikaj band i wszystkich śladów, także własnego!",
	"Zanoś klocki do bazy. Po zdobyciu rakiety wskaż wieżę joystickiem i strzel!",
	"Bieg automatyczny • Steruj w górę i w dół. Skacz nad przeszkodami!",
	"Odtwórz 3 wzory jako pierwszy. Strzałki przesuwają kursor, przycisk maluje lub wymazuje pole.",
	"Wyceluj i zablokuj moc. Po 3 ślizgach wygrywa najwyższa suma punktów z pól lądowania.",
	"Przejmij koronę szarżą. Wygrywa gracz z najdłuższym czasem w koronie.",
	"Dotrzyj na 36. piętro lub przetrwaj najdłużej. Zielony kryształ wzmacnia skok, niebieski przyspiesza.",
	"Układaj piętra, gdy blok jest nad dachem. Idealne trafienie zachowuje rozmiar. Wygrywa najwyższy budynek.",
	"Leć do promu! Pod ekranem trójkąt wskazuje pozycję, a NITRO działa mocniej.",
	"Weź produkt ze środka i wróć do swojego rogu. Trafienie +3, pomyłka −2.",
	"Wyląduj pionowo na białym polu. Utrzymaj pozycję przez sekundę.",
	"Przytrzymaj promień nad zwierzęciem. Taranuj UFO, żeby przerwać porwanie."
]
var lens = Camera3D.new()
var worlds = {}
var orbits = {}
var balls = {}
var sky
var backdrop

func build(texture):
	position.x = 100
	add_child(lens)
	lens.fov = rad_to_deg(2*atan(.45))
	lens.position.z = 10
	sky = paint("8786b6",true)
	sky.albedo_texture = texture
	backdrop = shape(self,Vector3(0,0,-12),Vector3(38,21.4,1),sky,"plane")
	for i in ORDER.size():
		var mode = ORDER[i]
		var color = Color(COLORS[mode])
		var pivot = mount(self,Vector3((i-2)*3.02,.69,0))
		worlds[mode] = pivot
		var glow = shader_mat(preload("res://bloom.gdshader"))
		glow.set_shader_parameter("tint",Color(color,.66))
		shape(pivot,Vector3(0,0,-.8),Vector3(4.3,4.3,1),glow,"plane")
		var mat = shader_mat(preload("res://world.gdshader"))
		mat.set_shader_parameter("mode",mode)
		mat.set_shader_parameter("tint",color)
		var ball = shape(pivot,Vector3.ZERO,Vector3.ONE*2.08,mat,"shell")
		ball.rotation.z = .24 if i%2 else -.32
		balls[mode] = ball
		var axis = mount(pivot,Vector3.ZERO)
		axis.rotation = Vector3(.26,0,ball.rotation.z)
		halo(axis,0,1.37,.009,paint(Color(color,.65),true))
		var orbit = mount(axis,Vector3.ZERO)
		orbits[mode] = orbit
		var bright = paint(color,true)
		match mode:
			0:
				for j in 7:
					var spin = mount(orbit,Vector3.ZERO)
					spin.rotation.y = TAU*j/7
					var coin = mount(spin,Vector3(0,0,1.37))
					coin.rotation.x = 1.15
					disc(coin,0,.25,.07,bright)
					halo(coin,.04,.09,.014,paint("fff9ad",true))
			1:
				for side in [-1,1]:
					box(pivot,Vector3(1.19*side,side*.26,0),Vector3(.095,.58,.13),bright)
				shape(orbit,Vector3(0,0,1.37),Vector3.ONE*.2,paint("ffffff",true))
			2,4:
				for j in 13:
					var a = j*TAU/13
					var debris = box(orbit,Vector3(sin(a)*1.37,0,cos(a)*1.37),Vector3.ONE*(.06+j%4*.035),bright if j%3 else "704380")
					debris.rotation = Vector3(a,a*.45,a)
			16:
				for j in 6:
					box(orbit,Vector3(0,j*.18-.45,1.1),Vector3(.88,.12,.7),bright).rotation.y = j*.16
			17:
				for j in 8:
					var pin = mount(orbit,Vector3.ZERO)
					pin.rotation.y = TAU*j/8
					box(pin,Vector3(0,0,1.35),Vector3(.18,.48,.12),bright).rotation.z = .5
			18:
				for j in 6:
					var basket = mount(orbit,Vector3.ZERO)
					basket.rotation.y = TAU*j/6
					box(basket,Vector3(0,0,1.35),Vector3(.32,.27,.25),"f93082")
					box(basket,Vector3(0,0,1.35),Vector3(.07,.29,.27),bright)
					box(basket,Vector3(0,.06,1.35),Vector3(.35,.05,.27),bright)
			19:
				for j in 8:
					var pin = mount(orbit,Vector3.ZERO)
					pin.rotation.y = TAU*j/8
					box(pin,Vector3(0,0,1.35),Vector3(.18,.48,.12),bright).rotation.z = .5
			20:
				for j in 8:
					var pin = mount(orbit,Vector3.ZERO)
					pin.rotation.y = TAU*j/8
					box(pin,Vector3(0,0,1.35),Vector3(.18,.48,.12),bright).rotation.z = .5
			14,15:
				for j in 12:
					var spark = mount(orbit,Vector3.ZERO)
					spark.rotation.y = TAU*j/12
					box(spark,Vector3(0,0,1.34),Vector3(.23,.23,.09),bright).rotation.z = PI/4
			13:
				for j in 18:
					var shard = mount(orbit,Vector3.ZERO)
					shard.rotation.y = TAU*j/18
					box(shard,Vector3(0,0,1.4),Vector3(.1,.24+(j%3)*.1,.12),bright).rotation.z = .56
			12:
				for j in 16:
					var pixel = mount(orbit,Vector3.ZERO)
					pixel.rotation.y = TAU*j/16
					box(pixel,Vector3(0,0,1.35),Vector3.ONE*.2,bright if j%2 else "ffffff")
			11:
				for j in 12:
					var flag = mount(orbit,Vector3.ZERO)
					flag.rotation.y = TAU*j/12
					box(flag,Vector3(0,0,1.36),Vector3(.34,.21,.08),bright if j%2 else "ffffff")
			10:
				for j in 8:
					var spin = mount(orbit,Vector3.ZERO)
					spin.rotation.y = TAU*j/8
					var brick = mount(spin,Vector3(0,0,1.37))
					box(brick,Vector3.ZERO,Vector3(.32,.15,.17),paint(["ff4270","4bddff","ffdf47","66ff9c"][j%4],true))
					for side in [-1,1]:
						var stud = disc(brick,.09,.095,.055,bright)
						stud.position.x = side*.08
			9:
				for side in [-1,1]:
					halo(axis,.16*side,1.3,.032,bright if side>0 else paint("ff49a9",true))
					shape(orbit,Vector3(0,.16*side,side*1.3),Vector3.ONE*.2,paint("ffffff",true))
			8:
				for side in [-1,1]:
					var laser = mount(orbit,Vector3(0,0,1.34*side))
					box(laser,Vector3.ZERO,Vector3(.82,.08,.08),bright)
					box(laser,Vector3.ZERO,Vector3(.68,.1,.04),paint("ffffff",true))
			7:
				halo(axis,.12,1.31,.04,bright)
				halo(axis,-.12,1.31,.04,bright)
				for j in 8:
					var arm = mount(orbit,Vector3.ZERO)
					arm.rotation.y = TAU*j/8
					box(arm,Vector3(0,0,1.31),Vector3(.34,.06,.065),paint("ffffff",true))
			6:
				for j in 12:
					var spin = mount(orbit,Vector3.ZERO)
					spin.rotation.y = TAU*j/12
					var tint = paint(["ff50bf","4cffff","fff48c","88ff87"][j%4],true)
					box(spin,Vector3(0,0,1.37),Vector3.ONE*.15,tint).rotation.z = PI/4
			5:
				for j in 3:
					halo(axis,.12*(j-1),1.25+.09*j,.032,bright if j!=1 else paint("fff299",true))
			3:
				halo(axis,0,1.25,.025,bright)
				var mark = Label3D.new()
				mark.text = "?"
				mark.font_size = 180
				mark.pixel_size = .008
				mark.outline_size = 14
				mark.outline_modulate = Color("143466")
				pivot.add_child(mark)
				mark.position = Vector3(-.69,-.075,1.10)
	lens.current = false

const FLIGHT_TICKS = 60
const REVEAL_TICKS = 12

func move(t,state):
	var focus = int(state.last_game)
	var zoom = 0.
	if state.phase != 1 and (state.countdown_ticks > 0 or state.get("practice",false)):
		zoom = smoothstep(0.,1.,float(FLIGHT_TICKS-state.get("flight_ticks",0))/(FLIGHT_TICKS-REVEAL_TICKS))
	var voting = state.phase == 1
	var flying = state.get("flight_ticks",0)>0
	var slots = state.choices
	for mode in ORDER:
		var w = worlds[mode]
		var slot = slots.find(mode)
		w.visible = slot>=0 and (voting or (flying and (mode==focus or zoom<.5)))
		w.position.x = (slot-1.5)*3.76
		w.position.y = .69+.065*sin(t*1.6+mode)
		w.scale = Vector3.ONE*(.93+.022*state.votes.count(slot) if voting else (1. if mode==focus else maxf(.001,1.-2.*zoom)))
		balls[mode].rotation.y = t*.21+mode
		orbits[mode].rotation.y = t*.65+mode
	if not voting and not slots.has(focus):
		worlds[focus].position.x = 5.64
		worlds[focus].visible = flying
		worlds[3].visible = false
	var target = worlds.get(focus,worlds[0]).position
	lens.position = Vector3(target.x*zoom,target.y*zoom,10.-6.15*zoom)
	backdrop.position.x = lens.position.x
	sky.albedo_color = Color("8989bd") if voting else Color("626197")
