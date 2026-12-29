extends RefCounted

const ART := preload("res://Assety/Workers/worker_art.tres")
const GOSC := preload("res://Assety/Workers/Gosc.png")
const INK := Color("393039")

var pixels := Image.create_empty(40, 40, false, Image.FORMAT_RGBA8)
var rng := RandomNumberGenerator.new()
var sky: Color
var skin: Color
var shade: Color
var light: Color
var hair: Color
var hair_light: Color
var jacket: Color
var style: int
var glasses: bool


func _r(x: int, y: int, w: int, h: int, color: Color) -> void:
	pixels.fill_rect(Rect2i(x, y, w, h), color)


func _pick(palette: Array) -> Color:
	return Color(palette[rng.randi_range(0, palette.size() - 1)])


# Ziarno zachowuje wygląd także po wczytaniu biura.
func _appearance(worker: WorkerData) -> void:
	rng.seed = worker.employee_id * 17449 + worker.employee_name.hash()
	sky = _pick(["969582", "a9a290", "aba699", "9da6a5", "a0a18b", "a3998a"])
	skin = _pick(["efad79", "f7c599", "d59369", "b97755", "e6a980"])
	shade = skin.lerp(Color("762f40"), 0.32)
	light = skin.lerp(Color("ffedd4"), 0.36)
	hair = _pick(["472f33","74432e","333347","bc5f36","d5a253","583a56","87482f"])
	hair_light = hair.lerp(Color("f3bb81"), 0.31)
	jacket = _pick(["347d86","40639a","af534c","745892","58805a","44617b"])
	style = rng.randi_range(0, 4)
	glasses = rng.randf() < 0.48


func make(worker: WorkerData) -> Texture2D:
	if worker.portrait:
		return worker.portrait
	# Starsze zapisy mogą mieć inną osobę z ID 1.
	if worker.has_first_profile():
		return GOSC
	var tile: Texture2D = ART.face(worker.portrait_slot)
	if tile:
		return tile
	_appearance(worker)
	pixels.fill(sky)
	_r(31,2,6,9,sky.darkened(0.1))
	_r(38,2,2,9,sky.darkened(0.1))
	for i in 9:
		_r(i,16-i,2,1,sky.darkened(0.09))
	for i in 12:
		_r(0, 28+i, 40, 1,sky.darkened(i*0.015))

	# Włosy za głową i kontur ramion.
	if style == 1 or style == 4:
		_r(7,12,26,19,INK)
		_r(8,12,24,18,hair.darkened(0.18))
		_r(9,17,1,11,hair_light)
		_r(30,18,1,9,hair_light)
	for i in 4:
		_r(12-i*3,29+i*2,16+i*6,11-i*2,INK)
	for i in 4:
		_r(12-i*3+1,30+i*2,14+i*6,10-i*2,jacket)
	_r(4,38,32,2,jacket.darkened(0.18))
	_r(8,34,4,1,jacket.lightened(0.24))
	_r(32,34,2,6,jacket.darkened(0.28))
	_r(15,26,10,7,INK)
	_r(16,26,8,7,shade)
	_r(17,30,6,3,skin)
	for i in 5:
		_r(13+i,30+i,4,2,Color("fff1d2"))
		_r(23-i,30+i,4,2,Color("f1e2c7"))
	_r(18,34,4,2,INK)
	_r(19,36,2,4,INK)

	# Uszy, szczęka i światło z lewej.
	_r(8,10,24,13,INK)
	_r(10,9,20,16,INK)
	_r(12,21,16,6,INK)
	_r(15,25,10,4,INK)
	_r(9,17,22,5,shade)
	_r(11,10,18,14,shade)
	_r(13,20,14,6,shade)
	_r(16,24,8,4,shade)
	_r(12,11,15,12,skin)
	_r(13,20,13,5,skin)
	_r(16,23,7,4,skin)
	_r(12,13,2,5,light)
	_r(13,20,3,2,skin.lerp(Color("e54d45"),0.26))
	_r(23,20,3,2,skin.lerp(Color("e54d45"),0.26))
	_r(19,19,1,2,light)
	_r(19,21,2,1,shade)
	for x in [14,22]:
		_r(x-1,15,5,1,hair.darkened(0.3))
		_r(x,17,3,3,Color("fff2d6"))
		_r(x+1,17,2,3,INK)
		_r(x+1,17,1,1,Color.WHITE)
	_r(17,23,6,1,Color("843e41"))
	_r(18,24,4,1,light)
	if glasses:
		for x in [12,21]:
			_r(x,16,7,1,INK)
			_r(x,16,1,4,INK)
			_r(x+6,16,1,4,INK)
			_r(x+1,20,5,1,INK)
		_r(19,17,2,1,INK)

	# Grzywka i warianty fryzur.
	_r(8,8,24,7,INK)
	_r(10,6,20,6,INK)
	_r(13,4,14,7,INK)
	_r(9,9,22,5,hair)
	_r(11,7,18,5,hair)
	_r(14,5,12,5,hair)
	_r(11,9,4,1,hair_light)
	_r(14,7,8,2,hair_light)
	_r(9,13,3,4,hair)
	_r(28,12,3,5,hair)
	_r(17,13,8,2,skin)
	if style == 0:
		_r(21,3,5,6,hair)
		_r(25,2,3,3,hair)
		_r(22,4,3,1,hair_light)
		_r(13,12,5,2,skin)
	elif style == 1:
		_r(13,11,14,4,hair)
		_r(21,12,1,3,hair_light)
	elif style == 2:
		_r(11,12,14,3,skin)
		_r(20,11,5,1,skin)
		_r(24,12,3,2,hair)
	elif style == 3:
		for x in [7,12,17,22,27]:
			_r(x,6 if x in [7,27] else 3,6,6,hair)
			_r(x+1,7 if x in [7,27] else 4,3,1,hair_light)
	else:
		_r(17,11,6,4,skin)
		_r(20,10,2,2,skin)
		_r(27,10,4,2,Color("ffcc78"))
	return ImageTexture.create_from_image(pixels)


