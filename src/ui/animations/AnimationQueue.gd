# AnimationQueue.gd
# Serialized animation queue — the most important piece of game feel infrastructure.
# ALL card plays, effect resolutions, and board events MUST go through this queue
# so animations never overlap or flicker.
#
# Reason: The most common card-game polish failure is concurrent animations fighting
# each other. A card play that triggers 3 effects, each starting their own tween
# simultaneously, looks broken. This queue guarantees serial playback while allowing
# new entries to append while the current animation is playing.
#
# Usage:
#   var anim_queue := AnimationQueue.new()
#   anim_queue.push(func(): await card_view.play_deal_animation(deck_pos))
#   anim_queue.push(func(): await resource_meter.animate_spend(2.0))
class_name AnimationQueue extends RefCounted

## Emitted when all queued animations have completed and the queue is idle.
signal queue_drained

var _queue: Array[Callable] = []
var _is_playing: bool = false

## Append an animation to the end of the queue.
## The callable must be async (use `await` inside it and await its completion).
func push(animation: Callable) -> void:
	_queue.append(animation)
	if not _is_playing:
		_play_next()

## Insert an animation at the front of the queue (use sparingly — for instant feedback).
func push_immediate(animation: Callable) -> void:
	_queue.push_front(animation)
	if not _is_playing:
		_play_next()

## Clear all pending animations (call on scene change to avoid stale callbacks).
func clear() -> void:
	_queue.clear()

## Returns true if an animation is running or animations are pending.
func is_busy() -> bool:
	return _is_playing or not _queue.is_empty()

func _play_next() -> void:
	if _queue.is_empty():
		_is_playing = false
		queue_drained.emit()
		return
	_is_playing = true
	var anim: Callable = _queue.pop_front()
	await anim.call()
	_play_next()
