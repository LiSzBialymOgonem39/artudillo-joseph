extends RigidBody3D

@export_group("Camera")
@export var camera_rig: Node3D
@export var mouse_sensitivity: float = 0.007

@export_group("Movement")

## Siła poruszania kuli po ziemi.
@export var move_force := 35.0

## Siła sterowania kulą w powietrzu.
@export var air_move_force := 6.0

## Jednorazowy impuls skoku.
@export var jump_impulse := 7.0

## Tarcie toczenia. Bliżej 1.0 = kula dłużej zachowuje pęd.
@export var rolling_friction := 0.995

## Maksymalna prędkość ruchu kuli.
@export var max_linear_speed := 35.0

## Maksymalna prędkość obracania kuli.
@export var max_angular_speed := 25.0

## Dystans sprawdzania ziemi pod kulą.
@export var ground_check_distance := 1.2

var _look := Vector2.ZERO


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseMotion:
			_look = -event.relative * mouse_sensitivity


func _physics_process(delta: float) -> void:
	if camera_rig == null:
		return

	var input_x := Input.get_axis("move_left", "move_right")
	var input_z := Input.get_axis("move_backward", "move_forward")

	var forward := -camera_rig.global_transform.basis.z
	var right := camera_rig.global_transform.basis.x

	forward.y = 0.0
	right.y = 0.0

	forward = forward.normalized()
	right = right.normalized()

	var move_dir := forward * input_z + right * input_x

	if move_dir.length() > 0.0:
		move_dir = move_dir.normalized()

		var force := move_force

		if not is_on_ground():
			force = air_move_force

		apply_central_force(move_dir * force)

		var torque_dir := Vector3.UP.cross(move_dir)

		if torque_dir.length() > 0.0:
			torque_dir = torque_dir.normalized()
			apply_torque(torque_dir * force)

	if is_on_ground():
		angular_velocity *= rolling_friction

	if linear_velocity.length() > max_linear_speed:
		linear_velocity = linear_velocity.normalized() * max_linear_speed

	if angular_velocity.length() > max_angular_speed:
		angular_velocity = angular_velocity.normalized() * max_angular_speed

	if Input.is_action_just_pressed("jump") and is_on_ground():
		apply_central_impulse(Vector3.UP * jump_impulse)


func is_on_ground() -> bool:
	var space_state := get_world_3d().direct_space_state

	var from := global_position
	var to := global_position + Vector3.DOWN * ground_check_distance

	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var result := space_state.intersect_ray(query)

	return not result.is_empty()
