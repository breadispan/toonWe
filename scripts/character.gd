extends Node2D
class_name Character

var sprite: AnimatedSprite2D
var target: Vector2 = Vector2.ZERO
var moving: bool = false
var speed: float = 300.0
var stop_dist: float = 4.0
var current_anim: String = "walk"


func _init() -> void:
	sprite = AnimatedSprite2D.new()
	sprite.name = "AnimatedSprite2D"
	add_child(sprite)


func configure_from_frames(frames: SpriteFrames, initial_anim: String = "walk", offset: Vector2 = Vector2.ZERO) -> void:
	sprite.sprite_frames = frames
	sprite.position = offset
	if frames != null and frames.has_animation(initial_anim):
		current_anim = initial_anim
		sprite.animation = StringName(initial_anim)
	elif frames != null:
		var names := frames.get_animation_names()
		if names.size() > 0:
			current_anim = str(names[0])
			sprite.animation = names[0]


func set_initial_position(normalized_pos: Vector2) -> void:
	var viewport_size := Vector2.ZERO
	if is_inside_tree():
		viewport_size = get_viewport_rect().size
	elif get_parent() != null and get_parent() is CanvasItem and (get_parent() as CanvasItem).is_inside_tree():
		viewport_size = (get_parent() as CanvasItem).get_viewport_rect().size
	if viewport_size == Vector2.ZERO:
		call_deferred("set_initial_position", normalized_pos)
		return
	position = Vector2(
		normalized_pos.x * viewport_size.x,
		normalized_pos.y * viewport_size.y
	)
	target = position


func set_animation(anim_name: String, should_play: bool = true) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(anim_name):
		return
	current_anim = anim_name
	sprite.animation = StringName(anim_name)
	if should_play:
		sprite.play()
	else:
		sprite.stop()


func walk_to(to_normalized: Vector2, duration: float = -1.0, easing: String = "linear") -> void:
	var viewport_size := get_viewport_rect().size
	var dest := Vector2(
		to_normalized.x * viewport_size.x,
		to_normalized.y * viewport_size.y
	)
	if sprite != null:
		sprite.flip_h = (dest.x < position.x)
	if duration > 0.0:
		moving = false
		target = dest
		var t := create_tween()
		if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(current_anim):
			sprite.play(StringName(current_anim))
		var trans := Tween.TRANS_LINEAR
		var ease_type := Tween.EASE_IN_OUT
		match easing:
			"linear":
				trans = Tween.TRANS_LINEAR
				ease_type = Tween.EASE_IN_OUT
			"easeIn", "easeInQuad":
				trans = Tween.TRANS_SINE
				ease_type = Tween.EASE_IN
			"easeOut", "easeOutQuad":
				trans = Tween.TRANS_SINE
				ease_type = Tween.EASE_OUT
			"easeInOut", "easeInOutQuad":
				trans = Tween.TRANS_SINE
				ease_type = Tween.EASE_IN_OUT
		var tw := t.tween_property(self, "position", dest, duration)
		tw.set_trans(trans)
		tw.set_ease(ease_type)
		tw.finished.connect(func() -> void:
			if sprite != null:
				sprite.stop()
		)
		return
	target = dest
	moving = true
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(current_anim):
		sprite.play(StringName(current_anim))


func _process(delta: float) -> void:
	if not moving:
		return
	var dir := target - position
	var dist := dir.length()
	if dist <= stop_dist:
		position = target
		moving = false
		if sprite != null:
			sprite.stop()
		return
	position += dir.normalized() * speed * delta
