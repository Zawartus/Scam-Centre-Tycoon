extends Sprite2D

const NeedBubble = preload("res://Skrypty/Workers/need_bubble.gd")
const Look = preload("res://Skrypty/Workers/worker_look.gd")
const Portrait = preload("res://Skrypty/Workers/portrait.gd")
# Krótkie serie pisania z przerwą na spojrzenie w ekran.
const POSES := [0,1,0,2,1,0,2,0,0,0,0,1,0,2,0,1,2,0,0,3,0,0,0,0]
static var _silhouettes := {}
var frames: Array[Texture2D] = []
var phase := 0
var remaining := 0.0
var tired := false
var typing_interval := 0.115
var bubble := NeedBubble.new()


func _ready() -> void:
	set_process(false)
	bubble.name = "NeedBubble"
	add_child(bubble)
	# Scena biurka może zostać wczytana przed uruchomieniem autoloadów.
	get_node("/root/WorkerManager").worker_stats_changed.connect(_refresh_needs)


func start(worker: WorkerData) -> void:
	var profile := Look.profile(worker)
	if not _silhouettes.has(profile):
		var artist := Portrait.new()
		var poses: Array[Texture2D] = []
		for pose in 4:
			poses.append(artist.seated(worker, pose))
		_silhouettes[profile] = poses
	frames.assign(_silhouettes[profile])
	typing_interval = [0.115, 0.14, 0.093][worker.temperament]
	phase = (worker.employee_id * 7) % POSES.size()
	remaining = 0.0
	texture = frames[POSES[phase]]
	bubble.clear()
	_refresh_needs()
	show()
	set_process(true)


func stop() -> void:
	set_process(false)
	hide()
	texture = null
	frames.clear()
	bubble.clear()
	tired = false


func _process(delta: float) -> void:
	if not is_visible_in_tree() or get_parent().modulate.a < 1.0:
		bubble.hide()
		return
	# Kiedy wszystkie wyjścia są zastawione, przerwa odbywa się na krześle.
	if get_parent().assigned_worker.on_auto_break:
		bubble.hide()
		texture = frames[0]
		return
	bubble.visible = bubble.kind != NeedBubble.Kind.NONE
	bubble.advance(delta, flip_h)
	remaining -= delta
	if remaining <= 0.0:
		phase = (phase + 1) % POSES.size()
		texture = frames[POSES[phase]]
		remaining = 0.22 if tired else typing_interval


func _refresh_needs() -> void:
	if frames.is_empty():
		return
	var worker: WorkerData = get_parent().assigned_worker
	tired = worker != null and worker.is_tired()
	bubble.sync(worker)
	bubble.advance(0.0, flip_h)
