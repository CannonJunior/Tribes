# ResourceMeter.gd
# Animated resource fill bar. Always animates changes smoothly via Tween — never hard-set.
extends HBoxContainer

@onready var bar: ProgressBar = $Bar
@onready var label: Label = $Label

func _ready() -> void:
	bar.max_value = ResourceState.MAX_RESOURCE
	bar.value = 0.0
	_update_label(0.0)

## Animate to new_val. Safe to call every frame — Tween handles the smoothing.
func set_value(new_val: float) -> void:
	_update_label(new_val)
	var tween := create_tween()
	tween.tween_property(bar, "value", new_val, 0.15) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _update_label(val: float) -> void:
	label.text = "%.1f / %.0f" % [val, ResourceState.MAX_RESOURCE]
