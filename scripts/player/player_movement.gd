extends CharacterBody3D


@onready var head = $head

@export var walkSpeed: float = 5.0
@export var sprintSpeed: float = 8.0
@export var jumpVelocity: float = 4.5
@export var mouseSensitivity: float = 0.005
@export var minAngle: float = -1.5
@export var maxAngle: float = 1.5
@export var maxStepHeight: float = 0.28
@export var floorSnapLength: float = 0.32

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")



func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	
	collision_layer = 2
	collision_mask = 1 + 4
	floor_snap_length = floorSnapLength
	
	
	
func _input(event):
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouseSensitivity)
		head.rotate_x(-event.relative.y * mouseSensitivity)
		head.rotation.x = clamp(head.rotation.x, minAngle, maxAngle)
		
	
func _physics_process(delta):
		
	var inputDir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction = Vector3.ZERO
	var moveSpeed = sprintSpeed if Input.is_action_pressed("sprint") else walkSpeed
	direction = transform.basis.z * inputDir.y + transform.basis.x * inputDir.x
	if direction != Vector3.ZERO:
		direction = direction.normalized()
		velocity.x = direction.x * moveSpeed
		velocity.z = direction.z * moveSpeed
	else:
		velocity.x = 0
		velocity.z = 0
	
		
		
		
		
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	if is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = jumpVelocity

	attempt_step_up(delta)
		
	move_and_slide()

func attempt_step_up(delta):
	if not is_on_floor() or velocity.y > 0.0:
		return

	var horizontalMotion = Vector3(velocity.x, 0.0, velocity.z) * delta
	if horizontalMotion.length() <= 0.001:
		return

	if not test_move(global_transform, horizontalMotion):
		return

	if test_move(global_transform, Vector3.UP * maxStepHeight):
		return

	var raisedTransform = global_transform.translated(Vector3.UP * maxStepHeight)
	if test_move(raisedTransform, horizontalMotion):
		return

	global_position.y += maxStepHeight
