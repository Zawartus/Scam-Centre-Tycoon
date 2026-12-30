@tool
extends GridContainer

const GRID_CELL = preload("res://Grid/grid_cell.tscn")

@export var width := 5:
	set(value):
		width = maxi(1, value)
		_refresh_if_ready()
@export var height := 5:
	set(value):
		height = maxi(1, value)
		_refresh_if_ready()
@export var cellWidth := 100:
	set(value):
		cellWidth = maxi(1, value)
		_refresh_if_ready()
@export var cellHeight := 100:
	set(value):
		cellHeight = maxi(1, value)
		_refresh_if_ready()
@export var borderSize := 0:
	set(value):
		borderSize = maxi(0, value)
		_refresh_if_ready()


func _ready() -> void:
	# Wszystkie właściwości sceny są już wczytane. Rodzic odczyta gotowe
	# pola w swoim _ready(), zanim Godot wykona pierwszą klatkę.
	_sync_grid()


func _refresh_if_ready() -> void:
	if is_node_ready():
		_sync_grid()


func _sync_grid() -> void:
	add_theme_constant_override("h_separation", borderSize)
	add_theme_constant_override("v_separation", borderSize)
	columns = width
	var count := width * height
	# Samo queue_free() zostawia nadmiarowe pola w obliczeniach rozmiaru
	# i numeracji do końca klatki. Odłącz je od kontenera od razu.
	for i in range(count, get_child_count()):
		var extra := get_child(-1)
		remove_child(extra)
		extra.queue_free()
	for i in range(get_child_count(), count):
		add_child(GRID_CELL.instantiate())
	for cell: Control in get_children():
		cell.custom_minimum_size = Vector2(cellWidth, cellHeight)
