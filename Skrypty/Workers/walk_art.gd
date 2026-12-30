extends RefCounted

# Kierunek bazowy w prawo. Drugą stronę uzyskujemy przez odbicie całej klatki.
const ART = preload("res://Assety/Workers/worker_art.tres")
const Look = preload("res://Skrypty/Workers/worker_look.gd")
const SIZE := Vector2i(48, 64)
const FOOT := Vector2(24, 56)
const COUNTS := {&"walk_front": 16, &"walk_back": 16, &"turn": 4, &"rise": 10, &"coffee": 32, &"stretch": 32, &"talk": 16, &"listen": 16}
const LINE := Color("403b55")
const DARK := Color("352f44")
const SHADE := Color("62617e")
const CLOTH := Color("777790")
const FOLD := Color("4a4b64")
static var _frames := {}
var _im: Image
var _look: Look


# Pamięć zależy od liczby profili, nie od liczby zatrudnionych osób.
# Ręczny pasek grafika ma zawsze pierwszeństwo i wspólną pamięć klatek.
static func frame(clip: StringName, index: int, profile := 0) -> Texture2D:
	if not _frames.has(clip):
		_frames[clip] = {}
	var poses: Dictionary = _frames[clip]
	var strip: Texture2D = ART.get(clip)
	if strip and strip.get_size() == Vector2(SIZE.x * COUNTS[clip], SIZE.y):
		var key := Vector2i(-1, index)
		if not poses.has(key) or poses[key].atlas != strip:
			var tile := AtlasTexture.new()
			tile.atlas = strip
			tile.region = Rect2i(index * SIZE.x, 0, SIZE.x, SIZE.y)
			tile.filter_clip = true
			poses[key] = tile
		return poses[key]
	var profile_key := Vector2i(profile, index)
	if not poses.has(profile_key):
		var artist = new()
		artist._look = Look.new(profile)
		poses[profile_key] = artist._paint(clip, index)
	return poses[profile_key]


func _box(p: Vector2, w: int, h: int, color: Color) -> void:
	_im.fill_rect(Rect2i(Vector2i(p.round()), Vector2i(w, h)), color)


# Pikselowe odcinki z zaokrąglonymi końcami. Zgięcie zostaje w punkcie b.
func _stroke(a: Vector2, b: Vector2, c: Vector2, r: int, color: Color) -> void:
	for end in [a, c]:
		var steps := maxi(1, ceili(b.distance_to(end)))
		for i in steps + 1:
			var p := b.lerp(end, float(i) / steps)
			_box(p - Vector2(r, r-1), 2*r+1, 2*r-1, color)
			_box(p - Vector2(r-1, r), 2*r-1, 2*r+1, color)


func _leg(hip: Vector2, shoe: Vector2, bend: float, near: bool) -> void:
	var ankle := shoe + Vector2(0,-3)
	var knee := hip.lerp(ankle, 0.53) + Vector2(1 + bend, -bend * 0.45)
	_stroke(hip, knee, ankle, 3, LINE)
	_stroke(hip, knee, ankle, 2, SHADE if near else FOLD)
	if near:
		_stroke(hip, knee, ankle - Vector2(1,1), 1, CLOTH)
	_box(shoe + Vector2(-2,-3), 6, 4, DARK)
	_box(shoe + Vector2(3,-2), 3, 3, DARK)
	_box(shoe + Vector2(-1,-3), 4, 2, LINE if near else FOLD)
	_box(shoe + Vector2(3,-2), 2, 1, SHADE)


func _arm(shoulder: Vector2, elbow: Vector2, hand: Vector2, near: bool) -> void:
	_stroke(shoulder, elbow, hand, 3, _look.edge)
	_stroke(shoulder, elbow, hand, 2, _look.shadow)
	if near:
		_stroke(shoulder, elbow, hand - Vector2(1,1), 1, _look.coat)
		_box(shoulder + Vector2(-2,-1), 2, 3, _look.light)
	_box(hand - Vector2(2,1), 4, 3, _look.cheek)
	_box(hand - Vector2(1,2), 3, 3, _look.skin if near else _look.cheek)


