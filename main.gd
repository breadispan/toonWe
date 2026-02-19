extends Node2D

@onready var ball : Node2D = $Ball
@onready var anim_player := $AnimationPlayer

var duration := 5.0
var tracks := {}
var audio_players := {}
var audio_tracks := {}

const ASSETS_DIR := "res://assets/"
const SOUNDS_DIR := "res://assets/sounds/"
const PERSON_DIR := "res://scripts/person.gd"
#two_persons_greetings WIP
#var JSON_PATH := "res://assets/animations/two_persons_greetings.json"
#var JSON_PATH := "res://assets/animations/walking_person.json"
#var JSON_PATH := "res://assets/animations/going_to_park.json"
#var JSON_PATH := "res://assets/animations/day_to_night_loop.json"
var JSON_PATH := "res://assets/animations/bouncy_ball.json"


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
			if not e.has("id"):
				continue
			_instantiate_entity_node(e)

	var anim := Animation.new()

	# tracks map reset
	tracks.clear()

	if doc.has("timeline"):
		for elem in doc.timeline:
			if not elem.has("time"):
				continue
			var t := float(elem.time)
			if t > max_time:
				max_time = t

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

						# scale resolution:
						# - state.scale (float) -> uniform
						# - state.scale_x/scale_y (float) -> per-axis
						# - state.scale {x,y} -> per-axis
						var sx: float = float(state.get("scale", 1.0))
						var sy: float = sx
						if state.has("scale_x"):
							sx = float(state.scale_x)
						if state.has("scale_y"):
							sy = float(state.scale_y)
						if state.has("scale") and state.get("scale") is Dictionary:
							var sd: Dictionary = state.get("scale") as Dictionary
							if sd.has("x"):
								sx = float(sd["x"])
							if sd.has("y"):
								sy = float(sd["y"])
						if ent == "Ball":
							sx = sx * 0.05
							sy = sy * 0.05

						# visible track (if present)
						if state.has("visible") and tracks.has(ent) and tracks[ent].has("visible"):
							anim.track_insert_key(tracks[ent]["visible"], t, bool(state.visible))

						# opacity track (if present) expects 0.0..1.0
						if state.has("opacity") and tracks.has(ent) and tracks[ent].has("opacity"):
							var op: float = clampf(float(state.opacity), 0.0, 1.0)
							var op_idx := anim.track_insert_key(tracks[ent]["opacity"], t, op)
							var op_ease := easing_to_curve(str(state.get("easing", "linear")))
							anim.track_set_key_transition(tracks[ent]["opacity"], op_idx, op_ease)

						# flip track (if present)
						if state.has("flip_h") and tracks.has(ent) and tracks[ent].has("flip_h"):
							anim.track_insert_key(tracks[ent]["flip_h"], t, bool(state.flip_h))

						# movement selection
						var movement := ""
						if action.has("movement"):
							movement = str(action.movement)

						if movement == "walk":
							# REQUIRE explicit position for walk
							if not state.has("position"):
								push_warning("Walk action without position for entity: %s" % ent)
								continue

							var pos_dict: Dictionary = state.get("position") as Dictionary
							if not pos_dict.has("x") or not pos_dict.has("y"):
								push_warning("Walk position missing x or y for entity: %s" % ent)
								continue

							var px_walk: float = float(pos_dict["x"])
							var py_walk: float = float(pos_dict["y"])

							var dur: float = float(action.get("duration", -1.0))
							var ease: String = str(action.get("easing", "linear"))

							if tracks.has(ent) and tracks[ent].has("method"):
								var key := {
									"method": "walk_to",
									"args": [Vector2(px_walk, py_walk), dur, ease]
								}
								anim.track_insert_key(tracks[ent]["method"], t, key)



							# allow scale changes while walking
							if tracks[ent].has("scale"):
								var scale_v_walk := Vector2(sx, sy)
								var scw_idx := anim.track_insert_key(tracks[ent]["scale"], t, scale_v_walk)
								var ease_mapw := easing_to_curve(str(state.get("easing", "linear")))
								anim.track_set_key_transition(tracks[ent]["scale"], scw_idx, ease_mapw)
						else:
							# default transform animation (position/scale) even if movement is absent
							if tracks.has(ent) and tracks[ent].has("pos"):
								var viewport := get_viewport_rect().size
								var pos_px = Vector2(
									px * viewport.x,
									py * viewport.y
								)
								var pos_idx := anim.track_insert_key(tracks[ent]["pos"], t, pos_px)
								var ease_map := easing_to_curve(str(state.get("easing", "linear")))
								anim.track_set_key_transition(tracks[ent]["pos"], pos_idx, ease_map)

							if tracks.has(ent) and tracks[ent].has("scale"):
								var scale_v := Vector2(sx, sy)
								var sc_idx := anim.track_insert_key(tracks[ent]["scale"], t, scale_v)
								var ease_map2 := easing_to_curve(str(state.get("easing", "linear")))
								anim.track_set_key_transition(tracks[ent]["scale"], sc_idx, ease_map2)

					elif action.kind == "audio":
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


