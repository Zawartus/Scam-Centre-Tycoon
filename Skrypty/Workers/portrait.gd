extends RefCounted
# Oryginalny awatar 40 × 40. Własny portret grafika ma pierwszeństwo.
var pixels := Image.create_empty(40, 40, false, Image.FORMAT_RGBA8)
var rng := RandomNumberGenerator.new()
const INK := Color("292638")


func _r(x: int, y: int, w: int, h: int, color: Color) -> void:
	pixels.fill_rect(Rect2i(x, y, w, h), color)


func _pick(palette: Array) -> Color:
	return Color(palette[rng.randi_range(0, palette.size() - 1)])


func colors(worker: WorkerData) -> Dictionary:
	rng.seed = worker.employee_id * 17449 + worker.employee_name.hash()
	var sky := _pick(["98c9ca", "ecb378", "bbafda", "9ebdd6", "abd3aa", "eaa699"])
	var skin := _pick(["efad79", "f7c599", "d59369", "b97755", "e6a980"])
	var hair := _pick(["472f33","74432e","333347","bc5f36","d5a253","583a56","87482f"])
	var jacket := _pick(["347d86","40639a","af534c","745892","58805a","44617b"])
	var style := rng.randi_range(0, 4)
	return {"sky": sky, "skin": skin, "hair": hair, "jacket": jacket, "style": style}


func make(worker: WorkerData) -> Texture2D:
	if worker.portrait:
		return worker.portrait
	var palette := colors(worker)
	var sky: Color = palette.sky
	var skin: Color = palette.skin
	var hair: Color = palette.hair
	var jacket: Color = palette.jacket
	var style: int = palette.style
	var shade := skin.lerp(Color("762f40"), 0.32)
	var light := skin.lerp(Color("ffedd4"), 0.36)
	var hair_light := hair.lerp(Color("f3bb81"), 0.31)
	pixels.fill(sky)
	for y in range(0,40,4):
		_r(0,y,40,1,sky.lightened(0.08))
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
	if rng.randf() < 0.48:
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
