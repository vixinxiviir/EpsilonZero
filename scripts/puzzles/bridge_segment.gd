extends RigidBody3D

@export var segmentLength: float = 2.0
@export var segmentWidth: float = 0.8
@export var segmentThickness: float = 0.18
@export var defaultCollisionLayer: int = 4
@export var defaultCollisionMask: int = 1 + 4
@export var highlightColor: Color = Color(1.0, 0.88, 0.45, 1.0)
@export var heldColor: Color = Color(0.72, 0.9, 1.0, 1.0)
@export var snappedColor: Color = Color(0.62, 1.0, 0.74, 1.0)

@onready var meshInstance = $MeshInstance3D
@onready var collisionShape = $CollisionShape3D

var labelNodes: Array[Label3D] = []
var baseMaterialOverlay: Material = null
var currentSocket = null
var isHeld = false
var isHighlighted = false
var isSnapped = false

func _ready():
	add_to_group("interactable")
	add_to_group("bridge_segment")
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	if meshInstance.mesh != null:
		meshInstance.mesh = meshInstance.mesh.duplicate()
	if collisionShape.shape != null:
		collisionShape.shape = collisionShape.shape.duplicate()
	baseMaterialOverlay = meshInstance.material_overlay
	cache_labels()
	update_segment_geometry()
	update_labels()
	set_held_state(false)

func _physics_process(_delta):
	if currentSocket != null and not isHeld:
		align_to_socket()

func set_held_state(shouldHold: bool):
	if shouldHold and currentSocket != null:
		var socketToClear = currentSocket
		currentSocket = null
		socketToClear.remove_segment(self)

	isHeld = shouldHold
	if not shouldHold:
		isSnapped = currentSocket != null
	else:
		isSnapped = false

	freeze = shouldHold or currentSocket != null
	sleeping = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_layer = defaultCollisionLayer
	collision_mask = defaultCollisionMask
	apply_visual_state()

func set_highlighted(shouldHighlight: bool):
	isHighlighted = shouldHighlight
	apply_visual_state()

func place_in_socket(socketController, targetTransform: Transform3D):
	currentSocket = socketController
	isSnapped = true
	isHeld = false
	freeze = true
	sleeping = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	apply_snap_transform(targetTransform)
	apply_visual_state()

func clear_socket(socketController):
	if currentSocket != socketController:
		return

	currentSocket = null
	isSnapped = false
	freeze = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	apply_visual_state()

func align_to_socket():
	if currentSocket == null:
		return

	apply_snap_transform(currentSocket.get_snap_transform(segmentLength))

func apply_snap_transform(targetTransform: Transform3D):
	global_basis = targetTransform.basis
	global_position = targetTransform.origin

func get_segment_length() -> float:
	return segmentLength

func cache_labels():
	labelNodes.clear()
	for child in find_children("", "Label3D", true, false):
		labelNodes.append(child)

func update_segment_geometry():
	var boxMesh = meshInstance.mesh as BoxMesh
	if boxMesh != null:
		boxMesh.size = Vector3(segmentWidth, segmentThickness, segmentLength)

	var boxShape = collisionShape.shape as BoxShape3D
	if boxShape != null:
		boxShape.size = Vector3(segmentWidth, segmentThickness, segmentLength)

	position_labels()

func position_labels():
	for labelNode in labelNodes:
		match labelNode.name:
			"topLabel":
				labelNode.position = Vector3(0, segmentThickness * 0.7, 0)
			"leftLabel":
				labelNode.position = Vector3(-segmentWidth * 0.52, 0, 0)
				labelNode.rotation = Vector3(0, PI * 0.5, 0)
			"rightLabel":
				labelNode.position = Vector3(segmentWidth * 0.52, 0, 0)
				labelNode.rotation = Vector3(0, -PI * 0.5, 0)

func update_labels():
	var labelText = "%sm" % int(segmentLength)
	for labelNode in labelNodes:
		labelNode.text = labelText

func apply_visual_state():
	var overlayColor = Color(0, 0, 0, 0)
	if isHeld:
		overlayColor = heldColor
	elif isSnapped:
		overlayColor = snappedColor
	elif isHighlighted:
		overlayColor = highlightColor

	if overlayColor.a <= 0.001:
		meshInstance.material_overlay = baseMaterialOverlay
		return

	var overlayMaterial = StandardMaterial3D.new()
	overlayMaterial.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlayMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlayMaterial.albedo_color = overlayColor
	overlayMaterial.emission_enabled = true
	overlayMaterial.emission = overlayColor
	meshInstance.material_overlay = overlayMaterial