func _is_background_id(eid: String) -> bool:
	return eid == "House" or eid == "Park" or eid == "NightBg" or eid == "DayBg" or eid == "ParkBg"


func _apply_canvasitem_opacity(ci: CanvasItem, a_in: float) -> void:
	var a: float = clampf(a_in, 0.0, 1.0)
	var m := ci.modulate
	m.a = a
	ci.modulate = m


func _apply_flip_h_to_node(root: Node, flip: bool) -> void:
	if root == null:
		return
	if root is Sprite2D:
		(root as Sprite2D).flip_h = flip
		return
	# Person nodes: try AnimatedSprite2D child
	var aspr := root.get_node_or_null("AnimatedSprite2D")
	if aspr != null and aspr is AnimatedSprite2D:
		(aspr as AnimatedSprite2D).flip_h = flip


func _instantiate_entity_node(entity: Dictionary) -> void:
	var eid := str(entity.id)

	if has_node(eid):
		var existing := get_node(eid)

		if entity.has("initial") and existing is CanvasItem:
			var init0 = entity.initial
			if init0.has("visible"):
				(existing as CanvasItem).visible = bool(init0.visible)
			else:
				(existing as CanvasItem).visible = true
		elif existing is CanvasItem:
			(existing as CanvasItem).visible = true

		if entity.has("initial"):
			var init = entity.initial

			if init.has("position"):
				var p = init.position
				if existing.has_method("set_initial_position"):
					existing.set_initial_position(Vector2(float(p.x), float(p.y)))
				elif existing is Node2D:
					var viewport_size := get_viewport_rect().size
					(existing as Node2D).position = Vector2(float(p.x) * viewport_size.x, float(p.y) * viewport_size.y)

			if init.has("scale"):
				var s := float(init.scale)
				if existing is Node2D:
					(existing as Node2D).scale = Vector2(s, s)
			if init.has("opacity") and existing is CanvasItem:
				_apply_canvasitem_opacity(existing as CanvasItem, float(init.opacity))
			if init.has("flip_h"):
				_apply_flip_h_to_node(existing, bool(init.flip_h))

			if existing is CanvasItem and _is_background_id(eid):
				move_child(existing, 0)

			return

		if existing is CanvasItem and _is_background_id(eid):
			move_child(existing, 0)

		return

	# Scripted entity: walk_loop persons (supports multiple ids)
	# add functions for layers and other conditions
	if entity.has("script"):
		var script = entity.script
		var sid := str(script.get("id", ""))

		if sid == "walk_loop":
			# Prefer duplicating an existing Person template node to preserve AnimatedSprite2D setup.
			var template := get_node_or_null("Person")
			if template != null:
				var node_dup := template.duplicate(Node.DUPLICATE_USE_INSTANTIATION)
				node_dup.name = eid
				add_child(node_dup)

				if entity.has("initial"):
					var initp = entity.initial
					if initp.has("visible") and node_dup is CanvasItem:
						(node_dup as CanvasItem).visible = bool(initp.visible)

					if initp.has("position"):
						var p2 = initp.position
						if node_dup.has_method("set_initial_position"):
							node_dup.set_initial_position(Vector2(float(p2.x), float(p2.y)))
						elif node_dup is Node2D:
							var viewport_size2 := get_viewport_rect().size
							(node_dup as Node2D).position = Vector2(float(p2.x) * viewport_size2.x, float(p2.y) * viewport_size2.y)

					if initp.has("scale") and node_dup is Node2D:
						var s2 := float(initp.scale)
						(node_dup as Node2D).scale = Vector2(s2, s2)

					if initp.has("opacity") and node_dup is CanvasItem:
						_apply_canvasitem_opacity(node_dup as CanvasItem, float(initp.opacity))

					if initp.has("flip_h"):
						_apply_flip_h_to_node(node_dup, bool(initp.flip_h))

				return

			# Fallback: original behavior (may require the script to create its own children)
			var script_path := PERSON_DIR
			if ResourceLoader.exists(script_path):
				var scr := load(script_path)
				var node = scr.new()
				if node is Node:
					node.name = eid
					add_child(node)

					if entity.has("initial"):
						var init3 = entity.initial
						if init3.has("visible") and node is CanvasItem:
							(node as CanvasItem).visible = bool(init3.visible)

						if init3.has("position"):
							var p3 = init3.position
							if node.has_method("set_initial_position"):
								node.set_initial_position(Vector2(float(p3.x), float(p3.y)))

						if init3.has("scale") and node is Node2D:
							var s3 := float(init3.scale)
							(node as Node2D).scale = Vector2(s3, s3)

						if init3.has("opacity") and node is CanvasItem:
							_apply_canvasitem_opacity(node as CanvasItem, float(init3.opacity))

						if init3.has("flip_h"):
							_apply_flip_h_to_node(node, bool(init3.flip_h))

					return
				else:
					push_warning("Script instanciado no es Node para entidad %s: %s" % [eid, script_path])
			else:
				push_warning("Script no encontrado para entidad %s: %s" % [eid, script_path])

	# Default sprite entity
	var sprite := Sprite2D.new()
	sprite.name = eid

	if entity.has("asset"):
		#atlas or sprite ¿sound?try/catch
		var tex_path := ASSETS_DIR + str(entity.asset)
		if ResourceLoader.exists(tex_path):
			sprite.texture = load(tex_path)
		elif ResourceLoader.exists(str(entity.asset)):
			sprite.texture = load(str(entity.asset))
		else:
			push_warning("Texture no encontrada para entidad %s: %s" % [eid, tex_path])

	if entity.has("initial"):
		var init2 = entity.initial

		if init2.has("visible"):
			sprite.visible = bool(init2.visible)

		if init2.has("opacity"):
			_apply_canvasitem_opacity(sprite, float(init2.opacity))

		if init2.has("position"):
			var pos_norm = init2.position
			var vx2 := get_viewport_rect().size.x
			var vy2 := get_viewport_rect().size.y
			sprite.position = Vector2(float(pos_norm.x) * vx2, float(pos_norm.y) * vy2)

		if init2.has("scale"):
			var s4 := float(init2.scale)
			sprite.scale = Vector2(s4, s4)

		if init2.has("flip_h"):
			sprite.flip_h = bool(init2.flip_h)

	add_child(sprite)

	if _is_background_id(eid):
		move_child(sprite, 0)


