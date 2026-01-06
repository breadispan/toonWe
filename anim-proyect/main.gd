extends Node2D

@onready var ball : Node2D = $Ball
@onready var anim_player := $AnimationPlayer

var duration := 5.0
var tracks := {}
var audio_players := {}
var audio_tracks := {}
	
const ASSETS_DIR := "res://assets/sounds/"
const PERSON_DIR := "res://scripts/person.gd"
var JSON_PATH := "res://assets/animations/walking_person.json"
#var JSON_PATH := "res://assets/animations/bouncy_ball.json"


func _ready():
	create_animation()
	anim_player.play("default/scene")

func create_animation():
	var f := FileAccess.open(JSON_PATH, FileAccess.ModeFlags.READ)
	if not f:
		push_error("No se pudo abrir JSON: %s" % JSON_PATH)
		return
	var txt := f.get_as_text()
	f.close()

	var json = JSON.new()
	var err = json.parse(txt)
	if err != OK:
		push_error("Error parseando JSON: %s" % err)
		return
	var doc = json.data

	var max_time := 0.0
	if doc.has("metadata") and doc.metadata.has("duration"):
		max_time = float(doc.metadata.duration)

	if doc.has("entities"):
		for e in doc.entities:
			if not e.has("id"): continue
			_instantiate_entity_node(e)

	var anim := Animation.new()

	# tracks map reset
	tracks.clear()

	if doc.has("timeline"):
		for elem in doc.timeline:
			if not elem.has("time"): continue
			var t := float(elem.time)
			if t > max_time: max_time = t

			if elem.has("actions"):
				for action in elem.actions:
					if action.has("entity"):
						var ent := str(action.entity)
						ensure_entity_tracks(ent, anim)
					
					if action.kind == "set_state":
						var state = action.state if action.has("state") else {}
						var ent := str(action.entity)
						var px := 0.0
						var py := 0.0
						if state.has("position"):
							px = float(state.position.x)
							py = float(state.position.y)
						var s := float(state.get("scale", 1.0))
						
						if ent == "Ball":
							s = s * 0.05

						if action.has("movement"):
							if action.movement == "walk":
								var dur := float(action.get("duration", -1.0))
								var ease := str(action.get("easing", "linear"))
								var key := {"method":"walk_to", "args":[Vector2(px,py), dur, ease]}
								var idx := anim.track_insert_key(tracks[ent]["method"], t, key)
							else:
								if tracks[ent].has("pos"):
									var viewport := get_viewport_rect().size
									var pos_px = Vector2(
										px * viewport.x,
										py * viewport.y
									)

									var pos_idx := anim.track_insert_key(tracks[ent]["pos"], t, pos_px)
									var ease_map := easing_to_curve(str(state.get("easing", "linear")))
									anim.track_set_key_transition(tracks[ent]["pos"], pos_idx, ease_map)
								if tracks[ent].has("scale"):
									var scale_v := Vector2(s, s)
									var sc_idx := anim.track_insert_key(tracks[ent]["scale"], t, scale_v)
									var ease_map2 := easing_to_curve(str(state.get("easing", "linear")))
									anim.track_set_key_transition(tracks[ent]["scale"], sc_idx, ease_map2)

					elif action.kind == "audio":
						print("SADASDASDa")
						if action.has("asset"):
							var at_id := _make_audio_player_for_asset(str(action.asset), anim)
							var call := {"method":"play", "args":[]}
							anim.track_insert_key(at_id, t, call)

	anim.length = max_time if max_time > 0.0 else 0.1

	var library := AnimationLibrary.new()
	library.add_animation("scene", anim)
	anim_player.add_animation_library("default", library)

	anim_player.play("default/scene")

# easing curve in https://raw.githubusercontent.com/godotengine/godot-docs/master/img/ease_cheatsheet.png
func easing_to_curve(easing: String) -> float:
	match easing:
		"linear":
			return 1.0
		"easeIn":
			return 3.0
		"easeOut":
			return 0.3
		"easeInOut":
			return -3.0
		"easeOutIn":
			return -0.3
		"easeInQuad":
			return 3.0
		"easeOutQuad":
			return 0.3
		"easeInOutQuad":
			return -4.0
		_:
			return 1.0