func _torso(chest: Vector2, hip: Vector2, back: bool, facing: int) -> void:
	_stroke(chest + Vector2(0,2), chest + Vector2(0,6), hip - Vector2(0,2), 6, _look.edge)
	_stroke(chest + Vector2(0,2), chest + Vector2(0,6), hip - Vector2(0,3), 5, _look.coat)
	_box(chest + Vector2(-4,1), 2, 9, _look.light)
	_box(chest + Vector2(4,3), 2, 8, _look.shadow)
	_box(hip + Vector2(-5,0), 11, 2, _look.shadow)
	_box(hip + Vector2(-5,2), 10, 1, LINE)
	if not back:
		var collar := chest + Vector2(facing, 1)
		if _look.tie:
			_box(collar + Vector2(-2,0), 5, 2, Color("fff0d3"))
			_box(collar + Vector2(-1,1), 3, 2, _look.accent)
			_box(collar + Vector2(0,3), 1, 6, _look.accent)
		else:
			_box(collar + Vector2(-3,0), 6, 1, _look.shadow)
			_box(collar + Vector2(-2,1), 4, 1, _look.light)


func _cup(p: Vector2, frame_index: int) -> void:
	_box(p + Vector2(-5,-4), 4, 4, DARK)
	_box(p + Vector2(-4,-3), 2, 2, SHADE)
	_box(p + Vector2(-3,-6), 8, 7, DARK)
	_box(p + Vector2(-2,-5), 6, 5, Color("d68048"))
	_box(p + Vector2(-2,-4), 4, 4, Color("ffbf70"))
	_box(p + Vector2(-3,-6), 8, 2, Color("fff0d4"))
	_box(p + Vector2(-2,-6), 6, 1, Color("875448"))
	for i in 2:
		var age := (frame_index + i*5) % 10
		var wave := roundf(1.3*sin(age*0.8))
		_box(p + Vector2(wave, -9-age), 2, 2, Color(1,0.96,0.88,0.8-age*0.07))


# Krótki obrót w miejscu. Stopy zbliżają się do siebie przy ustawieniu bokiem.
# Kolejne widoki to przód, skos, profil oraz skos od tyłu.
func _turn(index: int) -> void:
	var back := index == 3
	var width: int = [4, 3, 1, 3][index]
	var side := 1 if back else -1
	var hip := FOOT + Vector2(0, -18)
	var chest := hip + Vector2(0, -13)
	for near in [false, true]:
		var sign_x := side if near else -side
		var depth := 0 if index == 0 else (2 if near else -2)
		_leg(hip + Vector2(width * sign_x,0), FOOT + Vector2(width * sign_x,depth), 0, near)
	var far := chest + Vector2(-side * (width + 2), 1)
	_arm(far, far + Vector2(-side,6), far + Vector2(0,13), false)
	_torso(chest, hip, back, index*2)
	var head := chest + Vector2(1 if index != 0 else 0, -9)
	_look.head(_im, head, back, index == 0)
	var near_arm := chest + Vector2(side*(width+2), 2)
	_arm(near_arm, near_arm + Vector2(-1,6), near_arm + Vector2(index,12), true)