func ensure_entity_tracks(entity_id: String, anim: Animation) -> void:
	if tracks.has(entity_id):
		return

	var node := get_node_or_null(entity_id)
	if node == null:
		return

	var path := node.get_path()

	var can_visible := (node is CanvasItem)

	# flip target resolution
	var flip_path: String = ""
	if node is Sprite2D:
		flip_path = "%s:flip_h" % path
	else:
		var aspr := node.get_node_or_null("AnimatedSprite2D")
		if aspr != null:
			flip_path = "%s/AnimatedSprite2D:flip_h" % path

	if node.has_method("walk_to"):
		var method_track := anim.add_track(Animation.TYPE_METHOD)
		anim.track_set_path(method_track, path)

		var scale_track := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(scale_track, "%s:scale" % path)

		var vis_track := -1
		if can_visible:
			vis_track = anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(vis_track, "%s:visible" % path)

		var op_track := -1
		if can_visible:
			op_track = anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(op_track, "%s:modulate:a" % path)

		var flip_track := -1
		if flip_path != "":
			flip_track = anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(flip_track, flip_path)

		if node is Node2D:
			anim.track_insert_key(scale_track, 0.0, (node as Node2D).scale)
		if can_visible:
			anim.track_insert_key(vis_track, 0.0, (node as CanvasItem).visible)
			anim.track_insert_key(op_track, 0.0, (node as CanvasItem).modulate.a)
		if flip_track != -1:
			if node is Sprite2D:
				anim.track_insert_key(flip_track, 0.0, (node as Sprite2D).flip_h)
			else:
				var aspr2 := node.get_node_or_null("AnimatedSprite2D")
				if aspr2 != null and aspr2 is AnimatedSprite2D:
					anim.track_insert_key(flip_track, 0.0, (aspr2 as AnimatedSprite2D).flip_h)

		tracks[entity_id] = {"method": method_track, "scale": scale_track}
		if can_visible:
			tracks[entity_id]["visible"] = vis_track
			tracks[entity_id]["opacity"] = op_track
		if flip_track != -1:
			tracks[entity_id]["flip_h"] = flip_track
	else:
		var pos_track := anim.add_track(Animation.TYPE_VALUE)
		var scale_track2 := anim.add_track(Animation.TYPE_VALUE)

		anim.track_set_path(pos_track, "%s:position" % path)
		anim.track_set_path(scale_track2, "%s:scale" % path)

		var vis_track2 := -1
		if can_visible:
			vis_track2 = anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(vis_track2, "%s:visible" % path)

		var op_track2 := -1
		if can_visible:
			op_track2 = anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(op_track2, "%s:modulate:a" % path)

		var flip_track2 := -1
		if flip_path != "":
			flip_track2 = anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(flip_track2, flip_path)

		var pos0 = (node as Node2D).position if node is Node2D else Vector2.ZERO
		var sc0 = (node as Node2D).scale if node is Node2D else Vector2.ONE
		anim.track_insert_key(pos_track, 0.0, pos0)
		anim.track_insert_key(scale_track2, 0.0, sc0)

		if can_visible:
			anim.track_insert_key(vis_track2, 0.0, (node as CanvasItem).visible)
			anim.track_insert_key(op_track2, 0.0, (node as CanvasItem).modulate.a)

		if flip_track2 != -1:
			if node is Sprite2D:
				anim.track_insert_key(flip_track2, 0.0, (node as Sprite2D).flip_h)
			else:
				var aspr3 := node.get_node_or_null("AnimatedSprite2D")
				if aspr3 != null and aspr3 is AnimatedSprite2D:
					anim.track_insert_key(flip_track2, 0.0, (aspr3 as AnimatedSprite2D).flip_h)

		tracks[entity_id] = {"pos": pos_track, "scale": scale_track2}
		if can_visible:
			tracks[entity_id]["visible"] = vis_track2
			tracks[entity_id]["opacity"] = op_track2
		if flip_track2 != -1:
			tracks[entity_id]["flip_h"] = flip_track2


func _make_audio_player_for_asset(asset_name: String, anim: Animation) -> int:
	if audio_players.has(asset_name):
		return audio_tracks[asset_name]

	var fullpath := SOUNDS_DIR + asset_name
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
