extends RigidBody3D

@export var answerValue: String = ""
@export var defaultCollisionLayer: int = 4
@export var defaultCollisionMask: int = 1 + 4
@export var highlightColor: Color = Color(1.0, 0.86, 0.42, 1.0)
@export var heldColor: Color = Color(0.72, 0.9, 1.0, 1.0)

var meshNodes: Array[MeshInstance3D] = []
var baseMaterialOverlays: Array[Material] = []
var numberLabels: Array[Label3D] = []
var isHeld = false
var isHighlighted = false

func _ready():
	if answerValue.is_empty():
		answerValue = name

	cache_mesh_nodes()
	cache_number_labels()
	update_number_labels()
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	set_held_state(false)

func set_held_state(isHeld: bool):
	self.isHeld = isHeld
	freeze = isHeld
	sleeping = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	collision_layer = defaultCollisionLayer
	collision_mask = defaultCollisionMask
	apply_visual_state()

func set_highlighted(shouldHighlight: bool):
	isHighlighted = shouldHighlight
	apply_visual_state()

func cache_mesh_nodes():
	meshNodes.clear()
	baseMaterialOverlays.clear()
	for child in find_children("", "MeshInstance3D", true, false):
		meshNodes.append(child)
		baseMaterialOverlays.append(child.material_overlay)

func cache_number_labels():
	numberLabels.clear()
	for child in find_children("", "Label3D", true, false):
		numberLabels.append(child)

func update_number_labels():
	for numberLabel in numberLabels:
		numberLabel.text = answerValue

func apply_visual_state():
	var overlayColor = Color(0, 0, 0, 0)
	if isHeld:
		overlayColor = heldColor
	elif isHighlighted:
		overlayColor = highlightColor

	for meshIndex in range(meshNodes.size()):
		apply_overlay_material(meshNodes[meshIndex], meshIndex, overlayColor)

func apply_overlay_material(meshNode: MeshInstance3D, meshIndex: int, overlayColor: Color):
	if overlayColor.a <= 0.001:
		meshNode.material_overlay = baseMaterialOverlays[meshIndex]
		return

	var overlayMaterial = StandardMaterial3D.new()
	overlayMaterial.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlayMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlayMaterial.albedo_color = overlayColor
	overlayMaterial.emission_enabled = true
	overlayMaterial.emission = overlayColor
	overlayMaterial.no_depth_test = false
	meshNode.material_overlay = overlayMaterial

func get_answer_value() -> String:
	return answerValue