func _instantiate_entity_node(entity: Dictionary) -> void:
	var eid := str(entity.id)
	
	if has_node(eid):
		var existing := get_node(eid)
		if existing is CanvasItem:
			existing.visible = true

		if entity.has("initial"):
			var init = entity.initial
			if init.has("position"):
				var p = init.position
				if existing.has_method("set_initial_position"):
					existing.set_initial_position(Vector2(float(p.x), float(p.y)))
			if init.has("scale"):
					var s := float(init.scale)
					existing.scale = Vector2(s, s)
			return

	if entity.has("script"):
		if entity.id == "Person":
			var script_path := PERSON_DIR
			if ResourceLoader.exists(script_path):
				var scr := load(script_path)
				var node = scr.new()
				if node is Node:
					node.name = eid
					add_child(node)
					var script = entity.script
					if script.has("id"):
						var id = script.id
						if id == "walk_loop":
							node.call("_ready")
					if entity.has("initial"):
						var init = entity.initial
						if init.has("position"):
							var p = init.position
							node.set_initial_position(Vector2(float(p.x), float(p.y)))

						if init.has("scale"):
							var s := float(init.scale)
							node.scale = Vector2(s, s)
					return
				else:
					push_warning("Script instanciado no es Node para entidad %s: %s" % [eid, script_path])
			else:
				push_warning("Script no encontrado para entidad %s: %s" % [eid, script_path])

	var sprite := Sprite2D.new()
	sprite.name = eid
	if entity.has("asset"):
		var tex_path := ASSETS_DIR + str(entity.asset)
		if ResourceLoader.exists(tex_path):
			sprite.texture = load(tex_path)
		elif ResourceLoader.exists(str(entity.asset)):
			sprite.texture = load(str(entity.asset))
		else:
			push_warning("Texture no encontrada para entidad %s: %s" % [eid, tex_path])
	if entity.has("initial") and entity.initial.has("position"):
		var pos_norm = entity.initial.position
		var vx2 := get_viewport_rect().size.x
		var vy2 := get_viewport_rect().size.y
		sprite.position = Vector2(float(pos_norm.x) * vx2, float(pos_norm.y) * vy2)
	if entity.has("initial") and entity.initial.has("scale"):
		var s2 := float(entity.initial.scale)
		sprite.scale = Vector2(s2, s2)
	add_child(sprite)

func ensure_entity_tracks(entity_id: String, anim: Animation) -> void:
	if tracks.has(entity_id):
		return
	var node := get_node_or_null(entity_id)
	if node == null:
		return

	if node.has_method("walk_to"):
		var method_track := anim.add_track(Animation.TYPE_METHOD)
		anim.track_set_path(method_track, node.get_path())
		tracks[entity_id] = {"method": method_track}
	else:
		var pos_track := anim.add_track(Animation.TYPE_VALUE)
		var scale_track := anim.add_track(Animation.TYPE_VALUE)

		var path := node.get_path()
		
		anim.track_set_path(pos_track, "%s:position" % path)
		anim.track_set_path(scale_track, "%s:scale" % path)
		var pos0 = node.position
		var sc0 = node.scale
		var idx1 := anim.track_insert_key(pos_track, 0.0, pos0)
		var idx2 := anim.track_insert_key(scale_track, 0.0, sc0)
		tracks[entity_id] = {"pos": pos_track, "scale": scale_track}


func _make_audio_player_for_asset(asset_name: String, anim: Animation) -> int:
	if audio_players.has(asset_name):
		return audio_tracks[asset_name]
	var fullpath := ASSETS_DIR + asset_name
	print(fullpath)
	var audio_player := AudioStreamPlayer.new()
	if ResourceLoader.exists(fullpath):
		audio_player.stream = load(fullpath)
	else:
		push_warning("Audio asset not found: %s" % fullpath)
	add_child(audio_player)
	var audio_track := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(audio_track, NodePath(audio_player.get_path()))
	audio_players[asset_name] = audio_player
	audio_tracks[asset_name] = audio_track
	return audio_track
