extends Node3D

@export var target_camera: Camera3D

func _ready() -> void:
	await get_tree().process_frame
	target_camera = get_viewport().get_camera_3d()

func _process(delta: float) -> void:
	if target_camera == null:
		return
		
	look_at(target_camera.global_position, Vector3.UP)