func _paint(clip: StringName, index: int) -> Texture2D:
	_im = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	if clip == &"turn":
		_turn(index)
		return ImageTexture.create_from_image(_im)
	var back := clip == &"walk_back"
	var walking := back or clip == &"walk_front"
	var t: float = float(index) / COUNTS[clip]
	var seated := 1.0 - smoothstep(0.0, 0.93, t) if clip == &"rise" else 0.0
	var stretch := smoothstep(0.25, 0.46, t) - smoothstep(0.65, 0.92, t) if clip == &"stretch" else 0.0
	var sip := smoothstep(0.19, 0.39, t) - smoothstep(0.56, 0.77, t) if clip == &"coffee" else 0.0
	var talking := clip == &"talk"
	var listening := clip == &"listen"
	var gesture := sin(PI*t) if talking else 0.0
	var swing := -cos(t * TAU) if walking else 0.0
	var bob := cos(t * TAU * 2) if walking else sin(t * TAU) * 0.7
	if clip == &"rise":
		bob = -sin(t*PI)*2.0
	var hip := FOOT + Vector2(0, -18 + bob + seated * 3)
	var lean := 1.0 if walking else 0.0
	if clip == &"rise":
		lean = 2.5 * sin(t*PI) - seated * 0.6
	var chest := hip + Vector2(lean - stretch, -13 - stretch * 2)
	var head := chest + Vector2(1 - stretch*2 + sip, -9 + seated)
	if listening:
		head += Vector2(1, 2) * maxf(0, -sin(t*TAU*2))
	if talking:
		head += Vector2(1, -1) * gesture
	for side in [1, -1]:
		var phase := fmod(t + (0.5 if side == 1 else 0.0), 1.0)
		# Przez pół kroku stopa pozostaje na podłodze, potem wraca łukiem.
		var step := (absf(phase - 0.5) * 32 - 8) if walking else 0.0
		var lift := maxf(0, -sin(phase * TAU)) if walking else 0.0
		var depth := -1 if back else 1
		var shoe := FOOT + Vector2(side*3*depth + step + seated*5, step*0.5*depth - side*1.5 - lift*5)
		if clip == &"rise":
			var weight := clampf((t - (0.32 if side == 1 else 0.08)) * 1.8, 0.0, 1.0)
			shoe += Vector2(-2, -3) * sin(weight*PI)
		_leg(hip + Vector2(side*3*depth,0), shoe, lift*3 + seated*5, side < 0)
	var near_side := 1 if back else -1
	var reach := sin(stretch*PI)
	var far := chest + Vector2(-near_side*5,-1)
	var far_hand := far + Vector2(2 - 7*swing, 12)
	far_hand = far_hand.lerp(chest + Vector2(13,5), seated)
	far_hand = far_hand.lerp(chest + Vector2(8,-16), stretch) + Vector2(reach*10, 0)
	_arm(far, far.lerp(far_hand, 0.5) + Vector2(3*stretch-2,0), far_hand, false)
	_torso(chest, hip, back, 3)
	_look.head(_im, head, back, false, talking and index in [2,3,6,9,10,13])
	var shoulder := chest + Vector2(near_side*5,2)
	var hand := shoulder + Vector2(2 + 8*swing, 12 + swing*2)
	hand = hand.lerp(chest + Vector2(8,9), seated)
	hand = hand.lerp(chest + Vector2(-8,-15), stretch) - Vector2(reach*11, 0)
	if clip == &"coffee":
		hand = chest + Vector2(7,8).lerp(Vector2(6,-2), sip)
	if talking:
		# Otwarta dłoń, potem krótki ruch nadgarstka w stronę rozmówcy.
		hand = hand.lerp(chest + Vector2(10, 1 + sin(t*TAU*2)*2), gesture)
	if listening:
		hand = hand.lerp(chest + Vector2(2, 9), sin(t*PI)*0.7)
	var elbow := shoulder.lerp(hand, 0.55) + Vector2(-2 - 4*stretch, 1 + sip*3 + seated*2)
	if talking:
		elbow += Vector2(-1, 4) * gesture
	_arm(shoulder, elbow, hand, true)
	if clip == &"coffee":
		_cup(hand + Vector2(3,0), index)
	if seated > 0.65:
		# Blat zasłania nogi w pierwszych klatkach wstawania.
		var cut := roundi(41 - seated*6)
		_im.fill_rect(Rect2i(0, cut, SIZE.x, SIZE.y-cut), Color.TRANSPARENT)
	return ImageTexture.create_from_image(_im)
