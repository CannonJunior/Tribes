# PlayerFrame.gd
# Compact HUD element showing player name, HP bar, and resource meter.
extends HBoxContainer

@onready var name_label: Label = %NameLabel
@onready var hp_bar: ProgressBar = %HpBar
@onready var hp_label: Label = %HpLabel
@onready var resource_meter: ResourceMeter = %ResourceMeter

func setup(player_id: int, max_hp: int) -> void:
	name_label.text = "Player %d" % (player_id + 1)
	hp_bar.max_value = float(max_hp)
	hp_bar.value = float(max_hp)
	hp_label.text = "%d / %d" % [max_hp, max_hp]

func update_health(current_hp: int, max_hp: int) -> void:
	hp_label.text = "%d / %d" % [current_hp, max_hp]
	var tween := create_tween()
	tween.tween_property(hp_bar, "value", float(current_hp), 0.25) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func update_resource(new_val: float) -> void:
	resource_meter.set_value(new_val)
