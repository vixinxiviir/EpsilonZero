extends CanvasLayer

var reticleHorizontal = null
var reticleVertical = null
var reticleHintLabel = null


func _ready():
	cache_ui_references()


func cache_ui_references():
	if reticleHorizontal == null:
		reticleHorizontal = get_node_or_null("root/reticle/horizontalBar")
	if reticleVertical == null:
		reticleVertical = get_node_or_null("root/reticle/verticalBar")
	if reticleHintLabel == null:
		reticleHintLabel = get_node_or_null("root/hintLabel")


func set_reticle_state(color: Color, hintText: String):
	cache_ui_references()

	if reticleHorizontal != null:
		reticleHorizontal.color = color
	if reticleVertical != null:
		reticleVertical.color = color
	if reticleHintLabel != null:
		reticleHintLabel.modulate = color
		reticleHintLabel.text = hintText
		reticleHintLabel.visible = not hintText.is_empty()