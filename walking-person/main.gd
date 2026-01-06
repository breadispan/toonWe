extends Node2D

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var person: Node2D = $Person

func _ready() -> void:
	person.name = "Person"  

	person.set_initial_position(Vector2(0.1, 0.5))

	var anim := Animation.new()
	anim.length = 6.0 
	var method_track := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(method_track, NodePath("Person"))

	var actions := [
		{"time": 0.0, "position": Vector2(0.9, 0.8)},
		{"time": 2.0, "position": Vector2(0.1, 0.5)},  
		{"time": 4.0, "position": Vector2(0.8, 0.2)},
		{"time": 6.0, "position": Vector2(0.5, 0.5)}  
	]

	for a in actions:
		var time := float(a["time"])
		var pos_norm := a["position"] as Vector2
		var key := {"method":"walk_to", "args":[pos_norm]}
		anim.track_insert_key(method_track, time, key)

	var library := AnimationLibrary.new()
	library.add_animation("timeline", anim)
	animation_player.add_animation_library("default", library)
	animation_player.play("default/timeline")
