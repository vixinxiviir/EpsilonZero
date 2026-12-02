extends Node3D

signal room_completed

# References - set these in inspector for explicit room wiring
@export var puzzlePanelPaths: Array[NodePath] = []
@export var doorPaths: Array[NodePath] = []

var puzzlePanels: Array = []
var doors: Array = []
var remainingPanels: Array = []

func _ready():
	setup_world_collision()
	
	setup_room_connections()

func setup_world_collision():
	for node in get_tree().get_nodes_in_group("world_geometry"):
		for child in node.find_children("", "StaticBody3D", true, false):
			child.collision_layer = 1
			child.collision_mask = 6

func setup_room_connections():
	puzzlePanels.clear()
	doors.clear()
	remainingPanels.clear()

	for puzzlePanelPath in puzzlePanelPaths:
		var puzzlePanel = get_node_or_null(puzzlePanelPath)
		if puzzlePanel == null:
			push_error("Puzzle panel not found at path: %s" % puzzlePanelPath)
			continue

		puzzlePanels.append(puzzlePanel)
		remainingPanels.append(puzzlePanel)
		if not puzzlePanel.puzzle_solved.is_connected(_on_puzzle_solved):
			puzzlePanel.puzzle_solved.connect(_on_puzzle_solved)

	for doorPath in doorPaths:
		var door = get_node_or_null(doorPath)
		if door == null:
			push_error("Door not found at path: %s" % doorPath)
			continue

		doors.append(door)

	if puzzlePanels.is_empty():
		push_warning("Room has no puzzle panels configured.")

	if doors.is_empty():
		push_warning("Room has no doors configured.")

func _on_puzzle_solved(panel):
	remainingPanels.erase(panel)
	if remainingPanels.is_empty():
		open_all_doors()
		room_completed.emit()

func open_all_doors():
	for door in doors:
		if door != null and door.has_method("open"):
			door.open()
