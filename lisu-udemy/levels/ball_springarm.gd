extends SpringArm3D

@export var target: Node3D
@export var follow_speed := 8.0
@export var mouse_sensitivity := 0.003

@export var height := 1.5

@export var min_pitch := -1.0
@export var max_pitch := 1.0

var yaw := 0.0
var pitch := -0.25

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		yaw -= event.relative.x * mouse_sensitivity
		pitch -= event.relative.y * mouse_sensitivity
		pitch = clamp(pitch, min_pitch, max_pitch)

func _physics_process(delta):
	if target == null:
		return

	var target_pos := target.global_position + Vector3(0, height, 0)

	global_position = global_position.lerp(
		target_pos,
		follow_speed * delta
	)

	rotation = Vector3(pitch, yaw, 0)
