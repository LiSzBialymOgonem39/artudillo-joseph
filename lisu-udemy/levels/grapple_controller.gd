extends Node

@export_group("References")
@export var ray: RayCast3D
@export var rope: Node3D

@export var player: CharacterBody3D
@export var ball: RigidBody3D

@export var player_body_to_ignore: CollisionObject3D
@export var ball_body_to_ignore: CollisionObject3D


@export_group("Rope Physics")

## Minimalna długość liny.
@export var min_rope_length := 3.0

## Sztywność liny.
@export var stiffness := 90.0

## Tłumienie ruchu.
@export var damping_strength := 0.6

## Maksymalna prędkość podczas hooka.
@export var max_grapple_speed := 60.0


@export_group("Rope Boost")

## Siła boosta na linie.
@export var rope_boost_force := 55.0

## Maksymalny czas działania boosta.
@export var max_rope_boost_time := 1.0


var target: Vector3
var launched := false
var rest_length := 0.0

var rope_boost_timer := 0.0
var rope_boost_active := false


func _ready() -> void:
	if ray == null:
		push_error("RayCast3D not assigned!")
		return

	if player_body_to_ignore != null:
		ray.add_exception(player_body_to_ignore)

	if ball_body_to_ignore != null:
		ray.add_exception(ball_body_to_ignore)

	if rope != null:
		rope.visible = false


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("shoot"):
		launch()

	if Input.is_action_just_released("shoot"):
		retract()

	if launched:
		handle_grapple(delta)
		handle_rope_boost(delta)

	update_rope()


func get_active_body() -> Node3D:
	if ball != null and ball.visible:
		return ball

	return player


func get_active_position() -> Vector3:
	var body := get_active_body()
	return body.global_position


func get_active_velocity() -> Vector3:
	var body := get_active_body()

	if body is CharacterBody3D:
		return body.velocity

	if body is RigidBody3D:
		return body.linear_velocity

	return Vector3.ZERO


func add_force_to_active(force: Vector3, delta: float) -> void:
	var body := get_active_body()

	if body is CharacterBody3D:
		body.velocity += force * delta
		body.velocity = body.velocity.limit_length(max_grapple_speed)

	elif body is RigidBody3D:
		body.apply_central_force(force)


func clamp_active_speed() -> void:
	var body := get_active_body()

	if body is CharacterBody3D:
		body.velocity = body.velocity.limit_length(max_grapple_speed)

	elif body is RigidBody3D:
		body.linear_velocity = body.linear_velocity.limit_length(max_grapple_speed)


func launch() -> void:
	ray.force_raycast_update()

	if not ray.is_colliding():
		return

	var collider := ray.get_collider()

	if collider == player_body_to_ignore:
		return

	if collider == ball_body_to_ignore:
		return

	target = ray.get_collision_point()

	rest_length = max(
		min_rope_length,
		get_active_position().distance_to(target)
	)

	launched = true

func retract() -> void:
	launched = false

	rope_boost_active = false
	rope_boost_timer = 0.0

	if rope != null:
		rope.visible = false


func handle_grapple(delta: float) -> void:
	var current_pos := get_active_position()
	var current_velocity := get_active_velocity()

	var to_target := target - current_pos
	var distance := to_target.length()

	if distance <= 0.01:
		return

	var rope_dir := to_target.normalized()

	# Lina działa tylko gdy jest napięta.
	var displacement := distance - rest_length

	if displacement > 0.0:
		var spring_force := rope_dir * stiffness * displacement

		var velocity_along_rope := current_velocity.dot(rope_dir)

		var damping_force := (
			-rope_dir
			* velocity_along_rope
			* damping_strength
		)

		var final_force := spring_force + damping_force

		add_force_to_active(final_force, delta)

	clamp_active_speed()


func handle_rope_boost(delta: float) -> void:
	var body := get_active_body()

	# Boost działa tylko na kuli.
	if not (body is RigidBody3D):
		rope_boost_active = false
		rope_boost_timer = 0.0
		return

	# Start boosta po wciśnięciu PPM.
	if Input.is_action_just_pressed("rope_boost"):
		rope_boost_active = true
		rope_boost_timer = max_rope_boost_time

	# Puszczenie PPM kończy boost.
	if Input.is_action_just_released("rope_boost"):
		rope_boost_active = false
		rope_boost_timer = 0.0

	if not rope_boost_active:
		return

	rope_boost_timer -= delta

	# Max czas boosta.
	if rope_boost_timer <= 0.0:
		rope_boost_active = false
		return

	var velocity := get_active_velocity()

	if velocity.length() <= 0.2:
		return

	var boost_dir := velocity.normalized()

	add_force_to_active(
		boost_dir * rope_boost_force,
		delta
	)

	clamp_active_speed()


func update_rope() -> void:
	if rope == null:
		return

	if not launched:
		rope.visible = false
		return

	rope.visible = true

	var start_pos := get_active_position()
	var end_pos := target

	var middle := (start_pos + end_pos) * 0.5
	var distance := start_pos.distance_to(end_pos)

	rope.global_position = middle

	rope.look_at(end_pos, Vector3.UP)

	rope.scale = Vector3(
		1.0,
		1.0,
		distance
	)
func is_grappling() -> bool:
	return launched
