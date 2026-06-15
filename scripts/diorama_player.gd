class_name DioramaPlayer
extends CharacterBody3D

@export var speed := 3.1
@export var acceleration := 12.0
@export var gravity := 18.0


func _ready() -> void:
	floor_snap_length = 0.42
	floor_max_angle = deg_to_rad(48.0)


func _physics_process(delta: float) -> void:
	var input := Vector3.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input.z += 1.0

	if input.length_squared() > 1.0:
		input = input.normalized()

	var target_velocity := input * speed
	var blend := clampf(acceleration * delta, 0.0, 1.0)
	velocity.x = lerpf(velocity.x, target_velocity.x, blend)
	velocity.z = lerpf(velocity.z, target_velocity.z, blend)

	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = -0.2
	else:
		velocity.y -= gravity * delta

	move_and_slide()

	if input.length_squared() > 0.001:
		rotation.y = atan2(input.x, input.z)
