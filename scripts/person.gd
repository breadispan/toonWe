#person.gd last version.
extends Node2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

@export var sprite_scale: float = 0.5

var speed := 300.0
var target: Vector2 = Vector2.ZERO
var moving: bool = false
const STOP_DIST := 4.0

func _ready():
	sprite.scale = Vector2.ONE * sprite_scale

func set_initial_position(normalized_pos: Vector2) -> void:
	var viewport_size := get_viewport_rect().size
	position = Vector2(
		normalized_pos.x * viewport_size.x,
		normalized_pos.y * viewport_size.y
	)

func walk_to(to_normalized: Vector2, duration: float = -1.0, easing: String = "linear") -> void:
	var viewport_size := get_viewport_rect().size
	var dest := Vector2(
		to_normalized.x * viewport_size.x,
		to_normalized.y * viewport_size.y
	)

	sprite.flip_h = (dest.x < position.x)

	# Si hay duración, usar solo Tween (sin _process)
	if duration > 0.0:
		moving = false
		target = dest

		var t := create_tween()
		sprite.play("walk")

		var trans = Tween.TRANS_LINEAR
		var ease_type = Tween.EASE_IN_OUT

		match easing:
			"linear":
				trans = Tween.TRANS_LINEAR; ease_type = Tween.EASE_IN_OUT
			"easeIn":
				trans = Tween.TRANS_SINE; ease_type = Tween.EASE_IN
			"easeOut":
				trans = Tween.TRANS_SINE; ease_type = Tween.EASE_OUT
			"easeInOut":
				trans = Tween.TRANS_SINE; ease_type = Tween.EASE_IN_OUT

		var tw := t.tween_property(self, "position", dest, duration)
		tw.set_trans(trans)
		tw.set_ease(ease_type)
		tw.finished.connect(func():
			sprite.stop()
		)

		return

	# Movimiento manual si no hay duración
	target = dest
	moving = true
	sprite.play("walk")

func _process(delta: float) -> void:
	if not moving:
		return

	var dir := target - position
	var dist := dir.length()

	if dist <= STOP_DIST:
		position = target
		moving = false
		sprite.stop()
		return

	position += dir.normalized() * speed * delta
