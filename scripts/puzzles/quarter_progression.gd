extends Node3D

@export var roomScenes: Array[PackedScene] = []
@export var autoAdvanceDelay: float = 1.25
@export var roomAnchorPath: NodePath = NodePath("roomAnchor")
@export var playerPath: NodePath = NodePath("player")
@export var startRoomIndex: int = 0

var currentRoomIndex: int = -1
var currentRoom = null

@onready var roomAnchor = get_node(roomAnchorPath)
@onready var player = get_node(playerPath)

func _ready():
	currentRoomIndex = max(startRoomIndex - 1, -1)
	load_next_room()

func load_next_room():
	currentRoomIndex += 1
	if currentRoomIndex >= roomScenes.size():
		push_warning("Quarter progression completed.")
		return

	if currentRoom != null:
		currentRoom.queue_free()
		currentRoom = null

	currentRoom = roomScenes[currentRoomIndex].instantiate()
	roomAnchor.add_child(currentRoom)

	if currentRoom.has_signal("room_completed") and not currentRoom.room_completed.is_connected(_on_room_completed):
		currentRoom.room_completed.connect(_on_room_completed)

	reposition_player()

func reposition_player():
	if currentRoom == null:
		return

	var spawnMarker = currentRoom.get_node_or_null("playerSpawn")
	if spawnMarker == null:
		push_warning("Current room is missing playerSpawn marker.")
		return

	player.global_position = spawnMarker.global_position
	player.global_rotation = spawnMarker.global_rotation
	if player.has_node("head"):
		player.get_node("head").rotation.x = 0.0

func _on_room_completed():
	var timer = get_tree().create_timer(autoAdvanceDelay)
	await timer.timeout
	load_next_room()
