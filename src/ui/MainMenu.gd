# MainMenu.gd
# Start screen. Fades in the title, routes to GameScene on play.
extends Control

func _ready() -> void:
	# Fade in + scale up the title on entry
	%Title.modulate.a = 0.0
	%Title.scale = Vector2(0.8, 0.8)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(%Title, "modulate:a", 1.0, 0.6)
	tween.tween_property(%Title, "scale", Vector2(1.0, 1.0), 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://src/ui/GameScene.tscn")

func _on_settings_pressed() -> void:
	pass  # Placeholder for settings panel
