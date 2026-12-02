extends Node

signal socket_state_changed

@export var acceptedLengths: Array[float] = [1.0, 3.0]
@export_enum("left", "right") var socketSide: String = "left"
@export var interactionDistance: float = 2.5
@export var idleHighlightColor: Color = Color(0.5, 0.72, 0.9, 0.18)
@export var hoverHighlightColor: Color = Color(1.0, 0.82, 0.35, 1.0)
@export var validHighlightColor: Color = Color(0.45, 1.0, 0.66, 1.0)
@export var occupiedHighlightColor: Color = Color(0.6, 0.92, 1.0, 1.0)

var playerInteractionSystem = null
var meshNodes: Array[MeshInstance3D] = []
var baseMaterialOverlays: Array[Material] = []
var placedSegment = null
var isHighlighted = false
var isValidHighlight = false

func _ready():
	var player = get_tree().get_first_node_in_group("player")
	if player != null:
		playerInteractionSystem = player.get_node_or_null("interactionController")
		if playerInteractionSystem != null and not playerInteractionSystem.interact_pressed.is_connected(_on_player_interact):
			playerInteractionSystem.interact_pressed.connect(_on_player_interact)

	var socketBody = get_parent()
	if not socketBody.is_in_group("puzzle_panel"):
		socketBody.add_to_group("puzzle_panel")

	cache_mesh_nodes(socketBody)
	apply_visual_state()

func _on_player_interact(targetObject, heldObject):
	if not can_accept_submission(targetObject, heldObject):
		return

	if playerInteractionSystem != null and playerInteractionSystem.has_method("release_held_object"):
		playerInteractionSystem.release_held_object(false)

	placedSegment = heldObject
	placedSegment.place_in_socket(self, get_snap_transform(heldObject.get_segment_length()))
	apply_visual_state()
	socket_state_changed.emit()

func can_accept_submission(targetObject, heldObject) -> bool:
	if placedSegment != null:
		return false
	if targetObject == null or heldObject == null:
		return false
	if not is_interacting_with_socket(targetObject):
		return false
	if not heldObject.is_in_group("bridge_segment"):
		return false
	if heldObject.global_position.distance_to(get_parent().global_position) > interactionDistance:
		return false

	var segmentLength = heldObject.get_segment_length()
	for acceptedLength in acceptedLengths:
		if abs(segmentLength - acceptedLength) < 0.01:
			return true

	return false

func is_interacting_with_socket(targetObject) -> bool:
	var current = targetObject
	while current != null:
		if current == get_parent():
			return true
		current = current.get_parent()
	return false

func set_highlighted(shouldHighlight: bool, useValidColor: bool = false):
	isHighlighted = shouldHighlight
	isValidHighlight = useValidColor
	apply_visual_state()

func get_interaction_hint(isValid: bool) -> String:
	if isValid:
		return "E Place Plank   Q Drop"
	return "Need 1m or 3m   Q Drop"

func remove_segment(segment):
	if placedSegment != segment:
		return

	segment.clear_socket(self)
	placedSegment = null
	apply_visual_state()
	socket_state_changed.emit()

func has_correct_segment() -> bool:
	return placedSegment != null

func get_placed_segment_length() -> float:
	if placedSegment == null:
		return -1.0
	return placedSegment.get_segment_length()

func get_snap_transform(segmentLength: float) -> Transform3D:
	var snappedPosition = get_parent().global_position
	if socketSide == "left":
		snappedPosition.x += segmentLength * 0.5
	else:
		snappedPosition.x -= segmentLength * 0.5

	var snappedBasis = Basis.from_euler(Vector3(0, PI * 0.5, 0))
	return Transform3D(snappedBasis, snappedPosition)

func cache_mesh_nodes(socketBody):
	meshNodes.clear()
	baseMaterialOverlays.clear()
	for child in socketBody.find_children("", "MeshInstance3D", true, false):
		meshNodes.append(child)
		baseMaterialOverlays.append(child.material_overlay)

func apply_visual_state():
	var overlayColor = idleHighlightColor
	if placedSegment != null:
		overlayColor = occupiedHighlightColor
	elif isHighlighted:
		overlayColor = validHighlightColor if isValidHighlight else hoverHighlightColor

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
	meshNode.material_overlay = overlayMaterial