# Na planie biura pracownik to mała, jasna sylwetka w skali mebla.
# Poszczególne klatki różnią się ułożeniem rąk i pochyleniem głowy.
func seated(_worker: WorkerData, pose := 0) -> Texture2D:
	var custom: Texture2D = ART.pose(pose)
	if custom:
		return custom
	var edge := Color("928b99")
	var shadow := Color("b9b6b8")
	var base := Color("d2d0cf")
	var highlight := Color("ebe9e6")
	pixels.fill(Color.TRANSPARENT)
	_r(6,23,11,12,edge)
	_r(5,25,11,9,edge)
	_r(6,24,10,10,base)
	_r(7,22,6,12,base)
	_r(5,26,2,6,highlight)
	_r(7,23,3,2,highlight)
	_r(7,33,8,2,shadow)
	_r(12,26,5,7,shadow)
	var far := 2 if pose == 2 else 0
	_r(15,26,4,4,edge)
	_r(17,28-far,5,3,edge)
	_r(15,25,4,4,base)
	_r(18,27-far,4,3,base)
	_r(20,27-far,2,1,highlight)
	var arm := 2 if pose == 1 else 0
	_r(9,28,5,7,shadow)
	_r(11,31-arm,5,5,edge)
	_r(13,33-arm,6,4,edge)
	_r(16,34-arm,6,3,shadow)
	_r(10,28,4,5,base)
	_r(12,31-arm,4,4,base)
	_r(14,33-arm,7,3,highlight)
	_r(19,34-arm,3,2,base)
	# Bez ciężkiego obrysu twarzy. Ciemniejsza prawa strona daje objętość.
	var nod := 1 if pose == 3 else 0
	_r(9+nod,16+nod,9,9,shadow)
	_r(10+nod,14+nod,7,11,base)
	_r(8+nod,17+nod,10,6,base)
	_r(12+nod,20+nod,6,6,shadow)
	_r(11+nod,16+nod,7,8,base)
	_r(14+nod,18+nod,5,5,base)
	_r(12+nod,14+nod,4,2,highlight)
	_r(10+nod,15+nod,3,2,highlight)
	_r(9+nod,17+nod,2,3,highlight)
	_r(17+nod,20+nod,2,3,shadow)
	return ImageTexture.create_from_image(pixels)
