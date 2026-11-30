extends Node

signal furniture_selected(scene: PackedScene)

var selected_furniture_scene: PackedScene = null


func select_furniture(scene: PackedScene) -> void:
	selected_furniture_scene = scene
	furniture_selected.emit(scene)
