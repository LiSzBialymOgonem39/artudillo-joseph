extends Node3D

@export var camera_path: NodePath
@export var target_body_path: NodePath

@export var max_distance := 60.0
@export var hook_projectile_speed := 60.0

@export var rope_pull_force := 45.0
@export var rope_spring_force := 28.0
@export var max_swing_speed := 28.0
@export var rope_shortening_speed := 8.0

@export var gravity_boost := 8.0

@onready var camera: Camera3D = get_node(camera_path)
@onready var target_body: CharacterBody3D = get_node(target_body_path)
@onready var hook_visual: MeshInstance3D = $HookLine

var is_aiming := false
var is_shooting := false
var is_hooking := false
var has_target := false

var aim_point := Vector3.ZERO
var hook_point := Vector3.ZERO
var rope_length := 0.0


func _ready() -> void:
	hook_visual.visible = false


func _physics_process(delta: float) -> void:
	if is_aiming and not is_shooting and not is_hooking:
		update_target()

	if is_shooting:
		move_hook_visual(delta)

	if is_hooking:
		apply_spiderman_swing(delta)


func start_aim() -> void:
	is_aiming = true
	update_target()


func stop_aim() -> void:
	is_aiming = false
	stop_hook()
	has_target = false


func fire_hook() -> void:
	if not is_aiming:
		return

	if is_shooting or is_hooking:
		return

	update_target()

	if not has_target:
		print("HOOK: no valid target")
		return

	hook_point = aim_point

	is_shooting = true
	is_hooking = false

	hook_visual.global_position = target_body.global_position + Vector3(0.0, 1.2, 0.0)
	hook_visual.visible = true

	print("HOOK: fired at ", hook_point)


func stop_hook() -> void:
	is_shooting = false
	is_hooking = false
	hook_visual.visible = false


func update_target() -> void:
	var center := get_viewport().get_visible_rect().size * 0.5

	var from := camera.project_ray_origin(center)
	var dir := camera.project_ray_normal(center)
	var to := from + dir * max_distance

	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [target_body]

	var result := get_world_3d().direct_space_state.intersect_ray(query)

	if result.is_empty():
		has_target = false
		aim_point = to
		return

	var collider = result["collider"]
	aim_point = result["position"]

	if collider != null and collider.is_in_group("hookable"):
		has_target = true
	else:
		has_target = false


func move_hook_visual(delta: float) -> void:
	var to_target := hook_point - hook_visual.global_position
	var distance := to_target.length()

	if distance <= 0.3:
		is_shooting = false
		is_hooking = true
		hook_visual.global_position = hook_point

		rope_length = target_body.global_position.distance_to(hook_point)

		print("HOOK: attached, rope length: ", rope_length)
		return

	var dir := to_target.normalized()
	hook_visual.global_position += dir * hook_projectile_speed * delta


func apply_spiderman_swing(delta: float) -> void:
	hook_visual.global_position = hook_point

	var player_pos := target_body.global_position
	var to_hook := hook_point - player_pos
	var distance := to_hook.length()

	if distance <= 0.1:
		return

	var rope_dir := to_hook.normalized()

	# lina może się delikatnie skracać, żeby gracz był przyciągany do punktu
	rope_length = max(2.0, rope_length - rope_shortening_speed * delta)

	# jeżeli gracz jest dalej niż długość liny, lina go napina
	if distance > rope_length:
		var stretch := distance - rope_length
		target_body.velocity += rope_dir * stretch * rope_spring_force * delta

		# usuwamy część prędkości uciekającej od punktu zaczepienia
		var velocity_away := target_body.velocity.dot(-rope_dir)
		if velocity_away > 0.0:
			target_body.velocity += rope_dir * velocity_away * 0.7

	# ciągnięcie w stronę punktu, ale nie za mocne
	target_body.velocity += rope_dir * rope_pull_force * delta

	# dodatkowa grawitacja dla efektu huśtania
	target_body.velocity.y -= gravity_boost * delta

	# limit prędkości
	target_body.velocity = target_body.velocity.limit_length(max_swing_speed)
