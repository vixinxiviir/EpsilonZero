extends Node3D

signal room_completed

@export var socketPaths: Array[NodePath] = []
@export var doorPaths: Array[NodePath] = []
@export var requiredSegmentLengths: Array[float] = [1.0, 3.0]

var sockets: Array = []
var doors: Array = []
var isCompleted = false

func _ready():
	setup_world_collision()
	setup_bridge_connections()

func setup_world_collision():
	for node in get_tree().get_nodes_in_group("world_geometry"):
		for child in node.find_children("", "StaticBody3D", true, false):
			child.collision_layer = 1
			child.collision_mask = 6

func setup_bridge_connections():
	sockets.clear()
	doors.clear()

	for socketPath in socketPaths:
		var socketController = get_node_or_null(socketPath)
		if socketController == null:
			push_error("Bridge socket not found at path: %s" % socketPath)
			continue

		sockets.append(socketController)
		if not socketController.socket_state_changed.is_connected(_on_socket_state_changed):
			socketController.socket_state_changed.connect(_on_socket_state_changed)

	for doorPath in doorPaths:
		var door = get_node_or_null(doorPath)
		if door == null:
			push_error("Door not found at path: %s" % doorPath)
			continue

		doors.append(door)

func _on_socket_state_changed():
	if isCompleted:
		return

	var placedSegmentLengths: Array[float] = []
	for socketController in sockets:
		if not socketController.has_correct_segment():
			return
		placedSegmentLengths.append(socketController.get_placed_segment_length())

	placedSegmentLengths.sort()
	var sortedRequiredLengths = requiredSegmentLengths.duplicate()
	sortedRequiredLengths.sort()
	if placedSegmentLengths != sortedRequiredLengths:
		return

	open_all_doors()
	isCompleted = true
	room_completed.emit()

func open_all_doors():
	for door in doors:
		if door != null and door.has_method("open"):
			door.open()
