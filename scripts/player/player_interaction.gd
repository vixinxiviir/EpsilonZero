extends Node

signal interact_pressed(target_object, held_object)

@export var holdDistance: float = 1.5
@export var holdHeightOffset: float = -0.2
@export var holdMoveSpeed: float = 10.0
@export var holdRotationSpeed: float = 12.0
@export var holdPositionDeadzone: float = 0.05
@export var reticleNeutralColor: Color = Color(0.9, 0.9, 0.9, 0.9)
@export var reticlePickupColor: Color = Color(1.0, 0.86, 0.42, 1.0)
@export var reticleSubmitColor: Color = Color(0.45, 1.0, 0.66, 1.0)
@export var reticleBlockedColor: Color = Color(1.0, 0.55, 0.35, 1.0)

# References
@onready var player = get_parent()  # The CharacterBody3D player
@onready var head = player.get_node("head")
@onready var raycast = head.get_node("RayCast3D")
@onready var interactionHud = player.get_node_or_null("interactionHud")

# Interaction state
var heldObject = null
var highlightedObject = null
var highlightedPanel = null


func handle_interaction():
	if heldObject != null:
		var targetObject = get_interaction_target()
		var targetController = get_target_controller(targetObject)
		if targetController != null and targetController.can_accept_submission(targetObject, heldObject):
			interact_pressed.emit(targetObject, heldObject)
		else:
			drop_object()
	else:
		attempt_pickup()

func get_interaction_target():
	if not raycast.is_colliding():
		return null

	return raycast.get_collider()

func attempt_pickup():
	var hitObject = get_interaction_target()
	if hitObject != null and hitObject.is_in_group("interactable"):
		pickup_object(hitObject)

func get_target_controller(targetObject):
	if targetObject == null:
		return null

	var current = targetObject
	while current != null:
		if current.is_in_group("puzzle_panel"):
			return current.get_node_or_null("PuzzlePanel")
		current = current.get_parent()

	return null

func set_object_highlight(targetObject):
	if highlightedObject == targetObject:
		return

	if highlightedObject != null and highlightedObject.has_method("set_highlighted"):
		highlightedObject.set_highlighted(false)

	highlightedObject = targetObject
	if highlightedObject != null and highlightedObject.has_method("set_highlighted"):
		highlightedObject.set_highlighted(true)

func set_panel_highlight(panelController, isValid: bool):
	if highlightedPanel != null and highlightedPanel != panelController and highlightedPanel.has_method("set_highlighted"):
		highlightedPanel.set_highlighted(false, false)

	highlightedPanel = panelController
	if highlightedPanel != null and highlightedPanel.has_method("set_highlighted"):
		highlightedPanel.set_highlighted(true, isValid)

func clear_highlights():
	set_object_highlight(null)
	set_panel_highlight(null, false)

func pickup_object(object):
	heldObject = object
	if heldObject.has_method("set_held_state"):
		heldObject.set_held_state(true)

	if heldObject is PhysicsBody3D:
		heldObject.add_collision_exception_with(player)
		player.add_collision_exception_with(heldObject)

	raycast.add_exception(heldObject)

func drop_object():
	if heldObject == null:
		return

	release_held_object(true)

func release_held_object(markAsDropped: bool):
	if heldObject == null:
		return

	if heldObject is PhysicsBody3D:
		heldObject.remove_collision_exception_with(player)
		player.remove_collision_exception_with(heldObject)

	raycast.remove_exception(heldObject)

	if markAsDropped and heldObject.has_method("set_held_state"):
		heldObject.set_held_state(false)

	heldObject = null
	
func _ready():
	raycast.collision_mask = 1 + 4
	if interactionHud != null:
		interactionHud.set_reticle_state(reticleNeutralColor, "")

func _input(event):
	if event.is_action_pressed("interact"):
		handle_interaction()
	elif event.is_action_pressed("drop_held_object") and heldObject != null:
		drop_object()

func _physics_process(delta):
	update_interaction_feedback()

	if heldObject != null:
		var targetPos = head.global_position
		targetPos += -head.global_transform.basis.z * holdDistance
		targetPos += head.global_transform.basis.y * holdHeightOffset

		var targetMotion = targetPos - heldObject.global_position
		if targetMotion.length() <= holdPositionDeadzone:
			targetMotion = Vector3.ZERO

		var maxStep = holdMoveSpeed * delta
		if targetMotion.length() > maxStep:
			targetMotion = targetMotion.normalized() * maxStep

		if heldObject is PhysicsBody3D:
			heldObject.move_and_collide(targetMotion)
		else:
			heldObject.global_position += targetMotion

		var currentRotation = heldObject.global_basis.get_rotation_quaternion()
		var targetRotation = head.global_basis.get_rotation_quaternion()
		var rotationWeight = min(delta * holdRotationSpeed, 1.0)
		heldObject.global_basis = Basis(currentRotation.slerp(targetRotation, rotationWeight))

		if heldObject is RigidBody3D:
			heldObject.linear_velocity = Vector3.ZERO
			heldObject.angular_velocity = Vector3.ZERO

func update_interaction_feedback():
	var targetObject = get_interaction_target()
	var targetController = get_target_controller(targetObject)

	if heldObject == null:
		set_panel_highlight(null, false)
		if targetObject != null and targetObject.is_in_group("interactable"):
			set_object_highlight(targetObject)
			set_reticle_state(reticlePickupColor, "E Pick Up")
		else:
			set_object_highlight(null)
			set_reticle_state(reticleNeutralColor, "")
		return

	set_object_highlight(null)
	if targetController != null:
		var canSubmit = targetController.can_accept_submission(targetObject, heldObject)
		set_panel_highlight(targetController, canSubmit)
		var hintText = get_target_hint(targetController, canSubmit)
		if canSubmit:
			set_reticle_state(reticleSubmitColor, hintText)
		else:
			set_reticle_state(reticleBlockedColor, hintText)
	else:
		set_panel_highlight(null, false)
		set_reticle_state(reticleNeutralColor, "Q Drop")

func get_target_hint(targetController, canSubmit: bool) -> String:
	if targetController != null and targetController.has_method("get_interaction_hint"):
		return targetController.get_interaction_hint(canSubmit)

	if canSubmit:
		return "E Submit   Q Drop"

	return "Q Drop"

func set_reticle_state(color: Color, hintText: String):
	if interactionHud != null:
		interactionHud.set_reticle_state(color, hintText)
