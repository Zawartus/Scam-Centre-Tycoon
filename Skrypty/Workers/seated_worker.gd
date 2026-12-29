extends Sprite2D

const NeedBubble = preload("res://Skrypty/Workers/need_bubble.gd")
const Portrait = preload("res://Skrypty/Workers/portrait.gd")
# Krótkie serie pisania z przerwą na spojrzenie w ekran.
const POSES := [0,1,0,2,1,0,2,0,0,0,0,1,0,2,0,1,2,0,0,3,0,0,0,0]
static var _silhouettes: Array[Texture2D] = []
var frames: Array[Texture2D] = []
var phase := 0
var remaining := 0.0
var tired := false
var bubble := NeedBubble.new()


func _ready() -> void:
	set_process(false)
	bubble.name = "NeedBubble"
	add_child(bubble)
	# Scena biurka może zostać wczytana przed uruchomieniem autoloadów.
	get_node("/root/WorkerManager").worker_stats_changed.connect(_refresh_needs)


func start(worker: WorkerData) -> void:
	if _silhouettes.is_empty():
		var artist := Portrait.new()
		for pose in 4:
			_silhouettes.append(artist.seated(worker, pose))
	frames.assign(_silhouettes)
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
	bubble.visible = bubble.kind != NeedBubble.Kind.NONE
	bubble.advance(delta, flip_h)
	remaining -= delta
	if remaining <= 0.0:
		phase = (phase + 1) % POSES.size()
		texture = frames[POSES[phase]]
		remaining = 0.22 if tired else 0.115


func _refresh_needs() -> void:
	var worker: WorkerData = get_parent().assigned_worker
	tired = worker != null and worker.is_tired()
	bubble.sync(worker)
	bubble.advance(0.0, flip_h)
