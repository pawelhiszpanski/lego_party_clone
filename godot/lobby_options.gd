extends Control

signal changed
const SETTINGS = "user://preferences.cfg"
var language = "pl"
var muted = false
var font
var persist = true

func setup(base,save_preferences):
	font = base
	persist = save_preferences
	preload("res://language.gd").install()
	var prefs = ConfigFile.new()
	if persist and prefs.load(SETTINGS)==OK:
		language = "en" if prefs.get_value("display","language","pl")=="en" else "pl"
		muted = prefs.get_value("audio","muted",false)
	TranslationServer.set_locale(language)
	position = Vector2(586,40)
	size = Vector2(388,64)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND

func choose(code):
	language = code
	TranslationServer.set_locale(language)
	apply()

func toggle_sound():
	muted = not muted
	apply()

func apply():
	if persist:
		var prefs = ConfigFile.new()
		prefs.set_value("display","language",language)
		prefs.set_value("audio","muted",muted)
		prefs.save(SETTINGS)
	queue_redraw()
	changed.emit()

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if event.position.x>=276: toggle_sound()
		else: choose("pl" if event.position.x<138 else "en")
		accept_event()

func _draw():
	for i in 3:
		var x = i*138
		var active = [language=="pl",language=="en",not muted][i]
		var ink = Color("7af5ff") if active else Color("adbbdc")
		var style = StyleBoxFlat.new()
		style.bg_color = Color("143658ef") if active else Color("0b1230ef")
		style.border_color = ink if active else Color("475688")
		style.set_border_width_all(2)
		style.set_corner_radius_all(18)
		draw_style_box(style,Rect2(x,0,128 if i<2 else 108,62))
		draw_string(font,Vector2(x+72,40),["PL","EN","M"][i],HORIZONTAL_ALIGNMENT_LEFT,-1,25,ink)
		if i==0:
			draw_rect(Rect2(18,17,42,14),Color.WHITE)
			draw_rect(Rect2(18,31,42,14),Color("e52650"))
		elif i==1:
			draw_rect(Rect2(x+18,17,42,28),Color("193586"))
			for width in [6,2]:
				var c = Color.WHITE if width==6 else Color("ef2847")
				for sign_y in [-1,1]:
					draw_line(Vector2(x+20,31-sign_y*12),Vector2(x+58,31+sign_y*12),c,width,true)
				draw_line(Vector2(x+39,17),Vector2(x+39,45),c,width+4)
				draw_line(Vector2(x+18,31),Vector2(x+60,31),c,width+4)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(x+18,25),Vector2(x+26,25),Vector2(x+38,15),Vector2(x+38,47),Vector2(x+26,37),Vector2(x+18,37)]),ink)
			if muted:
				for side in [-1,1]: draw_line(Vector2(x+44,31-6*side),Vector2(x+56,31+6*side),Color.CORAL,3,true)
			else:
				for radius in [10,17]: draw_arc(Vector2(x+38,31),radius,-.74,.74,12,ink,3,true)
