extends Control

const FONT = preload("res://Assety/Fonts/Pixelta 16px.ttf")
const Finance = preload("res://Skrypty/finance_panel.gd")
const MONTHS := ["stycznia","lutego","marca","kwietnia","maja","czerwca","lipca","sierpnia","września","października","listopada","grudnia"]
const EN_MONTHS := ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]
const TIPS := ["Budowa   B","Poczta i wpływy    M","Scamy   C","Zespół   V","Firma  G","Talenty   T","Wyśrodkuj kamerę","Finanse i tempo pracy   [F]","Policja","Menu i ustawienia   Esc"]
const PALETTE := {"x":"12294f","b":"284675","s":"83aff1","w":"fffdf1","g":"b6cadd","a":"788dae","o":"de8038","y":"ffcd5e","r":"b45b32","m":"67da90","c":"2ab7e5","p":"ff7867"}
const PIXELS := [
	["......gggg....",".....gwwwwg...","....gwwwwwwg..","...aaagwwggga.",".....aggg.ggaa",".....yoaa..aa.","....yoo.......","...yoor.......","..yoor........",".yoor.........","yoor..........","oor..........."],
	[".gggggggggggg.","gwwwwwwwwwwwwg","wggwwwwwwwwggw","wwggwwwwwwggww","wwwggwwwwggwww","wwwwggwwggwwww","wwwggwggwggwww","wwggwwwwwwggww","wggwwwwwwwwggw","gwwwwwwwwwwwwg",".gggggggggggg."],
	["..xx.....xxx..",".xssx...xppx..",".xs.sx.x.ppx..",".xs..xxx..sx..","..x.x...x.x...",".xx..yy..xx...","x..x.yyo.x..x.","x.xx..o..xx.x.",".x..x...x..x..","..x..xxx..x...",".xc.x...x.sx..",".xcx.....xsx..","..x.......x..."],
	[".....xxxx.....","....xxxxxx....","...xxxxxxxx...","...xxxxxxxx...","...xxxxxxxx...","....xxxxxx....",".....xxxx.....","..bb......bb..",".xxxxxxxxxxxx.","xxxxxxxxxxxxxx","xxxxxxxxxxxxxx","bbbbbbbbbbbbbb"],
	["............m.","............m.","..........x.m.",".........ym.m.",".........ym.m.","......m..ym.m.","......m..ym.m.","...o..m..ym.m.","...o..m..ym.m.","p..o..m..ym.m.","p..o..m..ym.m.","xxxxxxxxxxxxxx"],
	[".....sssg.....","..ss.sssg.ss..",".sgggggggggss.",".sggwwwwggggs.","..ggwbbbxggg..","ssgwbbbbbgggss","ssgwbbbbbgggss","ssggxbbbxgggss","..gggxxxgggg..",".sggggggggggs.",".ssggggggggss.","..ss.sssg.ss..",".....sssg....."]
]
var toolbar
var game
var book
var buttons: Array[Button] = []
var status := Label.new()
var last := []
var origin := Vector2.ZERO


func setup(bar,scene) -> void:
	toolbar = bar
	game = scene
	book = scene.book
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_NEAREST
	for i in TIPS.size():
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for state in ["normal","pressed","hover","focus"]:
			b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		b.pressed.connect(_press.bind(i))
		b.mouse_entered.connect(queue_redraw)
		b.mouse_exited.connect(queue_redraw)
		add_child(b)
		buttons.append(b)
	add_child(status)
	status.mouse_filter = MOUSE_FILTER_IGNORE
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size",14)
	status.add_theme_color_override("font_color",Color("d4e4ff"))
	resized.connect(_layout)
	_layout()
	refresh()


func _layout() -> void:
	var width: float = size.x - (336 if game and not game.can_open_build_view else 0)
	origin = Vector2(floorf((width-702)/2),size.y-78)
	for i in 6:
		buttons[i].position = origin+Vector2(64*i,0)
		buttons[i].size = Vector2(64,64)
	buttons[6].position = origin+Vector2(384,0)
	buttons[6].size = Vector2(318,64)
	buttons[7].position = Vector2(12,10)
	buttons[7].size = Vector2(178,70)
	buttons[8].position = Vector2(12,81)
	buttons[8].size = Vector2(178,31)
	buttons[9].position = Vector2(size.x-76,10)
	buttons[9].size = Vector2(64,64)
	status.position = Vector2(0,origin.y-26)
	status.size = Vector2(width,22)
	queue_redraw()


