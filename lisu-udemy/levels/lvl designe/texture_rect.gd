extends TextureRect

@export var ray: RayCast3D
@onready var player: CharacterBody3D = $"../../PlayerController/Player"
@onready var ball: RigidBody3D = $"../../PlayerController/Ball"

@export var max_hook_distance := 60.0

@onready var dot_texture = preload("res://addons/grappling_hook_3d/example/dot_crosshair.png")
@onready var hook_texture = preload("res://addons/grappling_hook_3d/example/hook_crosshair.png")


func _process(_delta: float) -> void:
	var active_body := get_active_body()

	if ray == null or active_body == null:
		texture = dot_texture
		return

	ray.force_raycast_update()

	if not ray.is_colliding():
		texture = dot_texture
		return

	var hit_point := ray.get_collision_point()
	var distance := active_body.global_position.distance_to(hit_point)

	if distance <= max_hook_distance:
		texture = hook_texture
	else:
		texture = dot_texture


func get_active_body() -> Node3D:
	if ball != null and ball.visible:
		return ball

	return player
