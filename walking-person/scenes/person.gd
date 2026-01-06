extends Node2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

@export var sprite_scale: float = 0.5                     

var speed := 300.0           
var target: Vector2 = Vector2.ZERO
var moving: bool = false
const STOP_DIST := 4.0    

func _ready():
	sprite.scale = Vector2.ONE * sprite_scale
	
# Coloca al personaje en una posición inicial
func set_initial_position(normalized_pos: Vector2) -> void:
	var viewport_size := get_viewport_rect().size
	position = Vector2(
		normalized_pos.x * viewport_size.x,
		normalized_pos.y * viewport_size.y
	)

func walk_to(to: Vector2) -> void:
	var viewport_size := get_viewport_rect().size
	target = Vector2(
		to.x * viewport_size.x,
		to.y * viewport_size.y
	)

	moving = true
	sprite.play("walk")
	sprite.flip_h = (target.x < position.x)

func _process(delta: float) -> void:
	if not moving:
		return

	var dir: Vector2 = target - position
	var dist := dir.length()
	if dist <= STOP_DIST:
		position = target
		moving = false
		sprite.stop()
		return

	position += dir.normalized() * speed * delta