func refresh() -> void:
	if not game:
		return
	for i in buttons.size():
		buttons[i].tooltip_text = tr(TIPS[i])
	status.visible = not game.can_open_build_view
	status.text = tr("R  Odbij       LPM  Zatwierdź       Esc  Anuluj") if game.object else tr("Wybierz mebel    PPM Edytuj    Esc Wyjdź")
	_layout()
	last.clear()
	queue_redraw()


func _press(i: int) -> void:
	if game.console.visible or book.blocked() or game.furniture_menu.visible or toolbar.dialog.visible:
		return
	match i:
		0: toolbar._switch(1 if game.can_open_build_view else 0)
		1,8: game.console.open("mail")
		2: toolbar._toggle_cases()
		3: toolbar._switch(2 if game.can_open_emplyee_view else 0)
		4: toolbar._company()
		5: toolbar._toggle_talents()
		6: game.camera.reset_view()
		7: toolbar._toggle_finance()
		9: game.console.open("pause")


func _process(_delta: float) -> void:
	if not game:
		return
	visible = not (game.console.visible or toolbar.talents.visible or toolbar.cases.visible or toolbar.finance.visible or toolbar.company_panel.visible or book.blocked())
	if not visible:
		return
	var state := [book.day,minute(),book.balance,book.heat,book.campaign.inbox.size(),book.campaign.story.pending(),book.office.total(),book.talents.available(),is_instance_valid(game.object)]
	if state != last:
		last = state
		buttons[1].tooltip_text = tr("Poczta i wpływy    M")+"    •    "+tr("Akta  ·  %d") % book.campaign.story.pending()
		buttons[2].tooltip_text = tr("Poziom biura %d    •    %d / %d XP\nRozmowy i rozwój biura   [C]") % [book.office_level(),book.office.fraction(),book.office.cost(book.office_level())]
		buttons[3].tooltip_text = tr("Zespół   V")+"    •    "+tr("Zespół  %d    /    Wolne  %d z %d") % [WorkerManager.employees.size(),WorkerManager.free_workers,WorkerManager.workplace_capacity]
		buttons[6].tooltip_text = tr("Wyśrodkuj kamerę")+"    •    "+tr("Do wypłaty: %d s") % ceili(book.DAY_SECONDS-book.elapsed)
		buttons[8].tooltip_text = tr("Policja")+"   •   "+tr("Wpływy")+"   [M]"
		buttons[5].tooltip_text = tr("Rozwój biura   [T]   •   Wolne punkty: %d") % book.talents.available()
		status.text = tr("R  Odbij       LPM  Zatwierdź       Esc  Anuluj") if game.object else tr("Wybierz mebel    PPM Edytuj    Esc Wyjdź")
		queue_redraw()


func minute() -> int:
	return clampi(floori(1440.0*book.elapsed/book.DAY_SECONDS),0,1439)


func calendar() -> String:
	var d := Time.get_date_dict_from_unix_time(Time.get_unix_time_from_datetime_string("2008-07-08T00:00:00") + 86400*(book.day-1))
	var months := EN_MONTHS if TranslationServer.get_locale().begins_with("en") else MONTHS
	return "%d %s %d" % [d.day,months[d.month-1],d.year]


func _tile(p: Vector2, extent: Vector2, active: bool) -> void:
	for layer in [[0,6,"071329"],[3,4,"274379"],[5,3,"80b0ed"],[7,2,"628ecb" if active else "4974af"]]:
		var r := Rect2(p,extent).grow(-layer[0])
		var k: int = layer[1]
		draw_rect(Rect2(r.position+Vector2(k,0),r.size-Vector2(2*k,0)),Color(layer[2]))
		draw_rect(Rect2(r.position+Vector2(0,k),r.size-Vector2(0,2*k)),Color(layer[2]))
	draw_rect(Rect2(p+Vector2(6,extent.y-8),Vector2(extent.x-12,4)),Color("274679"))


func _icon(p: Vector2,idx: int,orange := false) -> void:
	var rows: Array = PIXELS[idx]
	var corner := p+Vector2(11,roundf(32-1.5*rows.size()))
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key == ".":
				continue
			if orange:
				key = {"g":"o","s":"r","w":"y"}.get(key,key)
			draw_rect(Rect2(corner+Vector2(x,y)*3,Vector2(3,3)),Color(PALETTE[key]))


