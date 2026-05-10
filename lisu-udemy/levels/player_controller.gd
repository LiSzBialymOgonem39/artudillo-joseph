extends Node3D

@export var frog_collision: CollisionShape3D
@export var frog: CharacterBody3D
@export var ball_collision: CollisionShape3D
@export var ball: RigidBody3D
@export var spring_arm: SpringArm3D

@export var frog_to_ball_momentum := 1.0
@export var ball_to_frog_momentum := 1.0

var is_ball := false


func _ready():
	switch_to_frog()


func _input(event):
	if event.is_action_pressed("transform"):
		if is_ball:
			switch_to_frog()
		else:
			switch_to_ball()


func switch_to_ball():
	is_ball = true

	ball.global_position = frog.global_position

	# przeniesienie pędu z żaby do kuli
	ball.linear_velocity = frog.velocity * frog_to_ball_momentum
	ball.angular_velocity = Vector3.ZERO

	ball.freeze = false
	ball.visible = true
	ball.set_physics_process(true)
	ball_collision.disabled = false

	frog.visible = false
	frog.set_physics_process(false)
	frog_collision.disabled = true

	spring_arm.target = ball


func switch_to_frog():
	is_ball = false

	frog.global_position = ball.global_position

	# przeniesienie pędu z kuli do żaby
	frog.velocity = ball.linear_velocity * ball_to_frog_momentum

	ball.linear_velocity = Vector3.ZERO
	ball.angular_velocity = Vector3.ZERO
	ball.freeze = true
	ball.visible = false
	ball.set_physics_process(false)
	ball_collision.disabled = true

	frog.visible = true
	frog.set_physics_process(true)
	frog_collision.disabled = false

	spring_arm.target = frog
