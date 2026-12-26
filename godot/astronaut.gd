extends "res://parts.gd"

const COLORS = {"red":"ff394d","blue":"386bff","green":"12df85","yellow":"ffcd28","orange":"ff701c","purple":"9950ff","pink":"ff58bc","cyan":"00ddff"}
const INK = "121831"
const PEARL = "ecf8ff"
var suit = paint("ffffff")
var boots = []
var ice = paint("bfffff",true)
var body
var head
var arms = []
var eyes = []
var smile
var mouth
const HATS = ["none","cap","top","cowboy","army","crown","santa","wizard","cat","bunny","propeller","halo","horns","pirate","sprout"]
var accessory
var hat = "none"
var face = ""
var tint = Color.WHITE

func build_suit():
	body = mount(self,Vector3.UP*.32,"Suit")
	shape(body,Vector3(0,.8,-.4),Vector3(.97,1.06,.55),INK)
	shape(body,Vector3(0,.79,0),Vector3(1,1.19,.83),suit)
	disc(body,1.17,.92,.15,INK)
	disc(body,1.22,.96,.06,PEARL)
	disc(body,.55,.91,.11,INK)
	box(body,Vector3(0,.84,.398),Vector3(.5,.32,.074),PEARL)
	box(body,Vector3(0,.85,.44),Vector3(.41,.21,.03),INK)
	for i in 3:
		box(body,Vector3(.121*(i-1),.85,.46),Vector3(.077,.092,.03),ice if i<2 else paint("ff9f3c",true))
	head = mount(body,Vector3(0,1.86,0),"Helmet")
	shape(head,Vector3.ZERO,Vector3(1.71,1.55,1.51),suit,"shell")
	shape(head,Vector3(0,-.015,.207),Vector3(1.65,1.36,1.31),PEARL,"shell")
	shape(head,Vector3(0,-.015,.257),Vector3(1.56,1.25,1.32),INK,"shell")
	shape(head,Vector3(0,-.015,.31),Vector3(1.47,1.16,1.32),shader_mat(preload("res://visor.gdshader")),"shell")
	for s in [-1,1]:
		var boot = mount(body,Vector3(.252*s,0,0))
		boots.append(boot)
		shape(boot,Vector3(0,.35,0),Vector3(.404,.59,.44),suit)
		shape(boot,Vector3(0,.16,.073),Vector3(.48,.37,.67),PEARL)
		shape(boot,Vector3(0,.07,.073),Vector3(.49,.16,.68),INK)
		var arm = mount(body,Vector3(s*.47,1,0),"Shoulder")
		arms.append(arm)
		shape(arm,Vector3(0,-.16,0),Vector3(.38,.62,.42),suit)
		disc(arm,-.34,.38,.119,INK)
		disc(arm,-.38,.39,.042,ice)
		shape(arm,Vector3(0,-.53,0),Vector3(.38,.4,.42),PEARL)
		shape(arm,Vector3(-s*.14,-.48,.12),Vector3(.17,.21,.18),PEARL)
		shape(head,Vector3(s*.814,0,0),Vector3(.27,.65,.63),INK)
		shape(head,Vector3(s*.864,0,0),Vector3(.22,.51,.5),PEARL)
		shape(head,Vector3(s*.955,0,0),Vector3(.06,.29,.29),suit)
		eyes.append(shape(head,Vector3(.26*s,0,.926),Vector3(.115,.26,.085),ice))
		shape(head,Vector3(.393*s,-.147,.858),Vector3(.134,.052,.054),paint("ff839e",true))
	smile = mount(head,Vector3(0,-.16,.953))
	for i in range(-5,6):
		shape(smile,Vector3(i*.022,i*i*.002,-.018),Vector3(.049,.05,.056),ice)
	mouth = shape(head,Vector3(0,-.15,.948),Vector3(.126,.156,.064),ice)

func customize(p):
	var next = p.get("hat","none")
	if hat != next:
		hat = next
		if accessory:
			accessory.visible = false
			accessory.queue_free()
			accessory = null
		if hat != "none":
			accessory = preload("res://headwear.gd").new()
			head.add_child(accessory)
			accessory.build(hat,suit)
	face = p.face
	tint = Color(COLORS[p.color])
	suit.albedo_color = tint
	mouth.visible = face == "surprised"
	smile.visible = not mouth.visible

func blink_eyes(u):
	for i in 2:
		var blink = (face=="wink" and i==1) or fmod(u,3.54)<.13
		eyes[i].scale = Vector3(.18,.041,.08) if blink else Vector3(.115,.26,.085)