func _write(p: Vector2, value: String, tint: String, px := 21, limit := 155) -> void:
	var font: Font = FONT
	var width := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if width > limit:
		px = maxi(12,floori(px*limit/width))
	draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,limit,px,Color(tint))


func _weather(p: Vector2) -> void:
	var rainy: bool = book.day%3 == 2
	var temp: int = 15 + (book.day%3 - 1)*2 + roundi(3*sin((minute()-510)*TAU/1440.0))
	_write(p+Vector2(0,39),"%d°C" % temp,"ffde86",19,68)
	var pos := p+Vector2(71,12)
	if book.night() and not rainy:
		draw_rect(Rect2(pos+Vector2(7,4),Vector2(21,18)),Color("fff3bc"))
		draw_rect(Rect2(pos+Vector2(11,1),Vector2(13,25)),Color("fff3bc"))
		draw_rect(Rect2(pos+Vector2(15,1),Vector2(15,15)),Color("4974af"))
		for v in [Vector2(42,0),Vector2(56,7),Vector2(3,1)]:
			draw_rect(Rect2(pos+v,Vector2(3,3)),Color.WHITE)
	elif not rainy:
		for i in 8:
			var r := Vector2.RIGHT.rotated(i*PI/4)
			draw_rect(Rect2(pos+Vector2(20,15)+r*16,Vector2(4,4)),Color("ffd060"))
		draw_rect(Rect2(pos+Vector2(12,8),Vector2(20,18)),Color("ffcc4b"))
		draw_rect(Rect2(pos+Vector2(15,5),Vector2(14,24)),Color("fff0a0"))
	for r in [Rect2(4,20,62,12),Rect2(11,14,47,19),Rect2(23,7,23,26),Rect2(17,11,34,16)]:
		draw_rect(Rect2(pos+r.position,r.size),Color("e1f4ff"))
	draw_rect(Rect2(pos+Vector2(9,27),Vector2(52,5)),Color("a4cbee"))
	if rainy:
		for x in [13,29,45]:
			draw_rect(Rect2(pos+Vector2(x,36),Vector2(3,6)),Color("8eeafa"))


func _draw() -> void:
	if not game:
		return
	for i in buttons.size():
		var b := buttons[i]
		var active: bool = b.is_hovered() or (i==0 and not game.can_open_build_view) or (i==3 and not game.can_open_emplyee_view)
		_tile(b.position,b.size,active)
		if i<6 or i==9:
			_icon(b.position,mini(i,5),i==9)
		if i==1 or i==5:
			var n: int = book.campaign.inbox.size()+book.campaign.story.pending() if i==1 else book.talents.available()
			if n>0:
				draw_rect(Rect2(b.position+Vector2(42,-3),Vector2(23,22)),Color("9e353f"))
				_write(b.position+Vector2(46,14),str(n),"ffefac",16,18)
	var p := buttons[7].position
	_write(p+Vector2(13,28),tr("Dzień %d") % book.day,"f6fbff",22)
	_write(p+Vector2(13,56),Finance.dollars(book.balance),"71ff92" if book.balance>=0 else "ffb396",24)
	var danger := buttons[8].position
	draw_rect(Rect2(danger+Vector2(10,8),Vector2(158,14)),Color("132949"))
	draw_rect(Rect2(danger+Vector2(10,8),Vector2(1.58*book.heat,14)),Color("c44949" if book.heat>=75 else "3663a7"))
	_write(danger+Vector2(17,21),tr("Policja")+"   %d / 100" % book.heat,"ffffff",15)
	var time := buttons[6].position
	_weather(time+Vector2(13,0))
	_write(time+Vector2(163,26),calendar(),"f7fbff",19,146)
	_write(time+Vector2(163,51),"%02d:%02d" % [floori(minute()/60.0),minute()%60],"ffde74",22)
	var progress := clampf(float(book.office.fraction()) / maxi(1,book.office.cost(book.office_level())),0,1)
	var xp := origin+Vector2(138,54)
	draw_rect(Rect2(xp,Vector2(44,4)),Color("1a3352"))
	draw_rect(Rect2(xp,Vector2(44*progress,4)),Color("ffd46b"))
