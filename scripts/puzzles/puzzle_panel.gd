extends Node

# Signal emitted when puzzle is solved
signal puzzle_solved(panel)
signal answer_submitted(panel, answerValue, isCorrect)

# Puzzle configuration
@export var expectedAnswer: String = ""
@export var interactionDistance: float = 2.0
@export var consumeSubmittedObject: bool = true
@export var hoverHighlightColor: Color = Color(1.0, 0.82, 0.35, 1.0)
@export var validHighlightColor: Color = Color(0.45, 1.0, 0.66, 1.0)
@export var solvedHighlightColor: Color = Color(0.55, 0.85, 1.0, 1.0)
@export var correctPulseColor: Color = Color(0.55, 1.0, 0.7, 1.0)
@export var wrongPulseColor: Color = Color(1.0, 0.45, 0.45, 1.0)
@export var feedbackPulseDuration: float = 0.3

var playerInteractionSystem = null
var isSolved = false
var meshNodes: Array[MeshInstance3D] = []
var baseMaterialOverlays: Array[Material] = []
var isHighlighted = false
var isValidHighlight = false
var feedbackColor: Color = Color.WHITE
var feedbackBlend: float = 0.0
var feedbackTween: Tween = null

func _ready():
	var player = get_tree().get_first_node_in_group("player")
	if player:
		playerInteractionSystem = player.get_node("interactionController")
		if playerInteractionSystem:
			playerInteractionSystem.interact_pressed.connect(_on_player_interact)
		else:
			push_error("Player doesn't have InteractionSystem node!")
	else:
		push_error("No player found in scene!")

	var panelBody = get_parent()  # Assuming this script is child of the panel
	if not panelBody.is_in_group("puzzle_panel"):
		panelBody.add_to_group("puzzle_panel")

	cache_mesh_nodes(panelBody)

	if expectedAnswer.is_empty():
		expectedAnswer = "5"

func _on_player_interact(targetObject, heldObject):
	if isSolved:
		return

	if not is_interacting_with_panel(targetObject):
		return
	
	if not can_accept_submission(targetObject, heldObject):
		return
	
	check_answer(heldObject)

func can_accept_submission(targetObject, heldObject) -> bool:
	if isSolved:
		return false
	if targetObject == null or heldObject == null:
		return false
	if not is_interacting_with_panel(targetObject):
		return false

	return heldObject.global_position.distance_to(get_parent().global_position) <= interactionDistance
	
func is_interacting_with_panel(target_object) -> bool:
	var current = target_object
	while current != null:
		if current == get_parent():
			return true
		current = current.get_parent()
	return false

func check_answer(submittedObject):
	var submittedAnswer = get_submitted_answer(submittedObject)
	if submittedAnswer.is_empty():
		push_warning("Submitted object does not expose an answer value.")
		return
	
	var isCorrect = submittedAnswer == expectedAnswer
	answer_submitted.emit(self, submittedAnswer, isCorrect)

	if isCorrect:
		isSolved = true
		set_highlighted(false, false)
		play_feedback_pulse(correctPulseColor)
		apply_visual_state()
		puzzle_solved.emit(self)
		if consumeSubmittedObject:
			submittedObject.queue_free()
	else:
		play_feedback_pulse(wrongPulseColor)
		print("Wrong answer submitted: ", submittedAnswer)

func get_submitted_answer(submittedObject) -> String:
	if submittedObject.has_method("get_answer_value"):
		return submittedObject.get_answer_value()

	return submittedObject.name

func set_highlighted(shouldHighlight: bool, useValidColor: bool = false):
	isHighlighted = shouldHighlight
	isValidHighlight = useValidColor
	apply_visual_state()

func cache_mesh_nodes(panelBody):
	meshNodes.clear()
	baseMaterialOverlays.clear()
	for child in panelBody.find_children("", "MeshInstance3D", true, false):
		meshNodes.append(child)
		baseMaterialOverlays.append(child.material_overlay)

func apply_visual_state():
	var overlayColor = Color(0, 0, 0, 0)
	if isSolved:
		overlayColor = solvedHighlightColor
	elif isHighlighted:
		overlayColor = validHighlightColor if isValidHighlight else hoverHighlightColor

	overlayColor = overlayColor.lerp(feedbackColor, feedbackBlend)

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

func play_feedback_pulse(pulseColor: Color):
	if feedbackTween != null:
		feedbackTween.kill()

	feedbackColor = pulseColor
	feedbackBlend = 1.0
	apply_visual_state()

	feedbackTween = create_tween()
	feedbackTween.tween_method(set_feedback_blend, 1.0, 0.0, feedbackPulseDuration)

func set_feedback_blend(value: float):
	feedbackBlend = value
	apply_visual_state()
