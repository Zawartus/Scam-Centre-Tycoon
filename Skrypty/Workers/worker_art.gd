extends Resource

# Zasób Assety/Workers/worker_art.tres. Puste pola używają grafiki tymczasowej.
@export_group("Portrety")
@export var sheet: Texture2D
@export var portraits: Array[Texture2D]
@export_group("Pisanie przy biurku")
@export var poses: Array[Texture2D]
@export_group("Ruch w biurze • poziome paski 48 × 64")
@export var walk_front: Texture2D
@export var walk_back: Texture2D
@export var turn: Texture2D
@export var rise: Texture2D
@export var stretch: Texture2D
@export var coffee: Texture2D
@export var talk: Texture2D
@export var listen: Texture2D
@export_group("Dymki")
@export var energy_icon: Texture2D
@export var mood_icon: Texture2D
@export var comfort_icon: Texture2D
@export var heart_icon: Texture2D
@export_group("Teczka")
@export var cover: Texture2D


func face(slot: int) -> Texture2D:
	if slot < 0:
		return null
	if slot < portraits.size() and portraits[slot]:
		return portraits[slot]
	if not sheet or slot >= 16:
		return null
	# Arkusz 4 × 4 może mieć wymiary niepodzielne przez 4.
	# Odcinamy margines między sąsiednimi wierszami wewnątrz AtlasTexture.
	var pitch := sheet.get_size() / 4.0
	var center := (Vector2(slot % 4, slot >> 2) + Vector2(0.5, 0.5)) * pitch
	var height := floorf(pitch.y) - 5.0
	var size := Vector2(minf(floorf(pitch.x) - 4.0, roundf(height * 225.0 / 241.0)), height)
	var tile := AtlasTexture.new()
	tile.atlas = sheet
	tile.region = Rect2((center - size / 2.0).round(), size)
	tile.filter_clip = true
	return tile


func pose(index: int) -> Texture2D:
	return poses[index] if index < poses.size() else null
